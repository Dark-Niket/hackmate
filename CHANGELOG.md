# Changelog

## [Unreleased]
### Added
- Flutter client (`apps/client/`) with HackMate design system (light/dark), responsive Mobile & Windows shells, Riverpod state, `go_router` deep links, mock repositories, workflow/DAG/handoff UI, Git evidence UI, and unit/widget tests (merged via PR #1, `feat/dev1-flutter-client`).
- Supabase backend (`apps/backend/`): initial schema, RLS policies, demo seed data, and trusted workflow RPCs (`submit_task_for_review`, `review_task`, `acknowledge_handoff`, `record_milestone_submission`).
- GitHub webhook Edge Function (`github-webhook`) with HMAC `X-Hub-Signature-256` verification, `X-GitHub-Delivery` idempotency, and safe-summary-only storage.
- Push notification dispatch Edge Function (`send-push-notification`) with FCM v1, dedupe keys, and quiet-hours handling.
- Backend tests (CI-gated): RLS, RPC authorization, and webhook fixture tests.
- Backend README and environment-variable guidance; updated `architecture/API_CONTRACT.md`, `DATA_MODEL.md`, and `DECISIONS.md` (ADR-008).
- Enhanced root `README.md` with product, architecture, getting-started, CI/CD, security, roadmap, and contribution guidance.

### Changed
- `architecture/API_CONTRACT.md` — added Backend RPCs section and GitHub webhook contract; new error codes `invalid_signature` and `milestone_not_ready`.
- `architecture/DATA_MODEL.md` — noted `tasks.downstream_recipient_id`, `linked_branch`, `pull_request_url`.
- `architecture/DECISIONS.md` — added ADR-008 (Supabase Edge Functions + PostgreSQL RPCs; GitHub webhook in TypeScript).

## [0.1.0] — 2026-12-20
### Added
- Initial product & engineering blueprint (`README.md`, `PRODUCT_BLUEPRINT.md`, `AGENTS.md`).
- Architecture (`architecture/`), design system (`design/`), and agent prompts (`prompts/`).
- Operational docs (`docs/`): CI/CD, security, contributing, release checklist, frontend audit.
- GitHub Actions workflows: `ci.yml`, `release-android.yml`, `release-windows.yml`.
