# Architecture Decision Record (ADR) Log

Record material decisions here. Newest decisions go at the top.

## ADR-008 — Supabase Edge Functions + PostgreSQL RPCs for workflow transitions
**Status:** Accepted
**Date:** 2026-12-20
**Decision:** Implement trusted workflow transitions as PostgreSQL SECURITY DEFINER RPCs (`submit_task_for_review`, `review_task`, `acknowledge_handoff`, `record_milestone_submission`) in `supabase/migrations/004_workflow_functions.sql`, with authorization derived from `auth.uid()` and explicit checks for assignee/reviewer/admin, self-approval, dependencies and milestone state. GitHub webhook intake is a TypeScript Supabase Edge Function (`functions/github-webhook/index.ts`) that verifies `X-Hub-Signature-256`, deduplicates `X-GitHub-Delivery` via `git_events.provider_delivery_id`, and stores only safe metadata. Push dispatch is a separate Edge Function (`functions/send-push-notification/index.ts`) using FCM and the service-role key.
**Reason:** Keeps authorization and state transitions server-side where RLS and database constraints can enforce them, avoids trusting client-supplied actor/role IDs, and centralizes atomic workflow updates. Edge Functions keep the GitHub App private key, webhook secret and FCM credentials server-side while reusing Supabase deployment and auth.
**Alternatives:** Client-direct PostgREST inserts/updates for transitions; a separate always-on backend service; client-side transition validation only.
**Trade-off:** PostgreSQL functions couple workflow logic to schema migrations and require careful SQL/RLS testing; Edge Functions add cold starts, secret management and a distributed webhook/notification path; idempotency and out-of-order delivery must be handled explicitly; debugging spans database and Edge Function logs.

## ADR-001 — Flutter for shared clients
**Status:** Proposed baseline  
**Decision:** Use Flutter for Android and Windows initially, keeping iOS compatibility in mind.  
**Reason:** Shared UI/business logic reduces duplicated work for a two-person team.  
**Trade-off:** Windows polish and some platform integrations need explicit testing.

## ADR-002 — Supabase backend
**Status:** Proposed baseline  
**Decision:** Use Supabase Auth, PostgreSQL, Storage, Realtime and trusted functions.  
**Reason:** Fast iteration with relational data and built-in authentication.  
**Trade-off:** RLS and function security require careful design and tests.

## ADR-003 — GitHub first
**Status:** Proposed baseline  
**Decision:** Integrate GitHub first through a GitHub App and signed webhooks.  
**Reason:** Common in hackathon software teams and supports repository/PR activity.  
**Trade-off:** GitLab/Bitbucket are later providers.

## ADR-004 — Human approval is authoritative
**Status:** Accepted product rule  
**Decision:** A push, commit or merged PR does not silently mark a task approved.  
**Reason:** Repository activity is evidence, not a judgement of correctness.

## ADR-005 — No surveillance
**Status:** Accepted product rule  
**Decision:** No keystrokes, screenshots, screen recording or productivity scoring.  
**Reason:** HackMate coordinates outcomes and handoffs, not employee monitoring.

## ADR-006 — CI-only Flutter builds (no local compile/run)
**Status:** Accepted process rule  
**Decision:** Developers/agents must not compile or run the Flutter app locally. All Flutter formatting checks, analyzer/lints, tests, and builds are delegated to GitHub Actions. Android release builds are arm64-only and signed in CI using a release certificate/keystore generated locally; secret values are stored in the GitHub repo via `gh` CLI (never committed). Windows release builds are also produced by GitHub Actions.  
**Reason:** Consistent, reproducible validation; avoids local toolchain drift; keeps signing material out of developer machines/repos except controlled local generation.  
**Trade-off:** Slower feedback loop than local runs; requires disciplined CI log inspection via `gh` and good workflow caching.

## ADR-007 — Flutter client architecture (Riverpod + go_router + apps/client)
**Status:** Accepted  
**Decision:** Place the Flutter client at `apps/client/` using `flutter_riverpod` for state management, `go_router` for declarative/deep-link routing, and swappable repository interfaces backed by typed mock data until Dev 2's Supabase endpoints are live.  
**Reason:** Aligns with `AGENTS.md` §6, enforces clean separation between presentation, application state, domain rules (DAG/state machine), and data sources, and keeps Android/Windows platform code isolated.  
**Trade-off:** Requires maintaining typed mock repositories in sync with `architecture/API_CONTRACT.md`.

## Template for new decisions
### ADR-XXX — Title
- Status: Proposed / Accepted / Superseded
- Context:
- Decision:
- Alternatives:
- Consequences:
- Date:
