# HackMate Backend

Supabase-backed backend for HackMate. The Flutter client talks to Supabase Auth, Postgres, Storage and Realtime, plus trusted Edge Functions. Workflow transitions and privileged Git operations are enforced server-side; the client never decides authorization.

## Stack

- **Supabase Auth** — identities and JWTs. `auth.uid()` is the trusted caller identity for every RPC and RLS policy.
- **PostgreSQL** — relational schema, constraints, indexes and transactional workflow logic.
- **Row Level Security (RLS)** — mandatory on every user/team-owned table. RLS is the default defense; hiding controls in the client is not authorization.
- **Supabase Storage** — submission/evidence objects with scoped access and metadata validation.
- **Supabase Realtime** — live updates for relevant team/hackathon/task activity where the client subscribes.
- **Supabase Edge Functions** — TypeScript runtime for GitHub webhooks, push notification dispatch, and thin adapters around trusted RPCs.
- **GitHub App** — installation-based repository access; signed webhooks and least-privilege API calls.
- **Firebase Cloud Messaging (FCM)** — cross-device push notifications dispatched by `send-push-notification`.

## Repository layout

```text
apps/backend/
├── supabase/
│   ├── migrations/
│   │   ├── 001_initial_schema.sql          # core tables, constraints, indexes
│   │   ├── 002_rls_policies.sql            # RLS policies and helper functions
│   │   ├── 003_seed_data.sql               # demo/non-production seed data
│   │   └── 004_workflow_functions.sql      # extra task columns + 4 trusted RPCs
│   └── seed/
├── functions/
│   ├── github-webhook/index.ts
│   ├── send-push-notification/index.ts
│   ├── submit-task-for-review/index.ts
│   ├── review-task/index.ts
│   ├── acknowledge-handoff/index.ts
│   └── record-milestone-submission/index.ts
└── tests/
    ├── README.md
    ├── rls/rls_test.sql
    ├── rpc/rpc_authz_test.sql
    └── webhook/webhook_fixture_test.ts
```

`004_workflow_functions.sql` adds `tasks.downstream_recipient_id`, `tasks.linked_branch` and `tasks.pull_request_url`, matching the Flutter client domain model, and defines the four trusted RPCs. The RPCs are PostgreSQL functions; `functions/` contains the TypeScript Edge Function integrations (webhook, push, and any HTTP wrappers).

## Required environment variables

Set these in the deployed runtime and in CI. Never commit values.

| Variable | Purpose | Scope |
| --- | --- | --- |
| `SUPABASE_URL` | Supabase project URL, e.g. `https://<project-ref>.supabase.co` | Edge Functions/CI |
| `SUPABASE_SERVICE_ROLE_KEY` | Service-role key for server-side work that bypasses RLS (setup, webhook/push processing) | Server-side only; never in Flutter or public config |
| `HACKMATE_WEBHOOK_SECRET` | Shared secret for verifying `X-Hub-Signature-256` | Server-side only |
| `FCM_SERVER_KEY` | FCM server credentials used by `send-push-notification` | Server-side only |

### Set via GitHub Actions secrets (`gh secret set`)

```bash
gh secret set SUPABASE_URL --body "https://<project-ref>.supabase.co" --repo <owner>/<repo>
gh secret set SUPABASE_SERVICE_ROLE_KEY --body "<service-role-key>" --repo <owner>/<repo>
gh secret set HACKMATE_WEBHOOK_SECRET --body "<webhook-secret>" --repo <owner>/<repo>
gh secret set FCM_SERVER_KEY --body "<fcm-server-key>" --repo <owner>/<repo>
```

Prefer piping from a protected file/stdin so values do not land in shell history:

```bash
gh secret set SUPABASE_URL < supabase-url.txt
gh secret set SUPABASE_SERVICE_ROLE_KEY < service-role-key.txt
gh secret set HACKMATE_WEBHOOK_SECRET < webhook-secret.txt
gh secret set FCM_SERVER_KEY < fcm-server-key.txt
```

The same names are used for Edge Function runtime via `supabase secrets set ...`. Local `.env`/`.env.*` files are ignored by git. Never print or commit secret values, and never place the service-role key, GitHub App private key, webhook secret or FCM key in the Flutter app.

## Applying migrations and seed data

Requires the Supabase CLI and access to the target project. Use a dev/staging project for seed data; never point demo seed data at production.

### Remote (linked project)

```bash
supabase link --project-ref <project-ref>
supabase db push
```

`supabase db push` applies pending migrations in filename order (`001` → `004`).

### Local / psql

```bash
supabase start
supabase db reset
```

`supabase db reset` recreates the local database and replays migrations, including demo seed data. For an existing local database, apply in order:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/001_initial_schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/002_rls_policies.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/003_seed_data.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/004_workflow_functions.sql
```

`003_seed_data.sql` is demo fixture data (`on conflict do nothing`). Apply it only to non-production environments; production should receive schema/RLS/RPC migrations through a controlled release process, not demo rows. `004` is safe to re-run (`add column if not exists`, `create or replace function`); treat other migrations as versioned and do not edit them after they have been applied.

## Trusted RPCs

The four workflow RPCs are SECURITY DEFINER PostgreSQL functions. They derive the caller from `auth.uid()` and reject attempts to supply actor, reviewer, owner or role identity. All IDs are UUID strings; timestamps are ISO-8601 UTC strings; JSON keys are snake_case.

RPC failures return a JSON object with a stable code in `error` and a human-readable `message` (for example `{"error":"self_approval_not_allowed","message":"Self-approval is not allowed by default"}`).

### submit_task_for_review

Input:

```json
{
  "task_id": "uuid",
  "handoff_notes": "API endpoints are documented in README.",
  "linked_branch": "feature/auth-api",
  "pull_request_url": "https://github.com/org/repo/pull/12"
}
```

`handoff_notes`, `linked_branch` and `pull_request_url` are optional; supplied values are coalesced with existing values.

Output on success:

```json
{
  "task_id": "uuid",
  "status": "ready_for_review",
  "message": "Task submitted for review"
}
```

Errors:

- `not_found` — task does not exist.
- `forbidden` — caller is not an assignee or authorized hackathon admin.
- `dependency_not_satisfied` — a required dependency is not in `approved` or `done`.
- `invalid_transition` — task is `blocked`, `approved` or `done`.
- `validation_error` — acceptance checklist has incomplete items or required fields are missing.

Behaviour: verify the caller, validate the checklist and dependencies, set `ready_for_review`, record an activity event, and notify the assigned reviewer. Git metadata is evidence, not approval.

### review_task

Input:

```json
{
  "task_id": "uuid",
  "decision": "approved",
  "comment": "Acceptance criteria satisfied."
}
```

`decision` is required and must be one of `approved`, `changes_requested`, or `blocked`.

Output on success:

```json
{
  "task_id": "uuid",
  "status": "approved",
  "decision": "approved",
  "message": "Review recorded"
}
```

The returned `status` is `approved` for `approved`, `changes_requested` for `changes_requested`, and `blocked` for `blocked`.

Errors:

- `not_found` — task does not exist.
- `forbidden` — caller is not the assigned reviewer or an authorized admin.
- `self_approval_not_allowed` — the decision is `approved` and the caller is the task creator.
- `invalid_transition` — the task is not in a reviewable state (for example already `approved`/`done`, or blocked without a valid review path).
- `validation_error` — the decision is not one of the allowed values.

Behaviour: record an immutable review, update the task, re-evaluate downstream blocked tasks on approval, and notify the assignee/eligible downstream assignees. Acknowledgement is not approval.

### acknowledge_handoff

Input:

```json
{
  "task_id": "uuid",
  "status": "acknowledged",
  "note": "Received API details; starting integration."
}
```

`status` is optional and defaults to `acknowledged`; allowed values are `acknowledged` and `declined`. `note` is optional.

Output on success:

```json
{
  "task_id": "uuid",
  "recipient_id": "uuid",
  "status": "acknowledged",
  "message": "Handoff acknowledgement recorded"
}
```

Errors:

- `not_found` — task does not exist.
- `forbidden` — caller is not the task's `downstream_recipient_id`.
- `validation_error` — no downstream recipient is set, or the status is invalid.

Behaviour: insert a `handoff_acknowledgements` row, update the task's `updated_at`, and record an activity event. Acknowledgement records receipt/acceptance of responsibility and is distinct from reviewer approval; it does not approve the task.

### record_milestone_submission

Input:

```json
{
  "milestone_id": "uuid",
  "status": "submitted",
  "evidence_url": "https://portal.example.org/receipt/123",
  "confirmation_reference": "MRD-ABS-8841"
}
```

`status` is required and must be `submitted` or `confirmed`. `evidence_url` and `confirmation_reference` are optional; supplied values are coalesced with existing values.

Output on success:

```json
{
  "milestone_id": "uuid",
  "status": "submitted",
  "message": "Milestone submission recorded"
}
```

Errors:

- `not_found` — milestone does not exist.
- `forbidden` — caller is not the milestone owner or an authorized hackathon admin.
- `validation_error` — status is not `submitted` or `confirmed`.
- `milestone_not_ready` — `submitted` was requested while the milestone is not `ready_to_submit` (prepared), or `confirmed` was requested while it is not `submitted`.
- `invalid_transition` — the requested status is not a valid milestone transition (for example re-submitting a `submitted`/`confirmed` milestone, or confirming a `not_started`/`in_progress`/`ready_to_submit` milestone).

Transition rules:

| Current status | Requested | Result |
| --- | --- | --- |
| `ready_to_submit` (prepared) | `submitted` | success |
| `submitted` | `confirmed` | success |
| `not_started` / `in_progress` | `submitted` | `milestone_not_ready` / `invalid_transition` |
| `submitted` / `confirmed` | `submitted` | `invalid_transition` |
| `ready_to_submit` / `not_started` / `in_progress` | `confirmed` | `milestone_not_ready` / `invalid_transition` |

Behaviour: verify the owner/admin, enforce the transition, persist `submitted_at` on first submission, store evidence/confirmation reference, and record an activity event. Prepared, submitted and confirmed remain distinct states.

## GitHub webhook

Endpoint: `POST {SUPABASE_URL}/functions/v1/github-webhook`.

Required headers:

- `Content-Type: application/json`
- `X-GitHub-Event` — GitHub event name (`push`, `pull_request`, `pull_request_review`, etc.).
- `X-GitHub-Delivery` — unique GitHub delivery ID (UUID). This is the idempotency key; the value is stored in `git_events.provider_delivery_id` with a unique constraint.
- `X-Hub-Signature-256` — `sha256=<hex>` HMAC-SHA256 of the raw request body using `HACKMATE_WEBHOOK_SECRET`.
- Optional `User-Agent: GitHub-Hookshot/<version>`.

Request body: the raw GitHub webhook JSON. Verify the signature over the exact raw bytes before parsing or trusting any field. Do not treat the payload as trusted until verification succeeds.

Success response:

```http
HTTP/1.1 200 OK
Content-Type: application/json
```

```json
{ "ok": true, "duplicate": false }
```

Duplicate delivery:

```json
{ "ok": true, "duplicate": true }
```

A duplicate returns success and does not create a second `git_events` row, activity event or notification.

Error responses:

- `401 Unauthorized` with `{ "error": "invalid_signature", "message": "..." }` when the signature is missing or invalid.
- `400 Bad Request` with `validation_error` for malformed JSON or a missing/invalid `X-GitHub-Delivery` or `X-GitHub-Event`.
- `429 Too Many Requests` with `rate_limited`.
- `502`/`503` with `integration_unavailable` for transient downstream failures.

GitHub retries non-2xx deliveries.

Idempotency and ordering:

- Deduplicate on `X-GitHub-Delivery` before any side effects.
- Handle duplicate and out-of-order events safely; store `occurred_at` and `received_at`, and do not let an older event overwrite newer derived state.
- Persist only safe metadata. Never store secrets, installation tokens or source code.
- A push/PR event is evidence, not proof of task approval or completion. Human workflow state remains authoritative.
- Processing errors may include `github_not_connected` (installation/repository not connected) and `github_permission_missing` (GitHub App lacks required permission).

GitHub does not send a Supabase user JWT, so the webhook Edge Function must be deployed with JWT verification disabled (`supabase functions deploy github-webhook --no-verify-jwt`) and must rely on `X-Hub-Signature-256`.

## Security rules

- RLS is mandatory on every user/team-owned table. SECURITY DEFINER functions still perform explicit `auth.uid()` authorization checks.
- Never trust client-supplied `user_id`, `role`, `owner_id`, `reviewer_id`, `actor_id`, `assignee_id` or team/hackathon membership claims. Derive identity server-side.
- Keep secrets server-side: service-role key, GitHub App private key, webhook secret and FCM key. Never put them in Flutter or public client config.
- Verify webhook signatures before processing and deduplicate delivery IDs. Use least-privilege GitHub App permissions.
- Do not ingest source code for basic Git activity. Store only necessary metadata and redact secrets from logs.
- Validate external URLs and upload metadata; hash invitation tokens at rest; preserve audit records for approvals, overrides and membership changes.
- Test cross-team access denial and role restrictions before launch. CI must use a non-production Supabase project/branch, never production.

## Tests

Backend tests are CI-gated and require a live Supabase project (or branch) because RLS and `auth.uid()` need real JWTs/roles. A local mock database is not sufficient.

- RLS: `tests/rls/rls_test.sql` — multi-user/multi-team setup and assertions for cross-team denial, role restrictions, and ownership.
- RPC authorization: `tests/rpc/rpc_authz_test.sql` — self-approval, forbidden transitions, dependency checks, and milestone transitions.
- Webhook fixtures: `tests/webhook/webhook_fixture_test.ts` — valid/invalid/missing signatures, duplicate deliveries, out-of-order events, and connection/permission failures.

Run the SQL tests against a disposable Supabase database:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/tests/rls/rls_test.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/tests/rpc/rpc_authz_test.sql
```

Run the TypeScript webhook fixture test with the repository's configured test runner (Deno is the default for Supabase Edge Functions):

```bash
deno test apps/backend/tests/webhook/webhook_fixture_test.ts
```

CI supplies the secrets from GitHub Actions and uses a non-production Supabase project/branch. Never run backend tests or seed data against production. If a test fails, inspect the CI log and fix the cause; do not bypass RLS or secret checks.
