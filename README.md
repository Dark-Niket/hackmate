# HackMate

**Product:** HackMate — Build together. Submit on time.  
**Document status:** Implementation baseline — Flutter client scaffolded and merged; Supabase backend implemented (schema, RLS, RPCs, GitHub webhook, push dispatch).  
**Primary clients:** Android and Windows; architecture allows iOS and web later.  
**Team:** Two developers — Dev 1 (frontend/UI/UX) and Dev 2 (backend/integrations).

> HackMate is a cross-platform hackathon workspace that helps individuals and teams manage hackathons, submission milestones, task ownership, review/approval handoffs, and Git activity in one coordinated system. It is not a generic task manager, Git GUI, or surveillance tool.

---

## Repository layout

```
hackmate/
├── AGENTS.md                      # Project-wide rules for agents and contributors
├── README.md                      # This file
├── PRODUCT_BLUEPRINT.md           # Detailed product & engineering specification
├── CHANGELOG.md                   # Release history
├── .gitignore                     # OS/editor, secrets, Flutter/Android/Windows output
├── architecture/                  # Shared contracts and design records
│   ├── SYSTEM_ARCHITECTURE.md     # Component diagram and data flow
│   ├── DATA_MODEL.md              # Proposed relational schema (logical model)
│   ├── API_CONTRACT.md            # Request/response shapes, RPCs, error codes
│   └── DECISIONS.md               # Architecture decision records (ADRs)
├── design/                        # Design system and Stitch prototypes
│   ├── DESIGN_BRIEF.md
│   ├── STITCH_HANDOFF.md
│   ├── hackmate_design_system.md
│   ├── mobile_home_dashboard_next_up/
│   ├── mobile_task_detail_handoff/
│   ├── windows_desktop_home_next_up_dark/
│   └── windows_desktop_task_dependency_workspace/
├── docs/                          # Operational documentation
│   ├── CONTRIBUTING.md
│   ├── CI_CD.md                   # No-local-Flutter-build policy and signing
│   ├── SECURITY.md                # Security baseline
│   ├── FRONTEND_AUDIT.md          # Dev 1 frontend audit & client architecture
│   └── RELEASE_CHECKLIST.md       # Pre-release quality & operations checklist
├── prompts/                       # Agent master prompts
│   ├── DEV1_FRONTEND_MASTER_PROMPT.md
│   ├── DEV2_BACKEND_MASTER_PROMPT.md
│   └── GOOGLE_STITCH_MASTER_PROMPT.md
├── apps/
│   ├── client/                    # Flutter app (Android + Windows; iOS-ready)
│   │   ├── pubspec.yaml
│   │   ├── analysis_options.yaml
│   │   ├── android/               # arm64-only release signing via CI keystore
│   │   ├── windows/               # Windows desktop runner
│   │   ├── lib/
│   │   │   ├── main.dart / app.dart
│   │   │   ├── core/              # router, theme, shared widgets
│   │   │   ├── domain/            # models (hackathon, milestone, task, git, notification, team_member)
│   │   │   │   └── services/      # dependency_graph, state_machine (DAG cycle detection, transitions)
│   │   │   ├── data/              # repository interfaces + mock implementations
│   │   │   └── presentation/      # auth, home, hackathons, tasks, calendar, git, notifications, team, settings, shell
│   │   └── test/                  # dependency_graph_test, state_machine_test, widget_flows_test
│   └── backend/                   # Supabase backend (Dev 2)
│       ├── README.md              # Backend setup, env vars, migrations, RPCs, webhook, security, tests
│       ├── supabase/
│       │   ├── migrations/
│       │   │   ├── 001_initial_schema.sql   # core tables, constraints, indexes
│       │   │   ├── 002_rls_policies.sql     # RLS policies + helper auth functions
│       │   │   ├── 003_seed_data.sql        # demo / non-production seed data
│       │   │   └── 004_workflow_functions.sql # extra task columns + 4 trusted RPCs
│       │   └── seed/
│       └── functions/
│           ├── github-webhook/index.ts      # HMAC-verified, idempotent GitHub webhook
│           ├── send-push-notification/index.ts # FCM dispatch with dedupe + quiet hours
│           ├── submit-task-for-review/index.ts
│           ├── review-task/index.ts
│           ├── acknowledge-handoff/index.ts
│           └── record-milestone-submission/index.ts
└── .github/
    └── workflows/
        ├── ci.yml                 # flutter pub get, dart format, flutter analyze, flutter test
        ├── release-android.yml    # arm64 release, signed via CI keystore secrets
        └── release-windows.yml    # Windows release build on windows-latest
```

---

## Start here

1. Read `PRODUCT_BLUEPRINT.md` completely before implementing features.
2. Read `AGENTS.md` and follow its project-wide rules.
3. Dev 1: use `prompts/DEV1_FRONTEND_MASTER_PROMPT.md`.
4. Dev 2: use `prompts/DEV2_BACKEND_MASTER_PROMPT.md`.
5. Use `prompts/GOOGLE_STITCH_MASTER_PROMPT.md` to generate the design system and screen concepts.
6. Agree on API contracts in `architecture/API_CONTRACT.md` before connecting UI to backend.
7. Track decisions in `architecture/DECISIONS.md`. Do not silently change shared contracts.
8. Do **not** compile or run Flutter locally. All formatting checks, analyzer/lints, tests, and release builds run in GitHub Actions (see `docs/CI_CD.md`).

---

## Architecture at a glance

```
Flutter clients (Android / Windows / iOS-ready)
        │ HTTPS / Realtime
        ▼
┌────────────────────────────┐
│ Supabase                   │
│ Auth / Postgres / Storage  │
│ RLS / Realtime             │
└──────┬──────────┬──────────┘
       │          │
┌──────▼──────┐ ┌─▼─────────────────┐
│ Edge Functions │ Notification service│
│ (webhook/RPC) │ (FCM + local sched) │
└──────┬────────┘ └──────────────────┘
       │
┌──────▼──────────┐
│ GitHub App      │
│ REST/Webhooks   │
└─────────────────┘
```

### Client responsibilities (Dev 1)
- Render UI and navigation; cache authorized data.
- Schedule personal local reminders; subscribe to relevant Realtime channels.
- Submit user actions to trusted backend/database policies.
- Never hold service-role or GitHub App private credentials.

### Backend responsibilities (Dev 2)
- Authenticate users via Supabase Auth.
- Enforce team/hackathon/task authorization server-side and through RLS.
- Validate state transitions and dependencies (trusted RPCs).
- Persist audit/activity records.
- Receive and verify GitHub webhooks; fetch permitted GitHub metadata.
- Dispatch push notifications; reconcile reminders when deadlines/statuses change.

---

## Current state (post-merge of PR #1)

**Client (`apps/client/`, merged into `main`):**
- Full Flutter scaffold: routing (`go_router`), theme (light/dark per `design/hackmate_design_system.md`), responsive Mobile shell (bottom nav) and Windows shell (sidebar + inspector).
- Domain models matching `architecture/API_CONTRACT.md`: Hackathon, Milestone, Task, ChecklistItem, TaskReview, HandoffAcknowledgement, GitRepositorySummary, GitEvent, NotificationItem, TeamMember, UserProfile.
- Domain services: DAG cycle detection (`DependencyGraph`) and workflow state machine (`TaskStateMachine`, `MilestoneStateMachine`) preserving the prepared → submitted → confirmed distinction.
- Mock repositories (Auth, Hackathon, Task, Git, Notification) backed by labelled fixture data — clearly marked non-production.
- Screens: sign-in, onboarding, home dashboard, hackathon list/detail/form, milestone detail, task board/detail, calendar, git activity, notifications, team, settings.
- Unit + widget tests: `dependency_graph_test.dart`, `state_machine_test.dart`, `widget_flows_test.dart`.
- CI workflows: `ci.yml`, `release-android.yml` (arm64 signed), `release-windows.yml`.

**Backend (`apps/backend/`, Dev 2):**
- Schema (`001_initial_schema.sql`): profiles, teams, team_members, team_invitations, hackathons, hackathon_members, milestones, tasks (+ `downstream_recipient_id`, `linked_branch`, `pull_request_url`), task_assignees, task_checklist_items, task_dependencies, task_reviews, handoff_acknowledgements, attachments, github_installations, repositories, task_git_links, git_events, notification_preferences, device_tokens, notifications, activity_events.
- RLS (`002_rls_policies.sql`): mandatory on every user/team-owned table with helper functions `is_team_member`, `is_team_admin`, `is_hackathon_member`, `is_hackathon_admin`; client-side hiding is not authorization.
- Seed data (`003_seed_data.sql`): labelled demo fixtures — apply only to non-production environments.
- Trusted RPCs (`004_workflow_functions.sql`, SECURITY DEFINER, caller derived from `auth.uid()`): `submit_task_for_review`, `review_task`, `acknowledge_handoff`, `record_milestone_submission`.
- Edge Functions: `github-webhook` (HMAC `X-Hub-Signature-256` verification, `X-GitHub-Delivery` idempotency, safe-summary-only storage), `send-push-notification` (FCM v1, dedupe key, quiet hours, per-token isolation).
- Tests: `tests/rls/rls_test.sql`, `tests/rpc/rpc_authz_test.sql`, `tests/webhook/webhook_fixture_test.ts` (CI-gated, require a live Supabase project).

---

## Product invariants (never violate)

- **Prepared ≠ Submitted ≠ Confirmed.** Milestones explicitly separate `ready_to_submit`, `submitted` (timestamp + evidence URL), and `confirmed` (confirmation reference). Never conflate them.
- **Git activity is evidence, not proof.** A push/commit/PR never automatically marks a task approved, done, or ready for handoff. Human workflow state remains authoritative.
- **Human approval only.** Only assigned reviewers or authorized admins can approve; self-approval is blocked by default.
- **Acknowledgement ≠ Approval.** Downstream recipients acknowledge handoffs (`acknowledged`/`declined`) separately from reviewer approval.
- **Cycle-free dependencies.** Task dependencies form a DAG; cycles are rejected at creation and on update.
- **No surveillance.** No keystroke tracking, screenshots, screen recording, or productivity scoring.
- **AI extraction is advisory, optional, and requires user confirmation.** Core features work without AI.
- **Least privilege.** Secrets server-side only; RLS enforced server-side; client-side role checks are not security.

---

## Roles and ownership (per AGENTS.md §3)

| Role | Owns | Must not |
|------|------|----------|
| **Dev 1 — Frontend/UI/UX** | Flutter structure, routing, responsive layouts, design system, Android & Windows screens, client-side state, loading/empty/error/offline/permission states, local notifications, UI tests | Invent backend endpoints or DB fields; put privileged secrets in the client; bypass server authorization; treat client-side role checks as security; independently change shared API contracts |
| **Dev 2 — Backend/integrations** | Supabase schema/migrations/RLS/seed, auth & backend service logic, API contract shapes, GitHub App/webhook/event processing, push dispatch & backend automation, backend tests/security/observability | Make breaking API changes without coordinating with Dev 1; trust client-provided user IDs/roles; expose service-role keys/GitHub private keys/webhook secrets; mark tasks complete from Git events alone; add broad GitHub permissions without documented need |

---

## CI/CD (no local Flutter builds)

Per `docs/CI_CD.md` and AGENTS.md §8 / ADR-006, **developers and agents must not compile or run the Flutter app locally.** All validation runs in GitHub Actions.

- `ci.yml` (PRs + pushes): `flutter pub get`, `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test`.
- `release-android.yml` (manual/tag): `flutter build apk --release --target-platform android-arm64`, signed via CI keystore restored from GitHub secrets; uploads signed artifact.
- `release-windows.yml` (manual/tag): `flutter build windows --release` on `windows-latest`; packages and uploads artifact.

Android signing material (`hackmate-release.jks`) is generated locally with `keytool`, base64-encoded, and stored via `gh secret set` (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Windows cert (`WINDOWS_CERT_BASE64`, `WINDOWS_CERT_PASSWORD`) is optional. Keystores/certs are git-ignored and never committed.

Inspect runs with `gh run list`, `gh run view <id> --log`, `gh run download <id>`.

---

## Backend setup (Dev 2)

See `apps/backend/README.md` for the full guide. Summary:

### Required environment variables (never commit)
- `SUPABASE_URL` — Supabase project URL.
- `SUPABASE_SERVICE_ROLE_KEY` — server-side only; never in Flutter or public config.
- `HACKMATE_WEBHOOK_SECRET` — verifies `X-Hub-Signature-256`.
- `FCM_SERVER_KEY` / `FCM_PROJECT_ID` — FCM push dispatch.

Set via `gh secret set` (pipe from a file/stdin to avoid shell history). The same names are used for Edge Function runtime secrets (`supabase secrets set ...`).

### Apply migrations (in order)
```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/supabase/migrations/001_initial_schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/supabase/migrations/002_rls_policies.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/supabase/migrations/003_seed_data.sql   # non-production only
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f apps/backend/supabase/migrations/004_workflow_functions.sql
```
Or via Supabase CLI: `supabase link --project-ref <ref>` then `supabase db push`.

### Trusted RPCs (see `architecture/API_CONTRACT.md` for exact shapes)
- `submit_task_for_review(task_id, handoff_notes?, linked_branch?, pull_request_url?)`
- `review_task(task_id, decision, comment?)`
- `acknowledge_handoff(task_id, status?, note?)`
- `record_milestone_submission(milestone_id, status, evidence_url?, confirmation_reference?)`

### GitHub webhook
`POST {SUPABASE_URL}/functions/v1/github-webhook`  
Headers: `X-GitHub-Event`, `X-GitHub-Delivery` (idempotency key), `X-Hub-Signature-256`. Deploy with `--no-verify-jwt` (GitHub sends no Supabase JWT); rely on HMAC signature.

### Tests (CI-gated, require a live Supabase project)
- `tests/rls/rls_test.sql` — cross-team denial, role restrictions, ownership.
- `tests/rpc/rpc_authz_test.sql` — self-approval, forbidden transitions, dependency unlock, milestone transitions.
- `tests/webhook/webhook_fixture_test.ts` — valid/invalid/missing signatures, duplicate deliveries, out-of-order events.

---

## Security

See `docs/SECURITY.md`. Key rules:
- RLS is mandatory on every user/team-owned table; SECURITY DEFINER functions still perform explicit `auth.uid()` checks.
- Never trust client-supplied `user_id`, `role`, `owner_id`, `reviewer_id`, `actor_id`, `assignee_id` or membership claims — derive identity server-side.
- Keep service-role key, GitHub App private key, webhook secret, and FCM key server-side only. Never in Flutter or public client config.
- Verify webhook signatures before processing; deduplicate delivery IDs; use least-privilege GitHub App permissions.
- Do not ingest source code for basic Git activity; redact secrets from logs; validate external URLs and upload metadata.
- Add cross-team access denial tests before launch.

---

## Roadmap (MVP phases)

| Phase | Scope |
|-------|-------|
| **MVP-0 — Foundation** | Repo scaffold + CI; Flutter runs on Android/Windows; theme/routing/auth shell; Supabase dev environment; initial schema, RLS, seed; API contract agreed. |
| **MVP-1 — Personal hackathon tracker** | Authentication; create/edit hackathon & milestone; dashboard & calendar; local reminders; submission status/evidence; offline cache. |
| **MVP-2 — Team collaboration** | Teams & invitations; shared hackathons; task assignment & checklist; review/approval; sequential dependencies; handoff acknowledgement; activity feed & push notifications. |
| **MVP-3 — GitHub** | GitHub App setup; repository selection; webhook ingestion; branch/commit/PR activity; task-to-branch/PR linking; Git-aware notifications. |
| **MVP-4 — Polish & expansion** | Parallel/multiple dependencies; desktop-specific workflow UI; iOS client; optional Windows local Git agent; AI extraction and workflow templates. |

Do not start AI extraction or a local Git agent before the core workflow and permissions are reliable.

---

## Contract-first collaboration

Before a feature crosses the client/backend boundary:
1. Define request, response, error, and authorization behavior in `architecture/API_CONTRACT.md`.
2. Dev 2 confirms the backend shape.
3. Dev 1 implements against the agreed contract or generated mock.
4. Both update contract and tests together if it changes.

Never silently rename fields, enum values, routes, or status transitions.

---

## Contributing

See `docs/CONTRIBUTING.md` and `docs/RELEASE_CHECKLIST.md`. Work on a named feature branch (`feat/<area>-<description>`, `fix/<area>-<description>`, `docs/<description>`, `test/<area>-<description>`). Keep commits focused and descriptive. Do not force-push shared branches or rewrite another developer's work. Before committing, inspect `git diff` and keep the change set focused. Request review from the other developer for shared contracts and security-sensitive changes. Never commit `.env`, credentials, signing keys, keystores/certs, or local config.

---

## Definition of done

A feature is done only when it:
- Has agreed behavior and acceptance criteria.
- Handles loading, empty, error, and offline states.
- Enforces permissions at the backend.
- Has appropriate unit/widget/integration tests.
- Is responsive on target platforms.
- Includes accessibility basics (WCAG AA contrast where practical, no color-only status, keyboard navigation on Windows).
- Avoids hardcoded production secrets.
- Is documented where it changes contracts or architecture.
- Is reviewed by the other developer before merging.

---

## License / contact

Working name: **HackMate** (verify trademark/domain before public launch). Support/contact route available before release. See `docs/RELEASE_CHECKLIST.md` for pre-release operations.
