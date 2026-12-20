# HackMate Backend Tests

This directory contains backend (Supabase) tests written by Dev 2. They cover
row-level security (RLS), workflow RPC authorization, and GitHub webhook
fixture logic. The Flutter client is NOT touched by these tests.

## ⚠️ Live Supabase required

These tests **cannot run without a live Supabase project** (dev or staging).
There is no local Postgres, no Supabase CLI, and no Deno runtime in this
development environment. They are **CI-gated**: run them against a real
Supabase project via `psql`, and run the Deno webhook tests via `deno test` in
CI.

Do not run these against production.

## Prerequisites

- A Supabase project (dev/staging) with the `postgres` database credentials.
- The `psql` client installed.
- For webhook tests: Deno installed (CI only).

## Environment variables

```bash
# Connection string to the Supabase postgres database.
export SUPABASE_DB_URL="postgresql://postgres:<password>@<host>:5432/postgres"

# Optional: password (if not embedded in SUPABASE_DB_URL).
export PGPASSWORD="<password>"
```

The `postgres` superuser is used because fixture setup must bypass RLS; test
blocks simulate authenticated users via `auth.uid()` (see below).

## Applying the schema

Apply migrations 001-004 in order, then load seed data (003):

```bash
psql "$SUPABASE_DB_URL" -f apps/backend/supabase/migrations/001_initial_schema.sql
psql "$SUPABASE_DB_URL" -f apps/backend/supabase/migrations/002_rls_policies.sql
psql "$SUPABASE_DB_URL" -f apps/backend/supabase/migrations/003_seed_data.sql
psql "$SUPABASE_DB_URL" -f apps/backend/supabase/migrations/004_workflow_functions.sql
```

## Running the SQL tests

Run each script against the live project with `psql`:

```bash
psql "$SUPABASE_DB_URL" -f apps/backend/tests/rls/rls_test.sql
psql "$SUPABASE_DB_URL" -f apps/backend/tests/rpc/rpc_authz_test.sql
```

### How auth.uid() is simulated

Supabase implements `auth.uid()` as:

```sql
current_setting('request.jwt.claims', true)::jsonb ->> 'sub'  -- cast to uuid
```

Each test block "logs in" as a user by setting that GUC, LOCAL to the
transaction:

```sql
-- Log in as user-1 (owner)
select set_config('request.jwt.claims',
                  jsonb_build_object('sub', 'user-1'::text)::text, true);
```

Against a real Supabase project the JWT (with a `sub` claim) is supplied by
the API gateway; `set_config()` is the local-PG equivalent used here to drive
RLS and the SECURITY DEFINER RPC authorization checks.

## Running the webhook / Deno tests

`apps/backend/tests/webhook/webhook_fixture_test.ts` exercises pure HMAC
signature verification, idempotency (provider_delivery_id uniqueness), event
normalization, and safe-summary secrecy. It runs in CI only:

```bash
deno test apps/backend/tests/webhook/webhook_fixture_test.ts
```

These functions import no secrets and make no network calls, so they are safe
to run in CI without a live Supabase instance. The pure functions should be
imported from the actual webhook Edge Function handler once it exists.

## What is tested

**`tests/rls/rls_test.sql`** — RLS denial / authorization:
- Team A member cannot read Team B tasks or repository metadata (cross-team).
- Viewer cannot modify tasks.
- Member cannot self-promote to admin.
- Non-member of a team cannot read that team's private repository metadata.
- Only the assigned reviewer or a hackathon admin can insert `task_reviews`.
- A user cannot forge `reviewer_id`/`actor_id` (`auth.uid()` enforced).

**`tests/rpc/rpc_authz_test.sql`** — Workflow RPC authorization:
- `submit_task_for_review`: forbidden for non-assignee/non-admin;
  `invalid_transition` for blocked/approved/done; `validation_error` for
  incomplete checklist; success sets `ready_for_review` and creates an
  activity event.
- `review_task`: `forbidden` for non-reviewer; `self_approval_not_allowed`;
  approval unlocks downstream blocked tasks whose prereqs are satisfied.
- `acknowledge_handoff`: `forbidden` for non-recipient; success for recipient.
- `record_milestone_submission`: `forbidden` for non-owner/non-admin;
  `ready_to_submit -> submitted` and `submitted -> confirmed` ok; invalid
  transitions rejected.

**`tests/webhook/webhook_fixture_test.ts`** — Webhook logic:
- Valid HMAC-SHA256 signature passes; invalid/wrong-secret/missing rejected.
- Duplicate `X-GitHub-Delivery` rejected (idempotent via `provider_delivery_id`
  uniqueness); first delivery accepted.
- `push` / `pull_request` / `pull_request_review` normalized; other types
  ignored.
- `safe_summary` contains no secrets and not the full payload.

## Notes

- These scripts mutate seed data (e.g. milestone/task statuses). Run against a
  dev/staging project you can reset, never production.
- Tests are transaction-scoped per DO block; `set_auth_user()` applies LOCAL to
  each block so users are isolated.
- See `AGENTS.md` §7 (backend/data security) and §10 (CI: no local builds).
