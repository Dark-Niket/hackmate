# AGENTS.md — Instructions for AI Coding Agents

This file applies to every AI agent and human contributor working in this repository.

## 1. Read before changing code

Before implementation:
1. Read `README.md`.
2. Read `PRODUCT_BLUEPRINT.md`.
3. Read the relevant architecture documents.
4. Inspect the existing repository and current git status.
5. Identify the files and contracts your change will affect.

Do not assume the repository is empty. Preserve working code and existing conventions.

## 2. Product invariants

- HackMate is a hackathon-focused workspace, not a generic task manager.
- A hackathon can have many independently tracked milestones.
- Prepared, submitted and confirmed are distinct states.
- Git push activity is evidence, never proof of completion or approval.
- Approval is a human workflow action.
- Dependencies must be cycle-free.
- Acknowledgement is distinct from approval.
- Core functionality must work without AI.
- No surveillance features (keystrokes, screenshots, screen recording, productivity scoring).
- AI-extracted dates and requirements require user confirmation.

## 3. Two-developer ownership

### Dev 1 — Frontend/UI/UX
Owns:
- Flutter app structure, routing, responsive layouts and design system.
- Android and Windows screens.
- Client-side state and presentation logic.
- Loading, empty, error, offline and permission states.
- Local notification presentation/scheduling integration.
- Accessibility and UI tests.

Must not:
- Invent backend endpoints or database fields.
- Put privileged secrets in the client.
- bypass server authorization.
- treat client-side role checks as security.
- independently change shared API contracts.

### Dev 2 — Backend/integrations
Owns:
- Supabase schema, migrations, RLS and seed data.
- Auth and backend service logic.
- API contract and typed response shapes.
- GitHub App, webhook verification and event processing.
- Push notification dispatch and backend automation.
- Backend tests, security and observability.

Must not:
- make breaking API changes without coordinating with Dev 1.
- trust client-provided user IDs or roles.
- expose service-role keys, GitHub private keys or webhook secrets.
- mark tasks complete from Git events alone.
- add broad GitHub permissions without documented need.

### Shared ownership
- Product behaviour and acceptance criteria.
- Architecture decisions.
- End-to-end testing.
- Release readiness and documentation.

## 4. Contract-first collaboration

Before a feature crosses the client/backend boundary:
1. Define the request, response, error and authorization behaviour in `architecture/API_CONTRACT.md`.
2. Dev 2 confirms the backend shape.
3. Dev 1 implements against the agreed contract or generated mock.
4. Both update contract and tests together if it changes.

Validation/build rule (project-wide): no local Flutter compile/run. All Flutter formatting checks, analyzer/lints, tests, and release builds run in GitHub Actions (arm64 Android release + Windows release). Signing material is generated locally and stored as GitHub repo secrets via `gh` (never committed).

Never silently rename fields, enum values, routes or status transitions.

## 5. Coding standards

- Follow existing language/framework conventions.
- Prefer small, cohesive files and clear names.
- Avoid giant widgets, giant service classes and god objects.
- Keep business logic out of presentation widgets.
- Use typed models and explicit error handling.
- Avoid `dynamic` unless justified.
- Avoid duplicated business rules across client and backend.
- Use migrations for schema changes; do not rely on manual dashboard-only edits.
- Keep dependencies minimal; explain new dependencies in the PR.
- No placeholder buttons that appear functional but do nothing.
- No fake live data in production screens. Clearly label fixtures/demo data.
- Do not suppress compiler, analyzer or test errors without explanation.

## 6. Flutter-specific guidance

- Use one agreed state-management approach (default: Riverpod).
- Use `go_router` or the router already established by the repository.
- Separate presentation, application/state, domain and data concerns proportionately.
- Keep platform-specific code behind interfaces.
- Design Android and Windows deliberately; do not simply scale mobile layouts.
- Provide keyboard navigation and sensible focus order on Windows.
- Include loading, empty, error, offline and permission-denied states.
- Add widget tests for important interaction flows.
- Check platform support before adopting packages.

## 7. Backend and data security

- Enforce ownership and team membership in RLS and trusted server logic.
- Never trust client-supplied `role`, `owner_id`, `team_id` or reviewer identity without checking authorization.
- Use least privilege.
- Verify GitHub webhook signatures and deduplicate delivery IDs.
- Keep privileged secrets server-side.
- Validate URLs and uploaded file metadata.
- Do not log access tokens, secrets or unnecessary private data.
- Add tests for cross-team access denial.
- Preserve audit history for approvals, overrides and membership changes.

## 8. Git workflow

- Work on a named feature branch.
- Keep commits focused and descriptive.
- Do not force-push shared branches.
- Do not rewrite another developer's work.
- Do not commit `.env`, credentials, signing keys, private keys, keystores/certs, or local config.
- Before committing, inspect `git diff` and keep the change set focused.
- Do not compile or run the Flutter app locally. All Flutter analysis, tests, and builds are delegated to GitHub Actions (see `docs/CI_CD.md`). Use `gh` to check workflow status/logs.
- Do not claim a test/build passed unless the GitHub Actions run actually passed.
- Do not stage unrelated files.

Suggested branch names:
- `feat/<area>-<short-description>`
- `fix/<area>-<short-description>`
- `docs/<short-description>`
- `test/<area>-<short-description>`

## 9. Agent execution protocol

For each task:
1. State the intended outcome and assumptions briefly.
2. Inspect relevant files and tests.
3. Identify shared contracts affected.
4. Implement the smallest complete vertical slice.
5. Do not run Flutter locally; push/dispatch GitHub Actions for formatting checks, analyzer/lints, tests, and builds.
6. Inspect the diff for unrelated changes and secrets.
7. Update docs/contracts if behaviour changed.
8. Report changed files, CI runs checked (via `gh`), actual results, limitations and follow-up work.

If a requirement is ambiguous, do not invent a product rule that changes workflow/security. Record the ambiguity and ask the human or propose a clearly labelled option.

## 10. UI quality bar

- Professional, distinctive and restrained.
- No glassmorphism.
- No excessive gradients, glowing borders, random blobs or generic AI-generated dashboard tropes.
- Strong typography, spacing, hierarchy and purposeful colour.
- Realistic content and believable states.
- Consistent components and interaction patterns.
- Use icons consistently; do not mix emoji as primary interface icons.
- Avoid dense dashboards that show every metric at once.
- Make the next action obvious.

## 11. Completion report format

At the end of a task, report:
- Summary.
- Files changed.
- Behaviour implemented.
- Tests/analyzers run and exact outcome.
- Known limitations.
- API/schema changes.
- Any action required from the other developer.
