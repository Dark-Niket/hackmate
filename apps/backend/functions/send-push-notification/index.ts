import { serve } from 'https://deno.land/std/http/server.ts';
import { createClient } from 'npm:@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
// FCM v1 credentials. Security-critical: never log or return these values.
const FCM_PROJECT_ID = Deno.env.get('FCM_PROJECT_ID') ?? '';
const FCM_SERVICE_ACCOUNT_JSON = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON') ?? '';

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

interface PushInput {
  recipient_id: string;
  title: string;
  body: string;
  type?: string;
  entity_type?: string;
  entity_id?: string;
  dedupe_key?: string;
}

interface ServiceAccount {
  type: string;
  project_id: string;
  private_key_id: string;
  private_key: string;
  client_email: string;
  client_id: string;
  auth_uri: string;
  token_uri: string;
  auth_provider_x509_cert_url: string;
  client_x509_cert_url: string;
}

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });
}

function toHex(bytes: Uint8Array): string {
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

function b64Url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

async function sha256Bytes(input: string): Promise<Uint8Array> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(input));
  return new Uint8Array(digest);
}

async function signRsaSha256(privateKey: CryptoKey, data: string): Promise<Uint8Array> {
  const signature = await crypto.subtle.sign(
    { name: 'RSASSA-PKCS1-v1_5' },
    privateKey,
    new TextEncoder().encode(data),
  );
  return new Uint8Array(signature);
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const b64 = pem
    .replace(/-----BEGIN [A-Z ]+-----/, '')
    .replace(/-----END [A-Z ]+-----/, '')
    .replace(/\s/g, '');
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    bytes[i] = bin.charCodeAt(i);
  }
  return bytes.buffer;
}

let accessTokenCache: { token: string; expiresAt: number } | null = null;

async function getAccessToken(serviceAccount: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (accessTokenCache && now < accessTokenCache.expiresAt - 60) {
    return accessTokenCache.token;
  }

  const header = { alg: 'RS256', typ: 'JWT', kid: serviceAccount.private_key_id };
  const payload = {
    iss: serviceAccount.client_email,
    sub: serviceAccount.client_email,
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  };

  const signingInput =
    b64Url(new TextEncoder().encode(JSON.stringify(header))) +
    '.' +
    b64Url(new TextEncoder().encode(JSON.stringify(payload)));

  const keyBytes = pemToArrayBuffer(serviceAccount.private_key);
  const cryptoKey = await crypto.subtle.importKey(
    'pkcs8',
    keyBytes,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );

  const signature = await signRsaSha256(cryptoKey, signingInput);
  const jwt = signingInput + '.' + b64Url(signature);

  const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded; charset=utf-8' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }).toString(),
  });

  if (!tokenRes.ok) {
    const text = await tokenRes.text();
    throw new Error(`FCM token exchange failed: ${tokenRes.status} ${text}`);
  }

  const tokenData = (await tokenRes.json()) as { access_token: string; expires_in?: number };
  const expiresIn = tokenData.expires_in ?? 3600;
  accessTokenCache = { token: tokenData.access_token, expiresAt: now + expiresIn };
  return tokenData.access_token;
}

// Determine whether the current moment falls inside the recipient's quiet
// hours window, in their own timezone. All notifications are treated as
// non-critical here, so quiet hours suppress push delivery.
function inQuietHours(
  now: Date,
  timezone: string,
  start?: string | null,
  end?: string | null,
): boolean {
  if (!start || !end) return false;
  const fmt = (d: Date) =>
    d.toLocaleString('en-US', {
      timeZone: timezone,
      hour12: false,
      hour: '2-digit',
      minute: '2-digit',
    });
  const nowStr = fmt(now);
  const startStr = fmt(new Date(start));
  const endStr = fmt(new Date(end));
  if (startStr <= endStr) {
    return nowStr >= startStr && nowStr <= endStr;
  }
  // Overnight window (e.g. 22:00-07:00) spans midnight.
  return nowStr >= startStr || nowStr <= endStr;
}

serve(async (req): Promise<Response> => {
  if (req.method !== 'POST') {
    return json(405, { error: 'method_not_allowed' });
  }

  let input: PushInput;
  try {
    input = (await req.json()) as PushInput;
  } catch {
    return json(400, { error: 'invalid_json' });
  }

  const { recipient_id, title, body, type = 'git_event', entity_type, entity_id, dedupe_key } = input;
  if (!recipient_id || !title || !body) {
    return json(400, {
      error: 'validation_error',
      message: 'recipient_id, title and body are required',
    });
  }

  // Read recipient preferences server-side. Service role bypasses RLS but we
  // only ever read the row belonging to the requested recipient.
  const { data: prefs } = await supabase
    .from('notification_preferences')
    .select('push_enabled, quiet_hours_start, quiet_hours_end, timezone')
    .eq('user_id', recipient_id)
    .maybeSingle();

  const pushEnabled = prefs?.push_enabled ?? true;
  const timezone = prefs?.timezone ?? 'UTC';

  // Durable in-app notification record. Deduplicated by dedupe_key.
  const dedupeKey =
    dedupe_key ??
    (await (async () => {
      const digest = await sha256Bytes(
        `push:${recipient_id}:${type}:${title}|${body}|${entity_type ?? ''}|${entity_id ?? ''}`,
      );
      return toHex(digest);
    })());

  const { error: notifError } = await supabase.from('notifications').insert({
    recipient_id,
    type,
    title,
    body,
    entity_type: entity_type ?? null,
    entity_id: entity_id ?? null,
    dedupe_key: dedupeKey,
  });

  if (notifError) {
    if (notifError.code === '23505') {
      return json(200, { status: 'deduplicated' });
    }
    return json(500, { error: 'insert_failed', message: notifError.message });
  }

  // Push delivery policy: disabled or quiet-hours (non-critical) => skip.
  if (!pushEnabled) {
    return json(200, { status: 'skipped', reason: 'push_disabled' });
  }
  if (inQuietHours(new Date(), timezone, prefs?.quiet_hours_start ?? undefined, prefs?.quiet_hours_end ?? undefined)) {
    return json(200, { status: 'skipped', reason: 'quiet_hours' });
  }

  if (!FCM_PROJECT_ID || !FCM_SERVICE_ACCOUNT_JSON) {
    return json(200, { status: 'skipped', reason: 'no_fcm_credentials' });
  }

  let serviceAccount: ServiceAccount;
  try {
    serviceAccount = JSON.parse(FCM_SERVICE_ACCOUNT_JSON);
  } catch {
    return json(500, { error: 'invalid_fcm_credentials' });
  }

  let accessToken: string;
  try {
    accessToken = await getAccessToken(serviceAccount);
  } catch (err) {
    console.log('send-push.fcm.token_error', { message: String((err as Error).message) });
    return json(500, { error: 'fcm_token_failed' });
  }

  const { data: tokens } = await supabase
    .from('device_tokens')
    .select('token')
    .eq('user_id', recipient_id)
    .is('revoked_at', null);

  const fcmUrl = `https://fcm.googleapis.com/v1/projects/${FCM_PROJECT_ID}/messages:send`;
  let sent = 0;
  for (const row of tokens ?? []) {
    try {
      const res = await fetch(fcmUrl, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: JSON.stringify({
          message: {
            token: row.token,
            notification: { title, body },
            data: {
              type,
              entity_type: entity_type ?? '',
              entity_id: entity_id ?? '',
            },
          },
        }),
      });
      if (res.ok) sent++;
    } catch {
      // Per-token failure must not fail the whole batch; continue.
    }
  }

  return json(200, { status: 'sent', count: sent });
});
