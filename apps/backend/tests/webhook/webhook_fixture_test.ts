import { assertEquals, assertThrows } from "https://deno.land/std/assert/mod.ts";

/* ========================================================================
   HackMate GitHub webhook fixture tests (Dev 2 backend)
   apps/backend/tests/webhook/webhook_fixture_test.ts

   These tests exercise the PURE verification / normalization logic that the
   GitHub webhook Edge Function must implement. The functions are side-effect
   free so they can run without network, secrets, or a live Supabase instance.

   NOTE: There is no Deno runtime available in this environment, so these
   tests CANNOT be executed locally. They are CI-gated via `deno test`
   (see apps/backend/tests/README.md).

   The pure functions below should be imported from the actual webhook
   handler module once it exists; they are defined here so the tests are
   self-contained and runnable in CI today.
   ======================================================================== */

const WEBHOOK_SECRET = "whsec_test_secret_do_not_commit";

async function hmacSha256(secret: string, payload: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(payload));
  const hex = Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  return `sha256=${hex}`;
}

/** Pure: verify GitHub HMAC-SHA256 signature header. */
export async function verifySignature(
  secret: string,
  payload: string,
  signature: string | null,
): Promise<boolean> {
  if (!signature) return false;
  const expected = await hmacSha256(secret, payload);
  return timingSafeEqual(expected, signature);
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

/** Pure: normalize GitHub event type; return null for ignored types. */
export function normalizeEvent(eventType: string): string | null {
  switch (eventType) {
    case "push":
    case "pull_request":
    case "pull_request_review":
      return eventType;
    default:
      return null;
  }
}

export function isIgnoredEvent(eventType: string): boolean {
  return normalizeEvent(eventType) === null;
}

/** Pure: build a safe summary that never includes secrets or the full payload. */
export function safeSummary(eventType: string, payload?: unknown): object {
  return {
    event_type: eventType,
    received_at: new Date().toISOString(),
    // `payload` and any secrets are deliberately excluded.
  };
}

/** Simulated idempotency check: duplicate provider_delivery_id is rejected. */
export interface DeliveryStore {
  hasDelivery(deliveryId: string): Promise<boolean>;
}

export async function checkIdempotent(
  store: DeliveryStore,
  deliveryId: string,
): Promise<{ ok: boolean; reason?: string }> {
  if (await store.hasDelivery(deliveryId)) {
    return { ok: false, reason: "duplicate X-GitHub-Delivery" };
  }
  return { ok: true };
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

Deno.test("webhook: valid HMAC-SHA256 signature passes", async () => {
  const payload = JSON.stringify({ ref: "refs/heads/main", commits: [] });
  const signature = await hmacSha256(WEBHOOK_SECRET, payload);
  assertEquals(await verifySignature(WEBHOOK_SECRET, payload, signature), true);
});

Deno.test("webhook: invalid HMAC signature is rejected", async () => {
  const payload = JSON.stringify({ ref: "refs/heads/main" });
  assertEquals(await verifySignature(WEBHOOK_SECRET, payload, "sha256=deadbeef"), false);
  assertEquals(await verifySignature(WEBHOOK_SECRET, payload, null), false);
  assertEquals(await verifySignature(WEBHOOK_SECRET, payload, ""), false);
});

Deno.test("webhook: signature generated with a wrong secret is rejected", async () => {
  const payload = JSON.stringify({ ref: "refs/heads/main" });
  const signature = await hmacSha256("different-secret", payload);
  assertEquals(await verifySignature(WEBHOOK_SECRET, payload, signature), false);
});

Deno.test("webhook: duplicate X-GitHub-Delivery is rejected (idempotent)", async () => {
  const seen = new Set<string>(["delivery-123"]);
  const store: DeliveryStore = {
    hasDelivery: async (id) => Promise.resolve(seen.has(id)),
  };
  const result = await checkIdempotent(store, "delivery-123");
  assertEquals(result.ok, false);
  assertEquals(result.reason, "duplicate X-GitHub-Delivery");
});

Deno.test("webhook: first delivery is accepted (idempotent)", async () => {
  const store: DeliveryStore = {
    hasDelivery: async () => Promise.resolve(false),
  };
  assertEquals((await checkIdempotent(store, "delivery-new")).ok, true);
});

Deno.test("webhook: supported events are normalized; other types ignored", () => {
  assertEquals(normalizeEvent("push"), "push");
  assertEquals(normalizeEvent("pull_request"), "pull_request");
  assertEquals(normalizeEvent("pull_request_review"), "pull_request_review");
  assertEquals(normalizeEvent("issues"), null);
  assertEquals(normalizeEvent("ping"), null);
  assertEquals(normalizeEvent("release"), null);
  assertEquals(isIgnoredEvent("push"), false);
  assertEquals(isIgnoredEvent("issues"), true);
});

Deno.test("webhook: safe_summary contains no secrets or full payload", () => {
  const secret = "super-secret-token";
  const payload = JSON.stringify({
    secret,
    ref: "refs/heads/main",
    repository: { full_name: "team/meridian-ai" },
  });
  const summary = safeSummary("push", payload);
  const json = JSON.stringify(summary);

  assertEquals(json.includes(secret), false);
  assertEquals(json.includes("super-secret-token"), false);
  assertEquals(json.includes(payload), false);
  assertEquals(json.includes("meridian-ai"), false); // full payload not leaked
  assertEquals(summary["event_type"], "push");
  assertEquals(typeof summary["received_at"], "string");
});

