import { serve } from 'https://deno.land/std/http/server.ts';
import { createClient } from 'npm:@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SUPABASE_ANON_KEY =
  Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
const GEMINI_API_KEY = Deno.env.get('GEMINI_API_KEY') ?? '';
const OPENAI_API_KEY = Deno.env.get('OPENAI_API_KEY') ?? '';

const ALLOWED_CATEGORIES = new Set([
  'registration',
  'team_formation',
  'problem_statement',
  'idea_abstract',
  'ppt_submission',
  'shortlisting',
  'prototype_checkpoint',
  'source_code',
  'demo_video',
  'final_presentation',
  'final_submission',
  'custom',
]);

const ALLOWED_FORMATS = new Set(['online', 'offline', 'hybrid']);

const corsHeaders = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers':
    'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'content-type': 'application/json; charset=utf-8',
    },
  });
}

function isBlockedHost(hostname: string): boolean {
  const host = hostname.toLowerCase();
  if (
    host === 'localhost' ||
    host === '0.0.0.0' ||
    host === '::1' ||
    host.endsWith('.local') ||
    host.endsWith('.internal')
  ) {
    return true;
  }
  const ipv4 = /^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$/.exec(host);
  if (ipv4) {
    const [a, b] = [Number(ipv4[1]), Number(ipv4[2])];
    if (
      a === 10 ||
      a === 127 ||
      (a === 169 && b === 254) ||
      (a === 172 && b >= 16 && b <= 31) ||
      (a === 192 && b === 168)
    ) {
      return true;
    }
  }
  return false;
}

function stripHtmlToText(html: string): {
  title: string;
  description: string;
  structured: string;
  visibleText: string;
} {
  const titleMatch = /<title[^>]*>([\s\S]*?)<\/title>/i.exec(html);
  const ogTitleMatch =
    /<meta[^>]+property=["']og:title["'][^>]+content=["']([^"']+)["']/i.exec(
      html,
    );
  const ogDescMatch =
    /<meta[^>]+(?:property=["']og:description["']|name=["']description["'])[^>]+content=["']([^"']+)["']/i.exec(
      html,
    );

  const structuredChunks: string[] = [];
  const jsonLdRegex =
    /<script[^>]+type=["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi;
  for (const match of html.matchAll(jsonLdRegex)) {
    if (match[1]) structuredChunks.push(match[1].trim().slice(0, 6000));
  }

  const nextDataMatch =
    /<script[^>]+id=["']__NEXT_DATA__["'][^>]*>([\s\S]*?)<\/script>/i.exec(
      html,
    );
  if (nextDataMatch?.[1]) {
    structuredChunks.push(nextDataMatch[1].trim().slice(0, 12000));
  }

  const cleaned = html
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<noscript[\s\S]*?<\/noscript>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/g, ' ')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/\s+/g, ' ')
    .trim();

  return {
    title: (ogTitleMatch?.[1] ?? titleMatch?.[1] ?? '').trim(),
    description: (ogDescMatch?.[1] ?? '').trim(),
    structured: structuredChunks.join('\n').slice(0, 14000),
    visibleText: cleaned.slice(0, 14000),
  };
}

function buildExtractionPrompt(sourceUrl: string | null, content: string): string {
  return `You are extracting hackathon details and submission deadlines for HackMate.
Return ONLY valid JSON (no markdown fences) matching this exact schema:
{
  "hackathon": {
    "name": "string",
    "organizer": "string or null",
    "description": "short 1-2 sentence summary or null",
    "website_url": "string or null",
    "submission_url": "string or null",
    "format": "online | offline | hybrid",
    "location": "string or null",
    "timezone": "IANA timezone e.g. Asia/Kolkata or UTC",
    "starts_at": "ISO-8601 UTC string or null",
    "ends_at": "ISO-8601 UTC string or null"
  },
  "milestones": [
    {
      "title": "string",
      "category": "registration | team_formation | problem_statement | idea_abstract | ppt_submission | shortlisting | prototype_checkpoint | source_code | demo_video | final_presentation | final_submission | custom",
      "description": "string or null",
      "due_at": "ISO-8601 UTC string (required if milestone has a date/time)",
      "timezone": "IANA timezone e.g. Asia/Kolkata",
      "required_format": "string or null",
      "source_snippet": "short quote from the page",
      "confidence": "high | medium | low"
    }
  ],
  "warnings": ["string"]
}

Rules:
- NEVER invent deadlines or dates that are not present in the source text.
- Convert IST (UTC+05:30) or other local times accurately to ISO-8601 UTC ("...Z") while keeping the IANA timezone field (e.g. "Asia/Kolkata").
- Only include milestones that have a clear date/time.
- Source URL: ${sourceUrl ?? 'not provided'}

Content:
${content}`;
}

async function callGemini(prompt: string): Promise<Record<string, unknown>> {
  const endpoint =
    `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${encodeURIComponent(GEMINI_API_KEY)}`;
  const res = await fetch(endpoint, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: {
        temperature: 0.1,
        responseMimeType: 'application/json',
      },
    }),
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Gemini API error (${res.status}): ${errText.slice(0, 200)}`);
  }
  const data = await res.json();
  const text =
    data?.candidates?.[0]?.content?.parts?.[0]?.text ?? '';
  return JSON.parse(text);
}

async function callOpenAI(prompt: string): Promise<Record<string, unknown>> {
  const res = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      authorization: `Bearer ${OPENAI_API_KEY}`,
    },
    body: JSON.stringify({
      model: 'gpt-4o-mini',
      temperature: 0.1,
      response_format: { type: 'json_object' },
      messages: [{ role: 'user', content: prompt }],
    }),
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`OpenAI API error (${res.status}): ${errText.slice(0, 200)}`);
  }
  const data = await res.json();
  const text = data?.choices?.[0]?.message?.content ?? '';
  return JSON.parse(text);
}

function sanitizeResult(
  raw: Record<string, unknown>,
  sourceUrl: string | null,
): Record<string, unknown> {
  const h = (raw.hackathon as Record<string, unknown>) ?? {};
  const formatRaw = String(h.format ?? 'online').toLowerCase();
  const format = ALLOWED_FORMATS.has(formatRaw) ? formatRaw : 'online';
  const rawMilestones = Array.isArray(raw.milestones) ? raw.milestones : [];

  const milestones = rawMilestones
    .filter((m): m is Record<string, unknown> => m !== null && typeof m === 'object')
    .filter((m) => typeof m.due_at === 'string' && !Number.isNaN(Date.parse(m.due_at)))
    .map((m) => {
      const cat = String(m.category ?? 'custom');
      return {
        title: String(m.title ?? 'Milestone').slice(0, 140),
        category: ALLOWED_CATEGORIES.has(cat) ? cat : 'custom',
        description: typeof m.description === 'string' ? m.description : null,
        due_at: new Date(String(m.due_at)).toISOString(),
        timezone: typeof m.timezone === 'string' && m.timezone ? m.timezone : 'Asia/Kolkata',
        required_format:
          typeof m.required_format === 'string' ? m.required_format : null,
        source_snippet:
          typeof m.source_snippet === 'string' ? m.source_snippet.slice(0, 220) : null,
        confidence:
          m.confidence === 'high' || m.confidence === 'medium' || m.confidence === 'low'
            ? m.confidence
            : 'medium',
      };
    });

  const warnings = Array.isArray(raw.warnings)
    ? raw.warnings.map((w) => String(w))
    : [];

  return {
    hackathon: {
      name: String(h.name ?? '').trim(),
      organizer: typeof h.organizer === 'string' ? h.organizer : null,
      description: typeof h.description === 'string' ? h.description : null,
      website_url: typeof h.website_url === 'string' ? h.website_url : sourceUrl,
      submission_url:
        typeof h.submission_url === 'string' ? h.submission_url : sourceUrl,
      format,
      location: typeof h.location === 'string' ? h.location : null,
      timezone: typeof h.timezone === 'string' && h.timezone ? h.timezone : 'Asia/Kolkata',
      starts_at:
        typeof h.starts_at === 'string' && !Number.isNaN(Date.parse(h.starts_at))
          ? new Date(h.starts_at).toISOString()
          : null,
      ends_at:
        typeof h.ends_at === 'string' && !Number.isNaN(Date.parse(h.ends_at))
          ? new Date(h.ends_at).toISOString()
          : null,
    },
    milestones,
    warnings,
  };
}

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return json(405, { error: 'validation_error', message: 'Method not allowed' });
  }

  const authHeader = req.headers.get('authorization') ?? '';
  const token = authHeader.startsWith('Bearer ') ? authHeader.slice(7) : '';
  if (!token) {
    return json(401, { error: 'unauthenticated', message: 'Missing bearer token' });
  }

  const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
  const { data: userData, error: userError } = await supabase.auth.getUser(token);
  if (userError || !userData?.user) {
    return json(401, { error: 'unauthenticated', message: 'Invalid session' });
  }

  let body: { url?: string; raw_text?: string };
  try {
    body = await req.json();
  } catch {
    return json(400, { error: 'validation_error', message: 'Invalid JSON body' });
  }

  const urlStr = typeof body.url === 'string' ? body.url.trim() : '';
  const rawText = typeof body.raw_text === 'string' ? body.raw_text.trim() : '';

  if (!urlStr && !rawText) {
    return json(400, {
      error: 'validation_error',
      message: 'Provide a hackathon URL or paste the page text.',
    });
  }

  let pageMeta = { title: '', description: '', structured: '', visibleText: '' };
  const warnings: string[] = [];

  if (urlStr) {
    let parsed: URL;
    try {
      parsed = new URL(urlStr);
    } catch {
      return json(400, { error: 'validation_error', message: 'Invalid URL' });
    }
    if (
      (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') ||
      isBlockedHost(parsed.hostname)
    ) {
      return json(400, {
        error: 'validation_error',
        message: 'URL must be a public http:// or https:// website.',
      });
    }

    try {
      const controller = new AbortController();
      const timer = setTimeout(() => controller.abort(), 10000);
      const pageRes = await fetch(parsed.toString(), {
        signal: controller.signal,
        headers: {
          'user-agent':
            'Mozilla/5.0 (compatible; HackMateBot/1.0; +https://hackmate.app)',
          accept: 'text/html,application/xhtml+xml,application/json',
        },
      });
      clearTimeout(timer);

      if (!pageRes.ok) {
        warnings.push(
          `Website returned HTTP ${pageRes.status}. If it blocks automated fetching, paste the page text instead.`,
        );
      } else {
        const html = await pageRes.text();
        pageMeta = stripHtmlToText(html);
      }
    } catch (err) {
      warnings.push(
        `Could not fetch URL (${err instanceof Error ? err.message : 'network error'}). Paste the page text instead.`,
      );
    }
  }

  const combinedContent = [
    pageMeta.title ? `Page Title: ${pageMeta.title}` : '',
    pageMeta.description ? `Meta Description: ${pageMeta.description}` : '',
    pageMeta.structured ? `Structured Data:\n${pageMeta.structured}` : '',
    pageMeta.visibleText ? `Page Text:\n${pageMeta.visibleText}` : '',
    rawText ? `User Pasted Text:\n${rawText.slice(0, 14000)}` : '',
  ]
    .filter(Boolean)
    .join('\n\n');

  if (!combinedContent) {
    return json(422, {
      error: 'validation_error',
      message:
        warnings[0] ?? 'No readable content found. Try pasting the event text.',
    });
  }

  if (!GEMINI_API_KEY && !OPENAI_API_KEY) {
    return json(200, {
      hackathon: {
        name: pageMeta.title,
        organizer: null,
        description: pageMeta.description || null,
        website_url: urlStr || null,
        submission_url: urlStr || null,
        format: 'online',
        location: null,
        timezone: 'Asia/Kolkata',
        starts_at: null,
        ends_at: null,
      },
      milestones: [],
      warnings: [
        ...warnings,
        'AI extraction key (GEMINI_API_KEY or OPENAI_API_KEY) is not configured on Supabase Edge Functions yet; extracted basic page metadata only.',
      ],
    });
  }

  try {
    const prompt = buildExtractionPrompt(urlStr || null, combinedContent);
    const extracted = GEMINI_API_KEY
      ? await callGemini(prompt)
      : await callOpenAI(prompt);
    const sanitized = sanitizeResult(extracted, urlStr || null);
    const existingWarnings = Array.isArray(sanitized.warnings)
      ? (sanitized.warnings as string[])
      : [];
    sanitized.warnings = [...warnings, ...existingWarnings];
    return json(200, sanitized);
  } catch (err) {
    return json(502, {
      error: 'integration_unavailable',
      message: err instanceof Error ? err.message : 'AI extraction failed',
    });
  }
});
