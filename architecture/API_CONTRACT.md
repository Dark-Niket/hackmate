# API and Client Contract — Initial Agreement

The client may use Supabase-generated typed access for straightforward CRUD, but workflow transitions, invitations, GitHub privileged operations and other security-sensitive actions must go through trusted backend functions/RPCs with server-side authorization.

This document is the shared contract. Dev 1 must not guess shapes; Dev 2 must update this file when changing them.

## Conventions

- IDs: UUID strings.
- Timestamps: ISO-8601 UTC strings.
- Timezones: IANA identifiers, e.g. `Asia/Kolkata`.
- JSON keys: snake_case at API boundary unless the team explicitly standardizes otherwise.
- Errors: stable `code`, human-readable `message`, optional `details`.
- Pagination: cursor or limit/offset; choose consistently per endpoint.
- All operations require authenticated session unless explicitly public.

## Core entities (illustrative shapes)

### Hackathon
```json
{
  "id": "uuid",
  "team_id": "uuid-or-null",
  "name": "Meridian Hackathon",
  "organizer": "Organizer",
  "description": null,
  "website_url": "https://example.org",
  "timezone": "Asia/Kolkata",
  "starts_at": null,
  "ends_at": null,
  "participation_status": "registered",
  "created_at": "2026-12-20T06:00:00Z"
}
```

### Milestone
```json
{
  "id": "uuid",
  "hackathon_id": "uuid",
  "title": "PPT submission",
  "category": "ppt_submission",
  "due_at": "2027-01-12T14:30:00Z",
  "timezone": "Asia/Kolkata",
  "status": "in_progress",
  "owner_user_id": "uuid-or-null",
  "submission_portal_url": null,
  "submitted_at": null
}
```

### Task
```json
{
  "id": "uuid",
  "hackathon_id": "uuid",
  "milestone_id": "uuid-or-null",
  "title": "Implement authentication API",
  "status": "in_progress",
  "priority": "high",
  "reviewer_id": "uuid-or-null",
  "due_at": null,
  "assignee_ids": ["uuid"]
}
```

## Required workflow actions

### Submit task for review
Input:
```json
{
  "task_id": "uuid",
  "handoff_notes": "API endpoints are documented in README.",
  "linked_branch": "feature/auth-api",
  "pull_request_url": "https://github.com/org/repo/pull/12"
}
```
Expected behaviour:
- Verify caller is an assignee or authorized admin.
- Validate required checklist/transition rules.
- Set status to `ready_for_review`.
- Create activity event.
- Notify assigned reviewer.
- Do not infer approval from Git metadata.

### Review task
Input:
```json
{
  "task_id": "uuid",
  "decision": "approved",
  "comment": "Acceptance criteria satisfied."
}
```
Decision allowed: `approved`, `changes_requested`, `blocked`.

Expected behaviour:
- Verify caller is assigned reviewer or authorized admin.
- Prevent self-approval by default.
- Record immutable review event.
- Update task state.
- Re-evaluate dependent tasks.
- Notify assignee and newly eligible downstream assignees.

### Acknowledge handoff
Input:
```json
{
  "task_id": "uuid",
  "note": "Received API details; starting integration."
}
```
Expected behaviour:
- Verify caller is an eligible downstream assignee.
- Record acknowledgement.
- Notify upstream owner if configured.

## Backend RPCs

The four trusted RPCs below augment the required workflow actions above; they do not replace them. They are SECURITY DEFINER PostgreSQL functions that derive the caller from `auth.uid()` and never accept actor, reviewer, owner, role or membership IDs in the request. All IDs are UUID strings, timestamps are ISO-8601 UTC strings, and JSON keys are snake_case. RPC failures return a stable code in `error` plus a human-readable `message`.

### submit_task_for_review

Request:
```json
{
  "task_id": "uuid",
  "handoff_notes": "API endpoints are documented in README.",
  "linked_branch": "feature/auth-api",
  "pull_request_url": "https://github.com/org/repo/pull/12"
}
```
`handoff_notes`, `linked_branch` and `pull_request_url` are optional; supplied values are coalesced with existing values.

Success output:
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

Behaviour: verify the caller, validate the checklist and dependencies, set `ready_for_review`, record an activity event, and notify the assigned reviewer. Do not infer approval from Git metadata.

### review_task

Request:
```json
{
  "task_id": "uuid",
  "decision": "approved",
  "comment": "Acceptance criteria satisfied."
}
```
`decision` is required and allowed: `approved`, `changes_requested`, `blocked`.

Success output:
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

Behaviour: record an immutable review, update the task, re-evaluate downstream blocked tasks on approval, and notify the assignee and newly eligible downstream assignees. Acknowledgement is distinct from approval.

### acknowledge_handoff

Request:
```json
{
  "task_id": "uuid",
  "status": "acknowledged",
  "note": "Received API details; starting integration."
}
```
`status` is optional and defaults to `acknowledged`; allowed values are `acknowledged` and `declined`. `note` is optional.

Success output:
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

Behaviour: insert a `handoff_acknowledgements` row, update the task's `updated_at`, and record an activity event. Acknowledgement is distinct from approval and does not approve the task.

### record_milestone_submission

Request:
```json
{
  "milestone_id": "uuid",
  "status": "submitted",
  "evidence_url": "https://portal.example.org/receipt/123",
  "confirmation_reference": "MRD-ABS-8841"
}
```
`status` is required and allowed: `submitted`, `confirmed`. `evidence_url` and `confirmation_reference` are optional; supplied values are coalesced with existing values.

Success output:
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

## GitHub webhook contract

Endpoint:
`POST {SUPABASE_URL}/functions/v1/github-webhook`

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

## Git integration contract

Client-facing repository summary:
```json
{
  "repository_id": "uuid",
  "full_name": "team/meridian",
  "html_url": "https://github.com/team/meridian",
  "default_branch": "main",
  "last_push_at": "2026-12-20T10:45:00Z",
  "branches_count": 5,
  "open_pull_requests_count": 2
}
```

Client-facing Git event:
```json
{
  "id": "uuid",
  "event_type": "push",
  "actor_login": "developer-one",
  "ref_name": "feature/auth-api",
  "commit_sha": "abcdef123456",
  "summary": "Update authentication endpoint",
  "occurred_at": "2026-12-20T10:45:00Z"
}
```

Never return installation tokens or webhook secrets.

## AI hackathon extraction contract

Endpoint:
`POST {SUPABASE_URL}/functions/v1/extract-hackathon`

Requires authenticated Supabase user JWT (`Authorization: Bearer <token>`). Extracted values are advisory and require user confirmation in the UI before saving (`AGENTS.md` §2).

Request:
```json
{
  "url": "https://unstop.com/hackathons/example",
  "raw_text": "Optional pasted page text or announcement email"
}
```
At least one of `url` or `raw_text` is required.

Success output (`200 OK`):
```json
{
  "hackathon": {
    "name": "Meridian Hackathon",
    "organizer": "Organizer",
    "description": "Short summary",
    "website_url": "https://unstop.com/hackathons/example",
    "submission_url": "https://unstop.com/hackathons/example",
    "format": "online",
    "location": null,
    "timezone": "Asia/Kolkata",
    "starts_at": "2027-01-10T09:00:00Z",
    "ends_at": "2027-01-12T18:00:00Z"
  },
  "milestones": [
    {
      "title": "Registration closes",
      "category": "registration",
      "description": null,
      "due_at": "2027-01-05T18:29:00Z",
      "timezone": "Asia/Kolkata",
      "required_format": null,
      "source_snippet": "Register before Jan 5, 11:59 PM IST",
      "confidence": "high"
    }
  ],
  "warnings": []
}
```

## Error codes (initial set)

- `unauthenticated`
- `forbidden`
- `not_found`
- `validation_error`
- `invalid_transition`
- `dependency_cycle`
- `dependency_not_satisfied`
- `reviewer_required`
- `self_approval_not_allowed`
- `github_not_connected`
- `github_permission_missing`
- `rate_limited`
- `integration_unavailable`
- `invalid_signature`
- `milestone_not_ready`

## Contract change protocol

1. Open a PR changing this file.
2. Explain compatibility impact.
3. Dev 1 and Dev 2 agree on migration strategy.
4. Update backend tests and client models/mocks in the same feature branch or coordinated PRs.
5. Do not merge a breaking contract change while the other developer's branch still relies on the old shape.
