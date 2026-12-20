import { serve } from 'https://deno.land/std/http/server.ts';
import { createClient } from 'npm:@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
// Security-critical: never log or return this value. Used only to verify signatures.
const GITHUB_WEBHOOK_SECRET = Deno.env.get('HACKMATE_WEBHOOK_SECRET')!;

const supabase = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

type NormalizedEvent = {
  eventType: string;
  actorLogin: string;
  refName: string | undefined;
  commitSha: string | undefined;
  prNumber: number | undefined;
  action: string | undefined;
  occurredAt: string | undefined;
  safeSummary: Record<string, unknown>;
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });
}

function toHex(bytes: Uint8Array): string {
  return Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
}

// Security-critical: constant-time comparison to avoid timing side-channels on
// the webhook secret verification.
function timingSafeEqual(a: string, b: string): boolean {
  const len = Math.max(a.length, b.length);
  let diff = a.length ^ b.length;
  for (let i = 0; i < len; i++) {
    diff |= (a.charCodeAt(i) ?? 0) ^ (b.charCodeAt(i) ?? 0);
  }
  return diff === 0;
}

async function hmacSha256Hex(key: string, data: string): Promise<string> {
  const keyBytes = new TextEncoder().encode(key);
  const dataBytes = new TextEncoder().encode(data);
  const cryptoKey = await crypto.subtle.importKey(
    'raw',
    keyBytes,
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('HMAC', cryptoKey, dataBytes);
  return toHex(new Uint8Array(signature));
}

function nowIso(): string {
  return new Date().toISOString();
}

function shortSha(sha: string): string {
  return sha.slice(0, 7);
}

function asRecord(value: unknown): Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value)
    ? (value as Record<string, unknown>)
    : {};
}

function normalizeEvent(
  eventType: string,
  payload: unknown,
): NormalizedEvent | null {
  const p = asRecord(payload);
  const repository = asRecord(p.repository);
  const sender = asRecord(p.sender);
  const repoFullName = String(repository.full_name ?? '');
  const repoHtmlUrl = String(repository.html_url ?? '');
  const senderLogin = String(sender.login ?? '');
  const receivedAt = nowIso();

  const baseSummary = {
    repository: { full_name: repoFullName, html_url: repoHtmlUrl },
    received_at: receivedAt,
  };

  switch (eventType) {
    case 'push': {
      const ref = String(p.ref ?? '');
      const headCommit = asRecord(p.head_commit);
      const sha = String(p.after ?? headCommit.id ?? '');
      const message = String(headCommit.message ?? '');
      const pusher = asRecord(p.pusher);
      const actor = String(pusher.name ?? senderLogin);
      const refName = ref.startsWith('refs/heads/') ? ref.slice('refs/heads/'.length) : ref;
      const summary = [
        `${actor} pushed to ${repoFullName}`,
        refName ? `@${refName}` : '',
        sha ? `(${shortSha(sha)})` : '',
        message ? `: ${message}` : '',
      ]
        .filter(Boolean)
        .join(' ');
      return {
        eventType: 'push',
        actorLogin: actor || senderLogin,
        refName: refName || undefined,
        commitSha: sha || undefined,
        prNumber: undefined,
        action: 'push',
        occurredAt: undefined,
        safeSummary: {
          ...baseSummary,
          actor,
          ref: refName,
          sha,
          action: 'push',
          summary,
        },
      };
    }
    case 'pull_request': {
      const pr = asRecord(p.pull_request);
      const action = String(p.action ?? '');
      const prUser = asRecord(pr.user);
      const actor = String(prUser.login ?? senderLogin);
      const head = asRecord(pr.head);
      const refName = String(head.ref ?? '');
      const sha = String(head.sha ?? '');
      const prNumber = Number(pr.number) || undefined;
      const title = String(pr.title ?? '');
      const state = String(pr.state ?? '');
      const occurredAt = String(pr.updated_at ?? receivedAt);
      const summary = [
        `PR ${action}`,
        `${repoFullName}#${prNumber ?? ''}`,
        title,
        refName ? `(${refName})` : '',
        state ? `[${state}]` : '',
      ]
        .filter(Boolean)
        .join(' ');
      return {
        eventType: 'pull_request',
        actorLogin: actor,
        refName: refName || undefined,
        commitSha: sha || undefined,
        prNumber,
        action,
        occurredAt: occurredAt || undefined,
        safeSummary: {
          ...baseSummary,
          pull_request: { number: prNumber, title, state },
          actor,
          ref: refName,
          sha,
          action,
          summary,
        },
      };
    }
    case 'pull_request_review': {
      const review = asRecord(p.review);
      const pr = asRecord(p.pull_request);
      const action = String(p.action ?? '');
      const reviewUser = asRecord(review.user);
      const actor = String(reviewUser.login ?? senderLogin);
      const head = asRecord(pr.head);
      const refName = String(head.ref ?? '');
      const sha = String(head.sha ?? '');
      const prNumber = Number(pr.number) || undefined;
      const state = String(review.state ?? '');
      const occurredAt = String(review.submitted_at ?? pr.updated_at ?? receivedAt);
      const summary = [
        `Review ${action}`,
        `${repoFullName}#${prNumber ?? ''}`,
        `by ${actor}`,
        state ? `(${state})` : '',
      ]
        .filter(Boolean)
        .join(' ');
      return {
        eventType: 'pull_request_review',
        actorLogin: actor,
        refName: refName || undefined,
        commitSha: sha || undefined,
        prNumber,
        action,
        occurredAt: occurredAt || undefined,
        safeSummary: {
          ...baseSummary,
          pull_request_review: { state, action },
          pr_number: prNumber,
          actor,
          ref: refName,
          sha,
          summary,
        },
      };
    }
    default:
      // Unsupported event type: acknowledge but do not process or store.
      return null;
  }
}

serve(async (req): Promise<Response> => {
  if (req.method !== 'POST') {
    return json(405, { error: 'method_not_allowed' });
  }

  const signature = req.headers.get('x-hub-signature-256') ?? '';
  const deliveryId = req.headers.get('x-github-delivery') ?? '';
  const eventType = req.headers.get('x-github-event') ?? '';

  // Security-critical: verify signature before trusting the payload. Fail closed
  // if the secret is misconfigured; do not log the secret or body.
  if (!GITHUB_WEBHOOK_SECRET) {
    return json(500, { error: 'webhook_not_configured' });
  }

  const rawBody = await req.text();
  const expected = await hmacSha256Hex(GITHUB_WEBHOOK_SECRET, rawBody);
  const provided = signature.replace(/^sha256=/i, '');
  const expectedHex = expected.replace(/^sha256=/i, '');
  if (!timingSafeEqual(provided, expectedHex)) {
    console.log('github.webhook.signature_mismatch', {
      event_type: eventType,
      delivery: deliveryId,
    });
    return json(401, { error: 'invalid_signature' });
  }

  // Idempotency: a prior delivery with this ID was already processed.
  const { data: existing } = await supabase
    .from('git_events')
    .select('id')
    .eq('provider_delivery_id', deliveryId)
    .maybeSingle();
  if (existing) {
    return json(200, { status: 'accepted', reason: 'duplicate' });
  }

  let payload: unknown;
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return json(400, { error: 'invalid_json' });
  }

  const normalized = normalizeEvent(eventType, payload);
  if (normalized === null) {
    return json(200, { status: 'accepted', reason: 'ignored' });
  }

  // Resolve repository by GitHub installation + full_name. Never trust
  // client-provided ids; installation_id comes from the signed webhook payload.
  const installation = asRecord(payload.installation);
  const installationId = installation.id;
  let repositoryId: string | null = null;
  let teamId: string | null = null;

  if (installationId !== undefined && repository.full_name) {
    const { data: inst } = await supabase
      .from('github_installations')
      .select('id, team_id')
      .eq('installation_id', installationId)
      .maybeSingle();
    if (inst) {
      teamId = inst.team_id ?? null;
      const { data: repo } = await supabase
        .from('repositories')
        .select('id')
        .eq('installation_id', inst.id)
        .eq('full_name', repository.full_name)
        .maybeSingle();
      repositoryId = repo?.id ?? null;
    }
  }

  // Insert the idempotency record. On unique-violation (race), treat as duplicate.
  const { data: inserted, error: insertError } = await supabase
    .from('git_events')
    .insert({
      repository_id: repositoryId,
      provider_delivery_id: deliveryId,
      event_type: normalized.eventType,
      actor_login: normalized.actorLogin || null,
      ref_name: normalized.refName || null,
      commit_sha: normalized.commitSha || null,
      pull_request_number: normalized.prNumber || null,
      action: normalized.action || null,
      occurred_at: normalized.occurredAt || nowIso(),
      safe_summary: normalized.safeSummary,
    })
    .select('id')
    .maybeSingle();

  let gitEventId: string | null = null;
  if (insertError) {
    if (insertError.code === '23505') {
      // Race: another worker already inserted this delivery.
      return json(200, { status: 'accepted', reason: 'duplicate' });
    }
    // Non-critical insert error: acknowledge quickly so GitHub stops redelivering,
    // log safe metadata only, do not throw.
    console.log('github.webhook.git_events_insert_error', {
      event_type: normalized.eventType,
      delivery: deliveryId,
      message: insertError.message,
    });
    return json(200, { status: 'accepted' });
  }
  gitEventId = inserted?.id ?? null;

  // Activity event is best-effort: never fail the webhook acknowledgement.
  if (gitEventId) {
    const { error: activityError } = await supabase
      .from('activity_events')
      .insert({
        team_id: teamId,
        hackathon_id: null,
        actor_id: null,
        event_type: 'git_event',
        entity_type: 'git_event',
        entity_id: gitEventId,
        safe_metadata: {
          repository_id: repositoryId,
          event_type: normalized.eventType,
          delivery_id: deliveryId,
        },
      });
    if (activityError) {
      console.log('github.webhook.activity_event_insert_error', {
        git_event_id: gitEventId,
        message: activityError.message,
      });
    }
  }

  return json(200, { status: 'accepted' });
});
