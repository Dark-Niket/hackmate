-- HackMate initial schema (Dev 2 backend)
-- Aligned with architecture/DATA_MODEL.md and the Flutter client domain models
-- in apps/client/lib/domain/models/.
--
-- Naming: snake_case columns, UUID primary keys, created_at/updated_at on all
-- user-owned tables. RLS is applied in 002_rls_policies.sql.

-- Enable extensions
create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Core identity & teams
-- ---------------------------------------------------------------------------

create table profiles (
  id uuid primary key references auth.users not null,
  display_name text,
  avatar_url text,
  timezone text not null default 'UTC',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table teams (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table team_members (
  team_id uuid not null references teams(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','member','viewer')),
  joined_at timestamptz not null default now(),
  primary key (team_id, user_id)
);

create table team_invitations (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references teams(id) on delete cascade,
  invited_email text not null,
  role text not null check (role in ('owner','admin','member','viewer')),
  token_hash text not null,
  expires_at timestamptz not null,
  accepted_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Hackathons
-- ---------------------------------------------------------------------------

create table hackathons (
  id uuid primary key default gen_random_uuid(),
  team_id uuid references teams(id) on delete set null,
  created_by uuid not null references auth.users(id),
  name text not null,
  organizer text,
  description text,
  website_url text,
  submission_url text,
  format text not null check (format in ('online','offline','hybrid')),
  location text,
  timezone text not null default 'UTC',
  starts_at timestamptz,
  ends_at timestamptz,
  participation_status text not null
    check (participation_status in ('interested','registered','active','completed','withdrawn'))
    default 'interested',
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table hackathon_members (
  hackathon_id uuid not null references hackathons(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text check (role in ('owner','admin','member','viewer')),
  joined_at timestamptz not null default now(),
  primary key (hackathon_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Milestones (prepared / submitted / confirmed are distinct)
-- ---------------------------------------------------------------------------

create table milestones (
  id uuid primary key default gen_random_uuid(),
  hackathon_id uuid not null references hackathons(id) on delete cascade,
  title text not null,
  category text not null,
  description text,
  due_at timestamptz,
  timezone text not null default 'UTC',
  source_url text,
  source_note text,
  required_format text,
  submission_portal_url text,
  owner_user_id uuid references auth.users(id),
  status text not null
    check (status in ('not_started','in_progress','ready_to_submit','submitted','confirmed'))
    default 'not_started',
  submitted_at timestamptz,
  evidence_url text,
  confirmation_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Tasks & workflow
-- ---------------------------------------------------------------------------

create table tasks (
  id uuid primary key default gen_random_uuid(),
  hackathon_id uuid not null references hackathons(id) on delete cascade,
  milestone_id uuid references milestones(id) on delete set null,
  title text not null,
  description text,
  created_by uuid not null references auth.users(id),
  reviewer_id uuid references auth.users(id),
  status text not null
    check (status in ('backlog','ready','in_progress','blocked','ready_for_review','changes_requested','approved','done'))
    default 'backlog',
  priority text not null
    check (priority in ('low','normal','high','urgent'))
    default 'normal',
  due_at timestamptz,
  timezone text not null default 'UTC',
  handoff_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table task_assignees (
  task_id uuid not null references tasks(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  assigned_by uuid references auth.users(id),
  assigned_at timestamptz not null default now(),
  primary key (task_id, user_id)
);

create table task_checklist_items (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  title text not null,
  is_completed boolean not null default false,
  completed_by uuid references auth.users(id),
  completed_at timestamptz,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table task_dependencies (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  depends_on_task_id uuid not null references tasks(id) on delete cascade,
  required_state text not null check (required_state in ('approved','done')) default 'approved',
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique (task_id, depends_on_task_id),
  constraint no_self_dependency check (task_id <> depends_on_task_id)
);

create table task_reviews (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  reviewer_id uuid not null references auth.users(id),
  decision text not null check (decision in ('approved','changes_requested','blocked')),
  comment text,
  created_at timestamptz not null default now()
);

create table handoff_acknowledgements (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  recipient_id uuid not null references auth.users(id),
  status text not null check (status in ('acknowledged','declined')),
  note text,
  acknowledged_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Attachments / submission vault
-- ---------------------------------------------------------------------------

create table attachments (
  id uuid primary key default gen_random_uuid(),
  hackathon_id uuid references hackathons(id) on delete cascade,
  milestone_id uuid references milestones(id) on delete cascade,
  task_id uuid references tasks(id) on delete cascade,
  uploaded_by uuid not null references auth.users(id),
  storage_path text,
  external_url text,
  file_name text,
  mime_type text,
  size_bytes bigint,
  description text,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- GitHub integration
-- ---------------------------------------------------------------------------

create table github_installations (
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references teams(id) on delete cascade,
  installation_id bigint not null unique,
  account_login text not null,
  account_type text not null,
  installed_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table repositories (
  id uuid primary key default gen_random_uuid(),
  installation_id uuid not null references github_installations(id) on delete cascade,
  provider text not null default 'github',
  provider_repo_id bigint not null,
  full_name text not null,
  default_branch text,
  html_url text,
  is_selected boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (provider, provider_repo_id)
);

create table task_git_links (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references tasks(id) on delete cascade,
  repository_id uuid not null references repositories(id) on delete cascade,
  branch_name text,
  pull_request_number integer,
  pull_request_url text,
  linked_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table git_events (
  id uuid primary key default gen_random_uuid(),
  repository_id uuid not null references repositories(id) on delete cascade,
  provider_delivery_id text not null unique,
  event_type text not null,
  actor_login text,
  ref_name text,
  commit_sha text,
  pull_request_number integer,
  action text,
  occurred_at timestamptz,
  received_at timestamptz not null default now(),
  safe_summary jsonb not null default '{}'::jsonb
);

-- ---------------------------------------------------------------------------
-- Notifications & activity
-- ---------------------------------------------------------------------------

create table notification_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  push_enabled boolean not null default true,
  quiet_hours_start timestamptz,
  quiet_hours_end timestamptz,
  timezone text not null default 'UTC',
  git_notification_level text not null default 'all',
  milestone_reminder_offsets jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  platform text not null,
  token text not null,
  updated_at timestamptz not null default now(),
  revoked_at timestamptz
);

create table notifications (
  id uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null,
  entity_type text,
  entity_id uuid,
  dedupe_key text not null unique,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table activity_events (
  id uuid primary key default gen_random_uuid(),
  team_id uuid references teams(id) on delete set null,
  hackathon_id uuid references hackathons(id) on delete set null,
  actor_id uuid references auth.users(id),
  event_type text not null,
  entity_type text,
  entity_id uuid,
  safe_metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Indexes
-- ---------------------------------------------------------------------------

create index idx_team_members_user_id on team_members(user_id);
create index idx_hackathons_team_id_status on hackathons(team_id, participation_status);
create index idx_milestones_hackathon_due on milestones(hackathon_id, due_at);
create index idx_tasks_hackathon_status_due on tasks(hackathon_id, status, due_at);
create index idx_task_assignees_user_task on task_assignees(user_id, task_id);
create index idx_task_dependencies_task on task_dependencies(task_id);
create index idx_task_dependencies_depends_on on task_dependencies(depends_on_task_id);
create index idx_repositories_installation on repositories(installation_id);
create index idx_git_events_repo_received on git_events(repository_id, received_at desc);
create index idx_notifications_recipient on notifications(recipient_id, read_at, created_at desc);
create index idx_activity_events_team on activity_events(team_id, created_at desc);
create index idx_device_tokens_user on device_tokens(user_id);
