# Proposed Data Model

This is a logical model. Dev 2 should convert it into reviewed SQL migrations, constraints, indexes and RLS policies. Names can be refined before first migration, but client/backend contracts must stay aligned.

## Core tables

### profiles
- id UUID PK, references auth.users
- display_name
- avatar_url nullable
- timezone (IANA)
- created_at, updated_at

### teams
- id UUID PK
- name
- slug nullable
- created_by UUID
- created_at, updated_at

### team_members
- team_id UUID FK
- user_id UUID FK
- role enum: owner, admin, member, viewer
- joined_at
- PK(team_id, user_id)

### team_invitations
- id UUID PK
- team_id
- invited_email
- role
- token_hash (never store raw invitation token)
- expires_at
- accepted_at nullable
- created_by

### hackathons
- id UUID PK
- team_id nullable (null for personal)
- created_by
- name
- organizer nullable
- description nullable
- website_url nullable
- submission_url nullable
- format enum: online, offline, hybrid
- location nullable
- timezone
- starts_at nullable
- ends_at nullable
- participation_status enum: interested, registered, active, completed, withdrawn
- archived_at nullable
- created_at, updated_at

### hackathon_members
- hackathon_id
- user_id
- role nullable
- joined_at
- PK(hackathon_id, user_id)

### milestones
- id UUID PK
- hackathon_id
- title
- category
- description nullable
- due_at nullable
- timezone
- source_url nullable
- source_note nullable
- required_format nullable
- submission_portal_url nullable
- owner_user_id nullable
- status enum: not_started, in_progress, ready_to_submit, submitted, confirmed
- submitted_at nullable
- evidence_url nullable
- confirmation_reference nullable
- created_at, updated_at

### tasks
- id UUID PK
- hackathon_id
- milestone_id nullable
- title
- description nullable
- created_by
- reviewer_id nullable
- status enum: backlog, ready, in_progress, blocked, ready_for_review, changes_requested, approved, done
- priority enum: low, normal, high, urgent
- due_at nullable
- timezone nullable
- handoff_notes nullable
- created_at, updated_at

> **Backend migration note:** Migration `004_workflow_functions.sql` adds three nullable columns to `tasks`: `downstream_recipient_id uuid references auth.users(id)`, `linked_branch text`, and `pull_request_url text`. These match the Flutter client `HackTask` domain model (`downstreamRecipientId`, `linkedBranch`, `pullRequestUrl`). The column definitions above remain the baseline; these additions are nullable and do not rename or remove any existing field.

### task_assignees
- task_id
- user_id
- assigned_by
- assigned_at
- PK(task_id, user_id)

### task_checklist_items
- id UUID PK
- task_id
- title
- is_completed
- completed_by nullable
- completed_at nullable
- sort_order

### task_dependencies
- id UUID PK
- task_id (dependent task)
- depends_on_task_id
- required_state enum: approved, done
- created_by
- created_at
- unique(task_id, depends_on_task_id)
- constraint task_id != depends_on_task_id
- application/server validation must reject cycles

### task_reviews
- id UUID PK
- task_id
- reviewer_id
- decision enum: approved, changes_requested, blocked
- comment nullable
- created_at

### handoff_acknowledgements
- id UUID PK
- task_id
- recipient_id
- acknowledged_at
- status enum: acknowledged, declined
- note nullable

### attachments
- id UUID PK
- hackathon_id nullable
- milestone_id nullable
- task_id nullable
- uploaded_by
- storage_path nullable
- external_url nullable
- file_name nullable
- mime_type nullable
- size_bytes nullable
- description nullable
- created_at

## Git integration tables

### github_installations
- id UUID PK
- team_id
- installation_id (unique)
- account_login
- account_type
- installed_by
- created_at, updated_at

### repositories
- id UUID PK
- installation_id FK
- provider (initially github)
- provider_repo_id
- full_name
- default_branch
- html_url
- is_selected
- created_at, updated_at
- unique(provider, provider_repo_id)

### task_git_links
- id UUID PK
- task_id
- repository_id
- branch_name nullable
- pull_request_number nullable
- pull_request_url nullable
- linked_by
- created_at

### git_events
- id UUID PK
- repository_id
- provider_delivery_id unique
- event_type
- actor_login nullable
- ref_name nullable
- commit_sha nullable
- pull_request_number nullable
- action nullable
- occurred_at nullable
- received_at
- safe_summary JSONB
- Do not store secrets or unnecessary full payloads.

## Notifications and activity

### notification_preferences
- user_id PK
- push_enabled
- quiet_hours_start nullable
- quiet_hours_end nullable
- timezone
- git_notification_level
- milestone_reminder_offsets JSONB

### device_tokens
- id UUID PK
- user_id
- platform
- token
- updated_at
- revoked_at nullable

### notifications
- id UUID PK
- recipient_id
- type
- title
- body
- entity_type
- entity_id
- dedupe_key unique
- read_at nullable
- created_at

### activity_events
- id UUID PK
- team_id nullable
- hackathon_id nullable
- actor_id nullable
- event_type
- entity_type
- entity_id
- safe_metadata JSONB
- created_at

## Important indexes

- team_members(user_id)
- hackathons(team_id, participation_status)
- milestones(hackathon_id, due_at)
- tasks(hackathon_id, status, due_at)
- task_assignees(user_id, task_id)
- task_dependencies(task_id), task_dependencies(depends_on_task_id)
- repositories(installation_id)
- git_events(repository_id, received_at DESC)
- notifications(recipient_id, read_at, created_at DESC)
- activity_events(team_id, created_at DESC)

## RLS design checklist

For every table, define:
- SELECT: owner or current team/hackathon member with access.
- INSERT: authenticated user with appropriate membership and creator identity.
- UPDATE: role/assignment-specific permission.
- DELETE: admin/owner or explicit owner policy.

Test at least:
- User A in Team A cannot read Team B tasks.
- Viewer cannot approve or modify tasks.
- Member cannot promote self to admin.
- Non-member cannot read private repository metadata.
- Only authorized reviewer/admin can approve.
- A user cannot forge `actor_id` or `reviewer_id`.

RLS is mandatory. Hiding controls in Flutter is not authorization.
