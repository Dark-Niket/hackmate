# HackMate — Detailed Product & Engineering Blueprint

**Version:** 1.0  
**Status:** Baseline specification for implementation  
**Audience:** Product team, frontend agent, backend agent, UI/UX designer, coding agents

---

# 1. Product definition

## 1.1 One-sentence definition

HackMate is a cross-platform hackathon workspace that helps individuals and teams keep track of events, deliverables, deadlines, task dependencies, approvals, handoffs, and repository activity so that important work is not forgotten and teammates can continue without chasing one another for updates.

## 1.2 Product promise

**Build together. Submit on time.**

HackMate is not intended to become a generic Jira/Linear clone or a full Git client. Its differentiator is the connection between:

1. Hackathon-specific milestones and submission requirements.
2. Tasks and people responsible for completing them.
3. Explicit review, approval and handoff workflows.
4. Git repository evidence that gives reviewers useful development context.
5. Timely reminders across desktop and mobile.

## 1.3 Problem statement

Hackathon teams commonly manage information across chat groups, spreadsheets, calendars, email, GitHub and personal reminders. This fragmentation causes:
- Missed registration, PPT, prototype, demo-video and final-submission deadlines.
- Confusion between preparing a deliverable and actually submitting it.
- Unclear task ownership and dependencies.
- Developers having to manually ask whether upstream work is ready.
- Handoffs without enough implementation context.
- Limited visibility into branches, commits, pull requests and review state.
- Team leads discovering blockers too late.

HackMate centralizes the information and automates the coordination, while leaving technical judgement and approval with humans.

## 1.4 Target users

### Primary
- Student hackathon participants.
- Small teams of 2–6 developers/designers.
- Team leads coordinating a prototype and submissions.
- Individuals entering multiple hackathons.

### Secondary
- Larger student teams.
- Clubs, college innovation cells and hackathon organizers (future scope).

## 1.5 Product principles

1. **Deadline clarity:** Every important date must have an owner, timezone, status and source.
2. **Human-controlled approval:** Git activity never automatically proves that work is complete or correct.
3. **Low friction:** Adding a hackathon or task should be quick.
4. **Useful notifications:** Notify on meaningful events; avoid notification spam.
5. **Traceability:** Users should be able to understand why a task is blocked or unlocked.
6. **Privacy by default:** Repository access is scoped and read-only unless a future feature explicitly requires more.
7. **Offline resilience:** Cached project details and locally scheduled reminders should remain useful without connectivity.
8. **Accessible, responsive UI:** Clear hierarchy, keyboard support on desktop, readable contrast and scalable layouts.
9. **No surveillance:** No keystroke tracking, screenshots, screen recording or productivity scoring.
10. **No fake intelligence:** AI extraction is advisory; extracted deadlines and requirements require user confirmation.

---

# 2. Platforms and product boundaries

## 2.1 Initial platform targets

- **Android:** First-class mobile experience.
- **Windows:** First-class desktop experience, optimized for keyboard/mouse and multitasking.
- **iOS:** Keep architecture compatible; release after the initial Android/Windows workflow is stable.
- **Web:** Not an initial commitment. Backend and responsive design should not prevent a future web client.

## 2.2 Recommended technical direction

- **Client:** Flutter, with Android and Windows targets initially. Keep platform-specific functionality behind interfaces.
- **State management:** Riverpod (or another single agreed approach; do not mix state-management patterns).
- **Navigation:** `go_router`.
- **Backend:** Supabase (PostgreSQL, Auth, Storage, Realtime, Edge Functions where appropriate).
- **Push:** Firebase Cloud Messaging for supported push delivery; local notifications for device-scheduled reminders.
- **Git provider V1:** GitHub using a GitHub App and webhooks.
- **Local Git monitoring:** Later, opt-in Windows companion/agent or a carefully scoped desktop capability. Do not silently inspect arbitrary folders.
- **AI extraction:** Later, behind a provider abstraction and server-side secrets. Core app must work without AI.
- **Testing:** Flutter unit/widget/integration tests; backend SQL/RLS tests and webhook fixture tests.
- **CI/CD (required):** No local Flutter compile/run. All Flutter formatting checks, analyzer/lints, tests, and release builds run in GitHub Actions. Android release builds are **arm64-only**, signed in CI using a release cert/keystore generated locally with secret values stored in GitHub repo secrets via `gh`. Windows release builds are produced by CI as well (see `docs/CI_CD.md`).

Before adding packages, check current stable versions and compatibility. Pin dependencies and record why nontrivial packages are used.

## 2.3 What HackMate is not

Not in V1:
- A source-code editor or Git GUI.
- An automatic code-quality judge.
- A replacement for GitHub PR review.
- A generic chat platform.
- A complete cloud drive.
- A hackathon discovery marketplace.
- A promise that notifications will bypass OS permissions, battery optimization or device restrictions.
- A system that marks work complete merely because a commit was pushed.

---

# 3. Core product modules

## 3.1 Authentication and onboarding

### Requirements
- Email/password or magic-link authentication through Supabase Auth.
- Sign out and session restoration.
- Profile display name and avatar (optional).
- Timezone preference; default from device but user can change it.
- Notification permission explanation and opt-in.
- First-run choice: create a personal workspace, create a team, or join via invitation.

### Acceptance criteria
- A signed-out user cannot access private team or hackathon data.
- Session state survives app restart.
- Permission denial does not block app usage; show a route to settings and explain the limitation.

## 3.2 Home dashboard

The dashboard answers, in this order:
1. What needs my attention now?
2. What is the next deadline?
3. Which tasks are waiting on me?
4. Which hackathons are active?

### Components
- Greeting and concise overview.
- Next critical milestone card with countdown and timezone.
- “Needs my action” list: reviews, assigned tasks, blocked tasks, acknowledgements.
- Upcoming deadlines (next 7/14 days).
- Active hackathon cards.
- Team activity summary.
- Quick actions: Add hackathon, Add milestone, Create task, Invite teammate.

### Rules
- Sort by urgency and actionable state, not by arbitrary creation time.
- Overdue items must be visible without relying on red colour alone.
- Empty states should explain the next useful action.

## 3.3 Hackathon management

A hackathon is an event/workspace containing metadata, participants, milestones, tasks, files/links and optional repository connections.

### Fields
- Name (required).
- Organizer (optional).
- Description (optional).
- Official website and submission portal URLs (optional).
- Event format: online / offline / hybrid.
- Location (optional).
- Start and end date (optional until known).
- Participation status: interested / registered / active / completed / withdrawn.
- Visibility: personal or team.
- Owner/creator.
- Timezone.
- Notes.

### User actions
- Create, edit, archive and view.
- Invite or add team members.
- Add one or more milestones.
- Attach official rulebook, poster, email or source link.
- Connect a repository.
- Duplicate a previous event's milestone template (later).

## 3.4 Milestones and submissions

A hackathon is not one deadline. It is a set of independently tracked milestones.

### Default milestone categories
- Registration.
- Team formation.
- Problem statement selection.
- Idea/abstract submission.
- PPT/PDF submission.
- Shortlisting/result announcement.
- Prototype checkpoint.
- Source-code submission.
- Demo video.
- Final presentation.
- Final submission.
- Custom.

### Milestone fields
- Title.
- Category.
- Description / instructions.
- Due date and time.
- IANA timezone.
- Source URL or source note (where the date came from).
- Required deliverable type/format.
- Submission portal URL.
- Owner or responsible team member.
- Status: not_started / in_progress / ready_to_submit / submitted / confirmed / overdue (overdue may be derived rather than persisted).
- Reminder policy.
- Attachments or links.
- Submission timestamp.
- Submission evidence URL/file.
- Confirmation reference (optional).

### Important status distinction
- **Prepared** means the artifact is ready.
- **Submitted** means someone says it was submitted and records the submission.
- **Confirmed** means there is evidence or a human confirmation that the portal accepted it.

Never conflate these states.

### Reminder defaults
Suggested defaults: 7 days, 3 days, 1 day, 6 hours, 2 hours and 30 minutes before due time. Allow per-milestone customization and quiet hours. Defaults are configurable and must not cause duplicate notifications.

### Deadline editing
When a due date changes:
- Recompute future scheduled reminders.
- Preserve audit history.
- Notify affected assignees/team members of material changes.
- Store timezone explicitly; display in each user's local timezone with the event timezone available.

## 3.5 Tasks and task board

Tasks may belong to a hackathon and optionally relate to a milestone.

### Task fields
- Title and description.
- Hackathon ID.
- Optional milestone ID.
- Assignee(s).
- Creator.
- Reviewer (optional; may differ from assignee).
- Priority: low / normal / high / urgent.
- Due date/time and timezone (optional).
- Status.
- Acceptance criteria checklist.
- Dependency links.
- Linked repository, branch, commit and pull request references.
- Handoff notes.
- Attachments/links.
- Created/updated timestamps.

### Task statuses
- backlog
- ready
- in_progress
- blocked
- ready_for_review
- changes_requested
- approved
- done

Use a documented state-transition policy. `done` means the workflow is complete; `approved` means review accepted. A task may be approved and then handed off/unlocked to downstream tasks. Avoid ambiguous duplicate statuses in UI.

### Board views
- My tasks.
- Team tasks.
- Kanban board.
- List view.
- “Waiting on others”.
- “Needs my review”.
- Overdue.

## 3.6 Workflow dependencies

### Dependency types
1. **Sequential:** B requires A.
2. **Parallel:** A and B can proceed independently.
3. **Multiple prerequisites:** C requires both A and B to reach the configured acceptable state.

Represent dependencies as a directed acyclic graph (DAG). Prevent cycles at creation and on update.

### Unlock rules
- A dependent task becomes eligible when all required prerequisites satisfy the configured condition (normally `approved`).
- A Git push alone never unlocks a task.
- If a prerequisite is reopened or approval is revoked, do not silently erase downstream work. Flag the dependency as at risk and notify the owner/reviewer.
- Manual override is permitted only to authorized team roles and must be audited.

### Handoff process
1. Assignee completes acceptance checklist and selects “Submit for review”.
2. Task enters `ready_for_review`.
3. Reviewer receives notification with task details and linked artifacts.
4. Reviewer chooses Approve or Request changes, with an optional/required comment depending on action.
5. On approval, dependencies are recalculated.
6. Newly eligible assignees receive a handoff notification.
7. Recipient can acknowledge the handoff.
8. All actions appear in the activity feed.

### Acknowledgement
Acknowledgement is not approval. It means the recipient has seen and accepted responsibility for the next action. If not acknowledged within a configurable interval, remind the recipient and optionally the team lead.

## 3.7 Reviews and approvals

Review actions:
- Approve.
- Request changes.
- Block with reason.
- Reassign reviewer (authorized roles).

Review record:
- Task ID.
- Reviewer ID.
- Decision.
- Comment.
- Linked PR/commit references.
- Timestamp.

Only authorized reviewers/team admins can approve. A task assignee cannot approve their own work by default. Small teams may configure self-review, but it must be explicit and visible.

## 3.8 GitHub integration

### V1 scope
- Connect repository using GitHub App installation.
- Select repositories explicitly.
- Read repository metadata.
- Receive signed webhook events.
- Show branches, recent commits, push activity, pull requests, PR reviews and check status where permissions/API allow.
- Link a task to a branch and/or PR.
- Notify relevant people of meaningful Git events.
- Show “last push” with timestamp and actor.

### Suggested GitHub App permissions
Start with least privilege and verify current GitHub permission names before configuration:
- Metadata: read.
- Contents: read.
- Pull requests: read (write only if a later feature truly needs it).
- Checks / commit statuses: read where needed.
- Members: avoid unless required.
Do not request write access merely for convenience.

### Webhook events to evaluate
- push
- pull_request (opened, synchronize, reopened, closed)
- pull_request_review
- check_run / check_suite (if used)
- installation / installation_repositories

### Task-to-Git linking
A task may link to:
- Repository.
- Branch.
- Pull request.
- Specific commits (optional).

Display:
- Branch name.
- Latest commit SHA (short form) and message.
- Commit author / pusher where available.
- Last push time.
- PR state and review state.
- CI/check state.
- Commits since last review (where derivable).

### Git truth model
Git events provide evidence of activity, not proof of task completion. A push must not automatically mark a task approved, done or ready for handoff. The human workflow state remains authoritative.

### Webhook processing requirements
- Verify webhook signature before processing.
- Store delivery ID and enforce idempotency.
- Handle duplicate and out-of-order events safely.
- Acknowledge quickly; process asynchronously where appropriate.
- Log event type and safe metadata, not secrets or source code.
- Retry transient failures.
- Never expose webhook secrets or installation tokens to clients.

### Future scope
- GitLab and Bitbucket.
- Opt-in Windows local agent for unpushed commits, working tree changes and local branch state.
- Never monitor arbitrary folders; user explicitly selects repositories.
- Never upload source code to the backend for basic Git status.

## 3.9 Notifications

### Notification categories
- Deadline reminders.
- Task assigned.
- Task due soon / overdue.
- Review requested.
- Review decision.
- Dependency unlocked.
- Handoff awaiting acknowledgement.
- Task blocked.
- Git push / PR / review / CI events (user-configurable).
- Deadline changed.
- Team invitation.

### Delivery
- Local scheduled notifications for personal deadlines and offline resilience.
- Push notifications for cross-device and team events.
- In-app notification centre as the durable inbox.
- Email digest is later scope.

### Notification quality rules
- Respect user preferences and quiet hours except explicitly configured critical alerts.
- Deduplicate by event/recipient/channel.
- Stop future milestone reminders after submitted/confirmed or cancellation.
- Avoid notifying every team member about every commit by default.
- Let users choose task-level and repository-level Git notification preferences.
- Deep-link to the relevant task, milestone or PR.

## 3.10 Submission vault

V1 should store links and lightweight metadata, not become a full cloud drive.

Support:
- URL links to GitHub, Google Drive, Figma, video, submission portal.
- Optional file attachments via Supabase Storage with size/type limits.
- Version label and description.
- “Submitted version” record and evidence.
- Access control inherited from the hackathon/team.

## 3.11 Activity feed

Chronological audit-friendly feed for:
- Task created/assigned/reassigned.
- Status changes.
- Review decisions.
- Handoff and acknowledgement.
- Milestone changes and submissions.
- Git events of interest.
- Member joins/leaves.

Activity feed is not a replacement for notifications. It is the durable history.

## 3.12 AI-assisted extraction (later phase)

Potential inputs:
- Hackathon website URL.
- PDF rulebook.
- Poster image.
- Email content pasted by the user.

Potential outputs:
- Suggested event metadata.
- Candidate milestones and deadlines.
- Required documents/formats.
- Submission instructions.
- Source references/page numbers when available.

Rules:
- Show extracted values for review before saving.
- Display confidence and source snippet/reference where feasible.
- Never invent missing deadlines.
- Keep AI provider credentials server-side.
- Manual entry remains available.
- Core features must work without AI.

---

# 4. Navigation and screen inventory

## 4.1 Mobile navigation

Use a compact bottom navigation:
- Home
- Hackathons
- Calendar
- Tasks
- Profile / More

Teams, Git, notifications and settings should be reachable contextually or from a More/workspace area. Do not overload the bottom bar.

### Mobile screens
1. Splash / session restoration.
2. Sign in / sign up.
3. Onboarding and notification permission.
4. Home dashboard.
5. Hackathon list.
6. Create/edit hackathon.
7. Hackathon overview.
8. Milestone list/timeline.
9. Milestone detail/edit.
10. Calendar month/week/agenda.
11. Task board/list.
12. Task detail.
13. Create/edit task.
14. Review screen.
15. Team overview.
16. Member detail / invite.
17. Git repository overview.
18. Branch / commit / PR detail.
19. Notification inbox.
20. Submission vault.
21. Profile and preferences.
22. Empty, loading, offline, error and permission states.

## 4.2 Windows navigation

Use a desktop shell with:
- Left navigation rail/sidebar.
- Workspace/team switcher.
- Main content region.
- Optional right contextual panel for task details/activity.

Desktop screens should use the extra space for:
- Split-pane task list + task detail.
- Wide Git activity and branch table.
- Timeline with dependency visualization.
- Keyboard shortcuts and context menus.
- Resizable panels where useful.

Do not merely stretch mobile cards across a desktop window.

## 4.3 Core screen priority

Build these first:
1. Home dashboard.
2. Hackathon detail with milestones.
3. Task board.
4. Task detail with handoff/review.
5. Team workspace.
6. Git repository activity.
7. Calendar.
8. Notification centre.

---

# 5. Roles and permissions

Initial roles:
- **Owner/Admin:** Manage team, members, hackathons, settings, integrations and overrides.
- **Member:** Create/update assigned tasks, add work evidence, request review, review if assigned.
- **Viewer:** Read-only access.

Permission rules:
- Team membership is required to access team-private resources.
- Only admins can change roles or remove members.
- Task assignees can update their own task and submit for review.
- Only assigned reviewers or authorized admins can approve.
- Git repository access must be scoped to connected installation/repository.
- Storage access must be enforced by team/hackathon membership.
- Enforce all permissions server-side and through Supabase RLS; client-side hiding is not security.

---

# 6. Data model overview

See `architecture/DATA_MODEL.md` for the proposed relational model.

Core entities:
- profiles
- teams
- team_members
- team_invitations
- hackathons
- hackathon_members
- milestones
- tasks
- task_assignees
- task_checklist_items
- task_dependencies
- task_reviews
- handoff_acknowledgements
- attachments
- repositories
- repository_installations
- repository_branches (optional cache)
- pull_requests
- git_events
- notifications
- notification_preferences
- activity_events
- device_tokens

Use UUID primary keys, `created_at` / `updated_at`, foreign keys and indexes. Prefer normalized relational data for permissions and workflow. Store provider payloads only when needed, minimize personal data, and avoid storing full webhook payloads indefinitely.

---

# 7. System architecture

See `architecture/SYSTEM_ARCHITECTURE.md`.

High-level:
- Flutter client (Android/Windows; iOS-ready).
- Supabase Auth.
- PostgreSQL with RLS.
- Supabase Realtime for live team updates where appropriate.
- Edge Functions or a small trusted backend service for GitHub webhooks, privileged GitHub API calls and push dispatch.
- GitHub App for repository authorization.
- FCM + local notification scheduler.
- Optional AI service later.

Do not put service-role keys, GitHub App private keys, webhook secrets or AI API keys in the Flutter app.

---

# 8. MVP scope and release plan

## MVP-0: Foundation
- Repository scaffold and CI.
- Flutter app runs on Android and Windows.
- Theme, routing, auth shell.
- Supabase local/dev environment.
- Initial schema, RLS and seed data.
- API contract agreed.

## MVP-1: Personal hackathon tracker
- Authentication.
- Create/edit hackathon.
- Create/edit milestone.
- Dashboard and calendar.
- Local reminders.
- Submission status/evidence.
- Offline cache for essential read data.

## MVP-2: Team collaboration
- Teams and invitations.
- Shared hackathons.
- Task assignment.
- Task checklist.
- Review/approval.
- Sequential dependencies.
- Handoff acknowledgement.
- Activity feed and push notifications.

## MVP-3: GitHub
- GitHub App setup.
- Repository selection.
- Webhook ingestion.
- Branch/commit/PR activity.
- Task-to-branch/PR linking.
- Git-aware notifications.

## MVP-4: Polish and expansion
- Parallel and multiple dependencies.
- Desktop-specific workflow UI.
- iOS client.
- Optional Windows local Git agent.
- AI extraction and workflow templates.

Do not start AI extraction or a local Git agent before the core workflow and permissions are reliable.

---

# 9. Non-functional requirements

## Performance
- Dashboard should show cached content quickly.
- Paginate activity and commit histories.
- Avoid unbounded Realtime subscriptions.
- Debounce search and expensive filters.
- Keep animations subtle and purposeful.

## Reliability
- Handle offline mode and reconnect.
- Idempotent webhook processing.
- Retry transient notification delivery failures.
- Never lose task status history.
- Make reminder scheduling resilient to app restarts.

## Security
- RLS on all user/team-owned tables.
- Server-side authorization for privileged actions.
- Least-privilege GitHub App permissions.
- Secrets in environment/secret manager only.
- Validate external URLs and webhook signatures.
- Avoid logging tokens, private notes or full source contents.
- Provide account and team data deletion/export strategy before public launch.

## Accessibility
- Contrast meets WCAG AA where practical.
- Don't rely on colour alone for status.
- Keyboard navigation on Windows.
- Semantic labels and screen-reader support.
- Respect text scaling and reduced-motion preferences.

## Observability
- Structured, privacy-conscious logs.
- Error reporting without secrets.
- Audit records for approvals, role changes and overrides.
- Metrics for webhook failures and notification delivery.

---

# 10. Definition of done

A feature is not done merely because it renders.

Each feature must:
- Have agreed behaviour and acceptance criteria.
- Handle loading, empty, error and offline states.
- Enforce permissions at the backend.
- Have appropriate unit/widget/integration tests.
- Be responsive on target platforms.
- Include accessibility basics.
- Avoid hardcoded production secrets.
- Be documented where it changes contracts or architecture.
- Be reviewed by the other developer before merging.

---

# 11. Product risks and mitigations

| Risk | Mitigation |
|---|---|
| Notification delivery differs by OS | Combine local and push notifications; explain permissions |
| Git events mistaken for completion | Keep Git evidence separate from human task state |
| Complex workflow overwhelms small teams | Provide simple defaults and optional advanced controls |
| RLS mistakes expose team data | Test policies with multiple users/roles |
| GitHub API rate limits | Webhooks first, cache results, paginate and back off |
| Timezone mistakes | Store UTC timestamps plus IANA timezone context |
| AI extracts incorrect deadlines | Require confirmation and preserve source |
| Desktop UI becomes stretched mobile UI | Design a distinct responsive desktop information architecture |

---

# 12. Product decisions that must remain explicit

Until the team changes these in `architecture/DECISIONS.md`, assume:
- Product name is **HackMate** (working name; verify trademark/domain before public launch).
- Flutter is the shared client framework.
- Android and Windows are initial platforms.
- Supabase is the backend.
- GitHub is the first Git provider.
- GitHub integration is read-only in the initial release.
- Human review controls task approval.
- Local Git monitoring is later, opt-in and Windows-first.
- AI features are later and never required for core functionality.
- The app does not perform employee-style surveillance.
