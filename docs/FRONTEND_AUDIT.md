# Frontend Audit & Architecture (Developer 1)

**Date:** 2026-12-20  
**Author:** Developer 1 (Frontend / UI / UX)  
**Scope:** Repository audit, Flutter client architecture (`apps/client/`), CI/CD setup, and API contract alignment.

---

## 1. Repository Audit Findings

### Existing Assets
- **Product & Process Docs:** `README.md`, `PRODUCT_BLUEPRINT.md`, `AGENTS.md`, `CHANGELOG.md`
- **Architecture:** `architecture/SYSTEM_ARCHITECTURE.md`, `architecture/DATA_MODEL.md`, `architecture/API_CONTRACT.md`, `architecture/DECISIONS.md`
- **Design System & Stitch References:** `design/DESIGN_BRIEF.md`, `design/STITCH_HANDOFF.md`, `design/hackmate_design_system.md`, and 4 Stitch HTML prototypes (`mobile_home_dashboard_next_up`, `mobile_task_detail_handoff`, `windows_desktop_home_next_up_dark`, `windows_desktop_task_dependency_workspace`)
- **CI/CD & Ops Docs:** `docs/CI_CD.md`, `docs/CONTRIBUTING.md`, `docs/SECURITY.md`, `docs/RELEASE_CHECKLIST.md`

### Gaps Identified
1. **Version Control & Remote:** No `.git` repository or `.gitignore` initialized locally; no GitHub remote configured yet.
2. **CI/CD Workflows:** `.github/workflows/` did not exist (`ci.yml`, `release-android.yml`, `release-windows.yml` required by `docs/CI_CD.md`).
3. **Flutter Client (`apps/client/`):** No Flutter project scaffold, design tokens, routing, state management, domain models, repositories, screens, or tests existed yet.
4. **Platform Targets:** Android (arm64 release + CI keystore signing) and Windows desktop (`windows-latest` release) targets need to be configured in `apps/client/`.

---

## 2. Proposed Client Architecture (`apps/client/`)

- **State Management:** `flutter_riverpod` (single agreed state-management approach per `AGENTS.md` §6).
- **Routing:** `go_router` with deep-link routes for hackathons, milestones, tasks, calendar, team, Git activity, notifications, and settings.
- **Validation Gate:** CI-only (`GitHub Actions`). No local `flutter run` / `flutter build`.

```text
apps/client/
├── pubspec.yaml
├── analysis_options.yaml
├── android/                  # arm64-only release signing via CI key.properties
├── windows/                  # Windows desktop runner
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── theme/            # Light & Dark tokens from hackmate_design_system.md
│   │   ├── router/           # go_router routes & auth redirect
│   │   └── widgets/          # Shared badges, cards, empty/error/loading states
│   ├── domain/
│   │   ├── models/           # Typed models matching architecture/API_CONTRACT.md
│   │   └── services/         # DAG cycle detection, state transition rules
│   ├── data/
│   │   └── repositories/     # Abstract interfaces + swappable mock repositories
│   ├── application/
│   │   └── providers/        # Riverpod providers & controllers
│   └── presentation/
│       ├── shell/            # Responsive Mobile (bottom nav) / Windows (sidebar + inspector)
│       ├── auth/             # Sign-in & onboarding
│       ├── home/             # "Next up" dashboard & "Needs my action"
│       ├── hackathons/       # List, create/edit, detail, milestone submission
│       ├── tasks/            # Board/list, split-pane detail, review/handoff, DAG
│       ├── team/             # Team overview & members
│       ├── git/              # Repository, branch, commit & PR evidence
│       ├── calendar/         # Deadline calendar
│       ├── notifications/    # Inbox
│       └── settings/         # Theme, timezone, notification preferences
└── test/                     # Unit & widget tests
```

---

## 3. Product Invariants Enforced in UI & Client Logic

1. **Prepared vs. Submitted vs. Confirmed:** Milestones explicitly separate `ready_to_submit`, `submitted` (with timestamp & evidence URL), and `confirmed` (with confirmation reference).
2. **Human Approval Only:** Git push/PR activity is displayed as read-only evidence (`git_repository_summary` / `git_event`) and never transitions a task to `approved` or `done`.
3. **Cycle-Free Dependencies:** Client-side DAG validator prevents cycles before submission, matching server-side `dependency_cycle` validation.
4. **Acknowledgement != Approval:** Downstream recipients explicitly acknowledge handoffs (`acknowledged` / `declined`) separately from reviewer approval (`approved` / `changes_requested` / `blocked`).
5. **No Surveillance:** Zero keystroke, screenshot, or productivity-scoring UI.

---

## 4. API Contract Dependencies for Developer 2

Dev 1's mock repositories implement the exact shapes in `architecture/API_CONTRACT.md`. When Dev 2 implements the Supabase schema and Edge Functions/RPCs, the following endpoints/RPCs are expected:
- Auth session & profile (`profiles`: `id`, `display_name`, `avatar_url`, `timezone`).
- CRUD for `hackathons`, `milestones`, `tasks`, `task_checklist_items`, `task_dependencies`.
- Trusted RPCs: `submit_task_for_review`, `review_task`, `acknowledge_handoff`, `record_milestone_submission`.
- Read endpoints for `repositories` summary and `git_events` feed.
- Notification inbox read/mark-read endpoints.
