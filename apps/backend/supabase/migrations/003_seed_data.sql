-- HackMate seed data (Dev 2 backend)
-- Demo fixture data only; clearly non-production. Mirrors MockData in the
-- Flutter client so Dev 1 can wire real data against it.
--
-- Creates auth.users first so all foreign-key references (teams.created_by,
-- profiles.id, task assignees/reviewers, etc.) resolve correctly.

-- Demo auth users (email-confirmed, no email verification flow needed)
insert into auth.users (id, email, encrypted_password, email_confirmed_at,
  created_at, updated_at, raw_app_meta_data, raw_user_meta_data, role)
values
  ('3e55396a-d826-4d66-a3b5-f005a708f0a4', 'aarav@meridian.demo',
   crypt('password', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', 'authenticated'),
  ('55cf249a-4a7e-4338-b66e-a749a252fc62', 'priya@meridian.demo',
   crypt('password', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', 'authenticated'),
  ('d1edbb58-7393-47c7-b839-4da09c1e24e7', 'rohan@meridian.demo',
   crypt('password', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', 'authenticated'),
  ('20abb487-cac6-40ab-a85e-b1f1f9f85d1e', 'elena@meridian.demo',
   crypt('password', gen_salt('bf')), now(), now(), now(),
   '{"provider":"email","providers":["email"]}', '{}', 'authenticated')
on conflict (id) do nothing;

-- Demo team
insert into teams (id, name, slug, created_by)
values (
  'c4d5d736-0d31-4830-8ba4-84028ee8de45',
  'Meridian Labs',
  'meridian',
  '3e55396a-d826-4d66-a3b5-f005a708f0a4'
) on conflict (id) do nothing;

insert into team_members (team_id, user_id, role, joined_at)
values
  ('c4d5d736-0d31-4830-8ba4-84028ee8de45', '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'owner', now()),
  ('c4d5d736-0d31-4830-8ba4-84028ee8de45', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'admin', now()),
  ('c4d5d736-0d31-4830-8ba4-84028ee8de45', 'd1edbb58-7393-47c7-b839-4da09c1e24e7', 'member', now()),
  ('c4d5d736-0d31-4830-8ba4-84028ee8de45', '20abb487-cac6-40ab-a85e-b1f1f9f85d1e', 'viewer', now())
on conflict (team_id, user_id) do nothing;

-- Profiles (reference auth.users; created by Supabase Auth on sign-up)
insert into profiles (id, display_name, timezone)
values
  ('3e55396a-d826-4d66-a3b5-f005a708f0a4', 'Aarav Mehta', 'Asia/Kolkata'),
  ('55cf249a-4a7e-4338-b66e-a749a252fc62', 'Priya Nair', 'Asia/Kolkata'),
  ('d1edbb58-7393-47c7-b839-4da09c1e24e7', 'Rohan Kapoor', 'Asia/Kolkata'),
  ('20abb487-cac6-40ab-a85e-b1f1f9f85d1e', 'Elena Vance', 'UTC')
on conflict (id) do update set
  display_name = excluded.display_name,
  timezone = excluded.timezone;

-- Demo hackathons
insert into hackathons (id, team_id, created_by, name, organizer, description,
  website_url, submission_url, format, location, timezone, starts_at, ends_at,
  participation_status, created_at)
values
  ('3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'c4d5d736-0d31-4830-8ba4-84028ee8de45', '3e55396a-d826-4d66-a3b5-f005a708f0a4',
   'Meridian AI Hackathon', 'Meridian Labs',
   'Build developer-grade workflow tools with verifiable human checkpoints and clean audit trails.',
   'https://meridian.example.org', 'https://portal.meridian.example.org/submit',
   'online', null, 'Asia/Kolkata',
   (now() - interval '2 days'), (now() + interval '12 days'),
   'active', now() - interval '10 days'),
  ('484a339a-80b2-42e9-9023-adfdeebfe642', 'c4d5d736-0d31-4830-8ba4-84028ee8de45', '3e55396a-d826-4d66-a3b5-f005a708f0a4',
   'FinTech Sprint 2026', 'OpenLedger Collective',
   '48-hour hybrid sprint focused on compliant payment orchestration and real-time ledger reconciliation.',
   'https://fintechsprint.example.org', 'https://fintechsprint.example.org/portal',
   'hybrid', 'Bengaluru, India', 'Asia/Kolkata',
   (now() + interval '18 days'), (now() + interval '20 days'),
   'registered', now() - interval '4 days')
on conflict (id) do nothing;

insert into hackathon_members (hackathon_id, user_id, role, joined_at)
values
  ('3682c9ef-5681-4d93-88bd-7f0ec73132d8', '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'owner', now()),
  ('3682c9ef-5681-4d93-88bd-7f0ec73132d8', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'admin', now()),
  ('3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'd1edbb58-7393-47c7-b839-4da09c1e24e7', 'member', now()),
  ('3682c9ef-5681-4d93-88bd-7f0ec73132d8', '20abb487-cac6-40ab-a85e-b1f1f9f85d1e', 'viewer', now()),
  ('484a339a-80b2-42e9-9023-adfdeebfe642', '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'owner', now()),
  ('484a339a-80b2-42e9-9023-adfdeebfe642', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'admin', now()),
  ('484a339a-80b2-42e9-9023-adfdeebfe642', 'd1edbb58-7393-47c7-b839-4da09c1e24e7', 'member', now())
on conflict (hackathon_id, user_id) do nothing;

-- Demo milestones (prepared / submitted / confirmed distinct)
insert into milestones (id, hackathon_id, title, category, description, due_at,
  timezone, source_url, source_note, required_format, submission_portal_url,
  owner_user_id, status, submitted_at, evidence_url, confirmation_reference,
  created_at)
values
  ('e03cdcf4-df3b-4836-b550-4652bf50df8d', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'Idea Abstract & Problem Statement',
   'idea_abstract', 'Submit 500-word problem statement and architecture note.',
   now() - interval '1 day', 'Asia/Kolkata',
   'https://meridian.example.org/rules#abstract', 'Official Rulebook Section 2.1',
   'PDF (max 2 MB)', 'https://portal.meridian.example.org/abstract',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'confirmed',
   now() - interval '1 day 4 hours',
   'https://portal.meridian.example.org/receipt/abs-8841', 'MRD-ABS-8841',
   now() - interval '10 days'),
  ('a316da5e-0caa-4990-970c-0d30925baf6e', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'Architecture & PPT Deck Submission',
   'ppt_submission', 'Upload 8-slide deck covering workflow DAG and security.',
   now() + interval '18 hours', 'Asia/Kolkata',
   'https://meridian.example.org/rules#ppt', 'Discord #announcements pinned message',
   'PDF or PPTX', 'https://portal.meridian.example.org/ppt',
   '55cf249a-4a7e-4338-b66e-a749a252fc62', 'submitted',
   now() - interval '2 hours',
   'https://drive.example.org/meridian-deck-v3.pdf', null,
   now() - interval '10 days'),
  ('2a833304-b644-4f40-abe5-4007155ce163', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'Prototype Checkpoint',
   'prototype_checkpoint',
   'Demonstrate working task board, dependency lock, and review flow.',
   now() + interval '3 days', 'Asia/Kolkata',
   'https://meridian.example.org/rules#prototype', null,
   'Live URL + GitHub tag', 'https://portal.meridian.example.org/checkpoint',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'ready_to_submit', null, null, null,
   now() - interval '10 days'),
  ('6a61abdb-ba81-4d58-a5db-03ff614d3c78', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'Source Code & Demo Video',
   'demo_video', 'Final repo tag and 3-minute walkthrough video.',
   now() + interval '10 days', 'Asia/Kolkata',
   null, null, 'MP4 link + GitHub Release',
   'https://portal.meridian.example.org/final', 'd1edbb58-7393-47c7-b839-4da09c1e24e7',
   'in_progress', null, null, null,
   now() - interval '10 days'),
  ('4fbe7173-187c-47fb-bd1c-e3acfb822c4d', '484a339a-80b2-42e9-9023-adfdeebfe642', 'Team Registration & Verification',
   'registration', 'Confirm all 4 team members on the sprint portal.',
   now() + interval '14 days', 'Asia/Kolkata',
   null, null, 'Portal confirmation',
   'https://fintechsprint.example.org/team', '3e55396a-d826-4d66-a3b5-f005a708f0a4',
   'not_started', null, null, null,
   now() - interval '4 days')
on conflict (id) do nothing;

-- Demo tasks
insert into tasks (id, hackathon_id, milestone_id, title, description,
  created_by, reviewer_id, status, priority, due_at, timezone, handoff_notes,
  created_at, updated_at)
values
  ('c8933f9f-c70c-4fd9-8222-e5f482543b2c', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', 'e03cdcf4-df3b-4836-b550-4652bf50df8d',
   'Design auth & team membership schema',
   'Define team roles, RLS policies, and audit log tables for reviews.',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'approved', 'high',
   now() - interval '1 day', 'Asia/Kolkata',
   'Schema migration 001 is merged; RLS tests pass for cross-team denial.',
   now() - interval '3 days', now() - interval '19 hours'),
  ('06ea2b19-0850-4008-aceb-1b1414b504c4', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', '2a833304-b644-4f40-abe5-4007155ce163',
   'Implement review & dependency unlock RPC',
   'Server-side RPC that enforces non-self-approval and recalculates downstream task eligibility.',
   '55cf249a-4a7e-4338-b66e-a749a252fc62', '3e55396a-d826-4d66-a3b5-f005a708f0a4', 'ready_for_review', 'urgent',
   now() + interval '12 hours', 'Asia/Kolkata',
   'RPC validates reviewer role and prevents self-approval. Ready for review.',
   now() - interval '2 days', now() - interval '2 hours'),
  ('7a870de2-c70b-497f-a616-b1b2db2efde9', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', '2a833304-b644-4f40-abe5-4007155ce163',
   'Build milestone deadline timeline',
   'Display prepared, submitted, and confirmed states distinctly with timezone labels.',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'in_progress', 'high',
   now() + interval '1 day', 'Asia/Kolkata', null,
   now() - interval '1 day', now() - interval '3 hours'),
  ('bcf12574-8c0f-4d9a-80d1-358505af25f3', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', '2a833304-b644-4f40-abe5-4007155ce163',
   'Wire client review & handoff sheet',
   'Connect task detail drawer to review decision and handoff acknowledgement actions.',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'blocked', 'high',
   now() + interval '2 days', 'Asia/Kolkata', null,
   now() - interval '1 day', now() - interval '5 hours'),
  ('07cb11b6-3945-48e7-8966-67ef76db15cf', '3682c9ef-5681-4d93-88bd-7f0ec73132d8', '6a61abdb-ba81-4d58-a5db-03ff614d3c78',
   'Record 3-minute product demo video',
   'Walk through hackathon creation, DAG dependency unlock, and Git evidence view.',
   '3e55396a-d826-4d66-a3b5-f005a708f0a4', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'backlog', 'normal',
   now() + interval '8 days', 'Asia/Kolkata', null,
   now() - interval '18 hours', now() - interval '18 hours')
on conflict (id) do nothing;

-- Task assignees
insert into task_assignees (task_id, user_id, assigned_by, assigned_at)
values
  ('c8933f9f-c70c-4fd9-8222-e5f482543b2c', '3e55396a-d826-4d66-a3b5-f005a708f0a4', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('06ea2b19-0850-4008-aceb-1b1414b504c4', '55cf249a-4a7e-4338-b66e-a749a252fc62', '55cf249a-4a7e-4338-b66e-a749a252fc62', now()),
  ('7a870de2-c70b-497f-a616-b1b2db2efde9', '3e55396a-d826-4d66-a3b5-f005a708f0a4', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('bcf12574-8c0f-4d9a-80d1-358505af25f3', 'd1edbb58-7393-47c7-b839-4da09c1e24e7', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('07cb11b6-3945-48e7-8966-67ef76db15cf', '3e55396a-d826-4d66-a3b5-f005a708f0a4', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('07cb11b6-3945-48e7-8966-67ef76db15cf', 'd1edbb58-7393-47c7-b839-4da09c1e24e7', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now())
on conflict (task_id, user_id) do nothing;

-- Task checklist items
insert into task_checklist_items (id, task_id, title, is_completed, completed_by, completed_at, sort_order)
values
  ('ff1faf63-b08f-4229-b1ca-c663af65f2f8', 'c8933f9f-c70c-4fd9-8222-e5f482543b2c', 'Add team_members role constraints', true, '3e55396a-d826-4d66-a3b5-f005a708f0a4', now() - interval '19 hours', 0),
  ('a06e29f1-1d62-492e-8be7-268a309030d0', 'c8933f9f-c70c-4fd9-8222-e5f482543b2c', 'Verify cross-team RLS denial tests', true, '3e55396a-d826-4d66-a3b5-f005a708f0a4', now() - interval '19 hours', 1),
  ('210379a1-c42f-480f-84ad-5dc57d248a2f', '06ea2b19-0850-4008-aceb-1b1414b504c4', 'Enforce non-self-approval check', true, '55cf249a-4a7e-4338-b66e-a749a252fc62', now() - interval '2 hours', 0),
  ('81b227e4-7d7c-420c-b8ef-6764dec4c5cf', '06ea2b19-0850-4008-aceb-1b1414b504c4', 'Unlock downstream blocked tasks on approval', true, '55cf249a-4a7e-4338-b66e-a749a252fc62', now() - interval '2 hours', 1),
  ('b4e82571-6c14-4eb8-b676-ea759164f1b0', '7a870de2-c70b-497f-a616-b1b2db2efde9', 'Render distinct prepared/submitted/confirmed badges', true, '3e55396a-d826-4d66-a3b5-f005a708f0a4', now() - interval '3 hours', 0),
  ('209bf5ec-08ae-453b-b417-e02504969636', '7a870de2-c70b-497f-a616-b1b2db2efde9', 'Show IANA timezone and overdue indicator', false, null, null, 1),
  ('8d2a4fa7-ef86-4b5a-b544-372a103b3adf', 'bcf12574-8c0f-4d9a-80d1-358505af25f3', 'Show blocking prerequisites clearly', false, null, null, 0),
  ('9dc4af84-77ac-4858-9faf-a13c9f249c2d', 'bcf12574-8c0f-4d9a-80d1-358505af25f3', 'Add handoff acknowledgement confirmation', false, null, null, 1),
  ('065eb478-7f14-4eb7-8317-a7d9ee77b132', '07cb11b6-3945-48e7-8966-67ef76db15cf', 'Verify audio clarity and 1080p capture', false, null, null, 0)
on conflict (id) do nothing;

-- Task dependencies (DAG, cycle-free)
insert into task_dependencies (id, task_id, depends_on_task_id, required_state, created_by, created_at)
values
  ('d4975b7f-89c8-448b-95dc-3073259d2aad', '06ea2b19-0850-4008-aceb-1b1414b504c4', 'c8933f9f-c70c-4fd9-8222-e5f482543b2c', 'approved', '55cf249a-4a7e-4338-b66e-a749a252fc62', now()),
  ('be1d1c8c-0393-4041-a995-5b61a07e7496', 'bcf12574-8c0f-4d9a-80d1-358505af25f3', '06ea2b19-0850-4008-aceb-1b1414b504c4', 'approved', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('f92514fd-7a7d-425b-8967-3218373a6ee6', '07cb11b6-3945-48e7-8966-67ef76db15cf', '7a870de2-c70b-497f-a616-b1b2db2efde9', 'approved', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now()),
  ('3f999cc5-43e7-407a-bcca-be0128af139e', '07cb11b6-3945-48e7-8966-67ef76db15cf', 'bcf12574-8c0f-4d9a-80d1-358505af25f3', 'approved', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now())
on conflict (id) do nothing;

-- Task review (task-1 approved by user-2)
insert into task_reviews (id, task_id, reviewer_id, decision, comment, created_at)
values
  ('1c7a9f13-d82f-42b6-98e5-64389db266ca', 'c8933f9f-c70c-4fd9-8222-e5f482543b2c', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'approved',
   'RLS policies and audit triggers look solid.',
   now() - interval '20 hours')
on conflict (id) do nothing;

-- Handoff acknowledgement (task-1 -> user-2 acknowledged)
insert into handoff_acknowledgements (id, task_id, recipient_id, status, note, acknowledged_at)
values
  ('2c614c5c-8909-4524-b41d-a8ead738604b', 'c8933f9f-c70c-4fd9-8222-e5f482543b2c', '55cf249a-4a7e-4338-b66e-a749a252fc62', 'acknowledged',
   'Received schema; starting RPC implementation.',
   now() - interval '19 hours')
on conflict (id) do nothing;

-- GitHub installation + repository (demo)
insert into github_installations (id, team_id, installation_id, account_login, account_type, installed_by, created_at, updated_at)
values
  ('dcf2201c-c344-4ab2-a39c-2d01392f4cb0', 'c4d5d736-0d31-4830-8ba4-84028ee8de45', 12345678, 'meridian-ai', 'Organization', '3e55396a-d826-4d66-a3b5-f005a708f0a4', now(), now())
on conflict (id) do nothing;

insert into repositories (id, installation_id, provider, provider_repo_id, full_name, default_branch, html_url, is_selected, created_at, updated_at)
values
  ('86f5252e-3866-47da-a3e3-f2f31fe549f0', 'dcf2201c-c344-4ab2-a39c-2d01392f4cb0', 'github', 987654321, 'team/meridian-ai', 'main',
   'https://github.com/team/meridian-ai', true, now(), now())
on conflict (id) do nothing;

-- Notification preferences (demo)
insert into notification_preferences (user_id, push_enabled, quiet_hours_start, quiet_hours_end, timezone, git_notification_level, milestone_reminder_offsets, created_at, updated_at)
values
  ('3e55396a-d826-4d66-a3b5-f005a708f0a4', true, null, null, 'Asia/Kolkata', 'all',
   '[7,3,1]'::jsonb, now(), now()),
  ('55cf249a-4a7e-4338-b66e-a749a252fc62', true, null, null, 'Asia/Kolkata', 'all',
   '[7,3,1]'::jsonb, now(), now()),
  ('d1edbb58-7393-47c7-b839-4da09c1e24e7', true, null, null, 'Asia/Kolkata', 'all',
   '[7,3,1]'::jsonb, now(), now()),
  ('20abb487-cac6-40ab-a85e-b1f1f9f85d1e', false, null, null, 'UTC', 'none',
   '[]'::jsonb, now(), now())
on conflict (user_id) do nothing;
