# MASTER PROMPT — GOOGLE STITCH UI/UX DESIGN GENERATION FOR HACKMATE

Act as a principal product designer, senior interaction designer and design-systems lead. Design a coherent, distinctive, production-minded interface for **HackMate**, a cross-platform hackathon workspace.

Do not create a generic task manager. Do not create a generic AI SaaS dashboard. The product's unique purpose is to coordinate hackathon deadlines, deliverables, developer tasks, reviews, handoffs and Git repository activity.

## 1. Product context

HackMate helps individual participants and small teams:
- Manage multiple hackathons.
- Track each event's separate registration, PPT/PDF, prototype, demo and final submission deadlines.
- Assign tasks to team members.
- Define sequential and parallel dependencies.
- Submit work for review.
- Approve work or request changes.
- Automatically hand work to the next eligible teammate.
- Acknowledge handoffs.
- Connect GitHub repositories and inspect branches, commits, pushes, pull requests and checks.
- See what is due, blocked, waiting for review or ready for the next developer.

The primary users are student builders and small technical teams of approximately 2–6 people. They are busy, technical, deadline-driven and often coordinating through several tools already.

## 2. Design ambition

Create an interface that feels like a carefully art-directed, premium developer productivity product: confident, precise, calm, useful and memorable.

It should look professional and modern, with a distinctive visual identity—not flashy for the sake of looking futuristic.

**The interface must be visually appealing and stand out through typography, composition, information hierarchy, component craft and interaction—not through decorative effects.**

## 3. Strict visual constraints

DO NOT USE:
- Glassmorphism or frosted-glass surfaces.
- Neon gradients, glowing borders or glowing buttons.
- Random abstract blobs or floating decorative shapes.
- Generic AI-generated SaaS dashboard templates.
- Excessive purple/blue gradients.
- Excessive rounded cards or pill-shaped everything.
- Huge empty hero areas.
- Fake charts, meaningless metrics or decorative data visualizations.
- Emoji as primary navigation icons.
- Excessive shadows.
- Overly dense tables with tiny text.
- A stretched mobile layout presented as desktop design.

Avoid the familiar “AI slop” look. Every visual element must serve information, hierarchy, navigation or a meaningful interaction.

## 4. Art direction

Explore a restrained visual direction:
- Deep ink/graphite or warm off-white surfaces.
- One memorable primary accent colour; use it consistently.
- Semantic colours for success, warning, danger, blocked and informational states.
- Strong editorial typography with a clear type scale.
- Crisp separators and subtle borders.
- Intentional whitespace.
- Carefully aligned grids.
- A small, consistent icon family (Lucide-like line icons).
- Limited corner-radius vocabulary; not every surface needs to be a card.
- High contrast and accessible text sizes.

Create both dark and light theme direction. Do not make dark mode merely black with neon accents.

## 5. Create a coherent design system first

Define:
- Brand mark/wordmark direction (simple, ownable, not a generic trophy/robot).
- Colour tokens and semantic status tokens.
- Typography families/weights and scale.
- Spacing scale.
- Radius scale.
- Border/elevation rules.
- Icon style and sizing.
- Buttons: primary, secondary, tertiary, destructive.
- Inputs, dropdowns, date/time pickers and search.
- Status badges/chips.
- Tabs, sidebars, bottom navigation.
- Cards, tables, list rows and timeline items.
- Dialogs, bottom sheets, toasts and confirmation patterns.
- Loading skeletons, empty states, error states and offline banners.
- Focus, hover, pressed, disabled and selected states.

Use consistent component rules across all screens.

## 6. Mobile app — Android first, iOS-ready

Design a realistic modern smartphone viewport.

### Mobile navigation
Use five primary destinations:
- Home
- Hackathons
- Calendar
- Tasks
- Profile/More

Do not place every feature in bottom navigation. Teams, Git, notifications and settings should be accessible contextually or through a workspace/More area.

### Required mobile screens

1. **Onboarding / sign-in**
   - Clear value proposition.
   - Minimal setup.
   - Sign in/create account.
   - Notification permission explanation at the appropriate moment, not as an unexplained blocking popup.

2. **Home dashboard**
   - Next deadline as the most prominent item.
   - “Needs my action” section: review requests, handoffs to acknowledge, tasks assigned to me and blockers.
   - Upcoming deadlines.
   - Active hackathons.
   - Team activity preview.
   - Quick add action.
   - Prioritize urgency and next action over vanity metrics.

3. **Hackathons list**
   - Active, upcoming and completed groupings.
   - Search and filters.
   - Add hackathon action.
   - Clear next milestone preview.

4. **Hackathon overview**
   - Event details.
   - Progress and participation status.
   - Next milestone.
   - Milestone timeline.
   - Team members.
   - Linked repository.
   - Clear tabs/sections.

5. **Milestone detail**
   - Deliverable name and category.
   - Exact deadline with timezone.
   - Required format/instructions.
   - Responsible person.
   - Preparation vs submitted vs confirmed state.
   - Submission link/evidence.
   - Reminder schedule.

6. **Calendar**
   - Month and agenda views.
   - Distinct but accessible event category markers.
   - Filter by hackathon.
   - Avoid a cramped miniature calendar.

7. **Task board/list**
   - My tasks and team tasks.
   - Clear status and assignee.
   - Priority and due date.
   - Waiting/review/blocked filters.
   - Do not make every task a giant card.

8. **Task detail and workflow**
   - Task title, description, assignee, reviewer and due date.
   - Acceptance checklist.
   - Dependencies with explicit reason if locked.
   - Linked Git branch/PR.
   - Handoff notes.
   - Activity and comments.
   - Primary actions change by state: Start, Submit for Review, Approve, Request Changes, Acknowledge Handoff.
   - Approval must be visually distinct from completion.

9. **Review screen**
   - Work summary.
   - Acceptance criteria.
   - Linked branch/PR and latest Git activity.
   - Approve / Request Changes / Block actions.
   - Comment field.
   - Clear warning that Git activity does not prove correctness.

10. **Team workspace**
    - Members and roles.
    - Team tasks.
    - Pending reviews and blockers.
    - Invite member.
    - Activity feed.

11. **Git repository screen**
    - Repository identity and connection state.
    - Branches.
    - Latest pushes and commits.
    - Pull requests, review state and checks.
    - Link task to branch/PR.
    - Show last push timestamp and actor.
    - Make stale data and permission errors visible.

12. **Notifications**
    - Group by Today / Earlier.
    - Clear source and deep-link context.
    - Read/unread state.
    - Useful notification preferences.

13. **Submission vault**
    - PDFs, links, repository, demo video and portal.
    - Distinguish draft assets from actual submitted evidence.

14. **Profile/settings**
    - Timezone.
    - Reminder preferences.
    - Quiet hours.
    - Theme.
    - Connected GitHub account/repositories.
    - Notification permissions.

## 7. Windows desktop app — design it as a desktop product

Create a separate Windows desktop information architecture, not a stretched phone screen.

### Desktop shell
- Persistent left sidebar with workspace/team switcher.
- Main content region.
- Optional right-side inspector/context panel.
- Clear page title and contextual actions.
- Keyboard-friendly interaction.
- Hover, focus and selected states.
- Dense information presented with comfortable row height and readable typography.

### Required desktop screens

1. Desktop home/dashboard.
2. Hackathon workspace with milestones and team status.
3. Task board with list/board toggle.
4. Split-pane task detail and activity.
5. Workflow/dependency view showing sequential and parallel tasks.
6. Git repository dashboard with branches, commits, PRs and last-push metadata.
7. Team activity feed.
8. Calendar/deadline overview.
9. Notification centre and settings.

The desktop task workspace should make it easy to inspect a task, its acceptance checklist, dependencies, linked branch/PR and handoff history without navigating through many separate pages.

## 8. Signature screens — invest extra craft

These are the screens that should make HackMate recognizable:

### A. “Next up” dashboard
A clear deadline module with:
- Event name.
- Deliverable.
- Countdown.
- Due date/time and timezone.
- Owner.
- Submission state.
- Direct action.

### B. Task handoff timeline
Show:
- Previous owner.
- Work submitted for review.
- Reviewer decision.
- Next owner.
- Handoff acknowledgement.
- Timestamps and notes.

Make the chain understandable at a glance.

### C. Dependency map
Show tasks that can run in parallel, tasks waiting on prerequisites and tasks unlocked after approval. Use clear connectors and labels. Avoid decorative node graphs that become unreadable.

### D. Git activity linked to task
Show branch, latest push, commit message, actor, PR state and checks in a concise, credible layout. Use realistic data.

## 9. Realistic sample content

Use believable sample data:
- Hackathon: “Meridian Build Challenge”
- Project: “CivicRoute”
- Team members: Aanya, Rohan, Dev, Mira (fictional)
- Branches: `feature/auth-api`, `feature/dashboard`, `fix/map-loading`
- Pull requests: `#12 Authentication API`, `#15 Dashboard integration`
- Milestones: “Idea deck PDF”, “Prototype repository”, “Demo video”, “Final pitch”
- Task: “Implement authentication API”
- Deadline examples with explicit dates and local timezone.
Clearly indicate sample/demo data in the design notes.

Avoid lorem ipsum.

## 10. Interaction and state coverage

For every important screen, design:
- Default state.
- Loading state.
- Empty state.
- Error state.
- Offline state where relevant.
- Permission denied/disconnected GitHub state where relevant.
- Hover/focus/pressed/disabled states on desktop.

Important state distinctions:
- Task `in_progress` is not `ready_for_review`.
- `ready_for_review` is not `approved`.
- `approved` is not necessarily `done`.
- A Git push is not task approval.
- A milestone `prepared` is not `submitted`.
- A handoff notification is not an acknowledgement.

## 11. Output expected from Stitch

Generate a coherent, connected set of screens, not unrelated mockups.

Deliver:
1. Brand direction and design-system sheet.
2. Colour/type/spacing/component tokens.
3. Mobile screen set.
4. Windows desktop screen set.
5. Key interaction flows.
6. Component variants and states.
7. Responsive behaviour notes.
8. Navigation map.
9. Developer handoff notes explaining component behaviour and data requirements.

Use a consistent design system across all generated screens. If a design decision is uncertain, choose the simpler, more usable option rather than adding decoration.

## 12. Quality-control pass

Before considering the design complete, critique it as a principal designer:
- Does it look distinctive without gimmicks?
- Does it avoid glassmorphism and AI-template aesthetics?
- Is the next action obvious?
- Can a user understand who owns a task and who receives the handoff?
- Can a reviewer distinguish Git activity from actual approval?
- Is the desktop experience genuinely desktop-native?
- Are dense details still readable?
- Are status colours accessible?
- Are empty/error/offline states designed?
- Is there unnecessary decoration or redundant information?

Revise weak screens before handing off.

**Final direction:** HackMate should feel like a focused, premium tool built by people who understand hackathon teams and software development—not a template dashboard with a new logo.
