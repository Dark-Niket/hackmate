-- ===========================================================================
-- HackMate RLS authorization tests
-- apps/backend/tests/rls/rls_test.sql
--
-- REQUIREMENTS (read before running):
--   * A live Supabase project (dev or staging). There is no local Postgres or
--     Supabase CLI in this environment, so these tests CANNOT run locally.
--   * Apply migrations 001-004 in order, then load seed data (003), before
--     running this script.
--   * Run as postgres (or a role that bypasses RLS) so fixture setup inserts
--     are not filtered by RLS. Each test block simulates a logged-in user.
--   * These are CI-gated; they are not executed in this dev environment.
-- ===========================================================================

-- How auth.uid() is simulated:
--   Supabase implements auth.uid() as:
--     current_setting('request.jwt.claims', true)::jsonb ->> 'sub'  -- uuid
--   So a test "logs in" as a user by setting that GUC, LOCAL to the transaction:
--
--     select set_config('request.jwt.claims',
--                       jsonb_build_object('sub', 'user-1'::text)::text, true);
--
--   Against a real Supabase project the JWT (with a `sub` claim) is supplied
--   by the API gateway; set_config() is the local-PG equivalent used here to
--   drive RLS and the SECURITY DEFINER RPC auth checks.
-- ===========================================================================

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

-- Set the simulated auth.uid() for the current transaction (LOCAL = this DO block).
create or replace function set_auth_user(p_user_id uuid)
returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims',
    jsonb_build_object('sub', p_user_id::text)::text, true);
end;
$$;

-- Fail the test when actual <> expected; notice on pass.
create or replace function assert_eq(actual text, expected text, label text)
returns void language plpgsql as $$
begin
  if actual is distinct from expected then
    raise exception 'FAIL [%] expected [%], got [%]', label, expected, actual;
  end if;
  raise notice 'PASS [%]', label;
end;
$$;

-- ---------------------------------------------------------------------------
-- Fixtures: Team B (cross-team). Seed data has Team A (team-meridian):
--   user-1 owner, user-2 admin, user-3 member, user-4 viewer.
-- We add a second team owned by user-2 so user-3 (Team A) is a non-member of it.
-- ---------------------------------------------------------------------------

do $$
begin
  insert into teams (id, name, slug, created_by)
  values ('team-other'::uuid, 'Other Team', 'other', 'user-2'::uuid)
  on conflict (id) do nothing;

  insert into team_members (team_id, user_id, role)
  values ('team-other'::uuid, 'user-2'::uuid, 'owner')
  on conflict (team_id, user_id) do nothing;

  insert into github_installations (id, team_id, installation_id, account_login, account_type, installed_by)
  values ('gi-other'::uuid, 'team-other'::uuid, 99999999, 'other-ai', 'Organization', 'user-2'::uuid)
  on conflict (id) do nothing;

  insert into repositories (id, installation_id, provider, provider_repo_id, full_name, is_selected)
  values ('repo-other'::uuid, 'gi-other'::uuid, 'github', 111222333, 'team/other-repo', true)
  on conflict (id) do nothing;

  insert into hackathons (id, team_id, created_by, name, format, timezone, participation_status)
  values ('hack-other'::uuid, 'team-other'::uuid, 'user-2'::uuid, 'Other Hackathon', 'online', 'UTC', 'active')
  on conflict (id) do nothing;

  insert into tasks (id, hackathon_id, created_by, title, status, priority)
  values ('task-other'::uuid, 'hack-other'::uuid, 'user-2'::uuid, 'Team B task', 'backlog', 'normal')
  on conflict (id) do nothing;
end $$;

-- ---------------------------------------------------------------------------
-- T1: Cross-team denial — a Team A member cannot read Team B tasks or repos.
-- ---------------------------------------------------------------------------

do $$
declare v_cnt int;
begin
  perform set_auth_user('user-3'::uuid);  -- Team A member, not in Team B

  select count(*) into v_cnt from tasks where hackathon_id = 'hack-other'::uuid;
  perform assert_eq(v_cnt::text, '0', 'T1 cross-team: member cannot read Team B tasks');

  select count(*) into v_cnt from repositories where id = 'repo-other'::uuid;
  perform assert_eq(v_cnt::text, '0', 'T1 cross-team: member cannot read Team B repository metadata');
end $$;

-- ---------------------------------------------------------------------------
-- T2: Viewer cannot modify tasks.
-- user-4 is a viewer of Team A / hack-1. task-1 is created_by user-1,
-- reviewer user-2, assignee user-1 — viewer is none of those.
-- ---------------------------------------------------------------------------

do $$
declare v_rowcount int;
begin
  perform set_auth_user('user-4'::uuid);  -- viewer

  update tasks set status = 'approved' where id = 'task-1'::uuid;
  get diagnostics v_rowcount = row_count;
  perform assert_eq(v_rowcount::text, '0', 'T2 viewer cannot update task-1');
end $$;

-- ---------------------------------------------------------------------------
-- T3: Member cannot promote self to admin.
-- user-3 is a member (not admin) of team-meridian.
-- ---------------------------------------------------------------------------

do $$
declare v_rowcount int;
begin
  perform set_auth_user('user-3'::uuid);  -- member

  update team_members
  set role = 'admin'
  where team_id = 'team-meridian'::uuid and user_id = 'user-3'::uuid;
  get diagnostics v_rowcount = row_count;
  perform assert_eq(v_rowcount::text, '0', 'T3 member cannot self-promote to admin');
end $$;

-- ---------------------------------------------------------------------------
-- T4: Non-member of a team cannot read that team's private repository metadata.
-- user-4 is a member of Team A but not of Team B (team-other).
-- ---------------------------------------------------------------------------

do $$
declare v_cnt int;
begin
  perform set_auth_user('user-4'::uuid);  -- member of Team A only

  select count(*) into v_cnt from repositories where id = 'repo-other'::uuid;
  perform assert_eq(v_cnt::text, '0', 'T4 non-member of team-other cannot read repo-other');
end $$;

-- ---------------------------------------------------------------------------
-- T5: Only the assigned reviewer or a hackathon admin can insert task_reviews.
-- task-2 reviewer is user-1; user-3 is a member but neither reviewer nor admin.
-- This also covers reviewer_id forgery (auth.uid() enforced).
-- ---------------------------------------------------------------------------

do $$
declare v_id uuid;
begin
  -- Denied: member forging reviewer_id = user-1 while auth.uid() = user-3
  perform set_auth_user('user-3'::uuid);
  insert into task_reviews (task_id, reviewer_id, decision, comment)
  values ('task-2'::uuid, 'user-1'::uuid, 'approved', 'forged')
  returning id into v_id;
  if v_id is not null then
    raise exception 'FAIL [T5] member should not be able to forge reviewer_id';
  end if;
  raise notice 'PASS [T5] member cannot forge reviewer_id';

  -- Allowed: genuine reviewer (user-1)
  perform set_auth_user('user-1'::uuid);
  insert into task_reviews (task_id, reviewer_id, decision, comment)
  values ('task-2'::uuid, 'user-1'::uuid, 'approved', 'legit')
  returning id into v_id;
  if v_id is null then
    raise exception 'FAIL [T5] genuine reviewer insert denied';
  end if;
  delete from task_reviews where id = v_id;
  raise notice 'PASS [T5] assigned reviewer can insert task_reviews';

  -- Allowed: hackathon admin (user-2 is admin of hack-1)
  perform set_auth_user('user-2'::uuid);
  insert into task_reviews (task_id, reviewer_id, decision, comment)
  values ('task-2'::uuid, 'user-1'::uuid, 'changes_requested', 'admin oversight')
  returning id into v_id;
  if v_id is null then
    raise exception 'FAIL [T5] admin insert denied';
  end if;
  delete from task_reviews where id = v_id;
  raise notice 'PASS [T5] hackathon admin can insert task_reviews';
end $$;

-- ---------------------------------------------------------------------------
-- T6: A user cannot forge actor_id/reviewer_id — auth.uid() is the source of truth.
-- actor_id is bound to auth.uid() inside the SECURITY DEFINER RPCs (not client
-- supplied); reviewer_id forgery is exercised in T5. Here a member tries to
-- record a review as a different reviewer.
-- ---------------------------------------------------------------------------

do $$
declare v_id uuid;
begin
  perform set_auth_user('user-3'::uuid);
  insert into task_reviews (task_id, reviewer_id, decision, comment)
  values ('task-2'::uuid, 'user-2'::uuid, 'blocked', 'forged actor')
  returning id into v_id;
  if v_id is not null then
    raise exception 'FAIL [T6] user cannot forge reviewer_id as user-2';
  end if;
  raise notice 'PASS [T6] reviewer_id forgery rejected (auth.uid() enforced)';
end $$;

-- ===========================================================================
-- End of rls_test.sql. Run against a live Supabase project via psql.
-- See apps/backend/tests/README.md for exact commands.
-- ===========================================================================
