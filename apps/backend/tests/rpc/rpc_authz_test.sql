-- ===========================================================================
-- HackMate workflow RPC authorization tests
-- apps/backend/tests/rpc/rpc_authz_test.sql
--
-- REQUIREMENTS (read before running):
--   * A live Supabase project (dev or staging). There is no local Postgres or
--     Supabase CLI in this environment, so these tests CANNOT run locally.
--   * Apply migrations 001-004 in order, then load seed data (003), before
--     running this script.
--   * Run as postgres (or a role that bypasses RLS) so fixture setup inserts
--     are not filtered by RLS. Each test block simulates a logged-in user.
--   * The RPCs are SECURITY DEFINER but bind actor/reviewer/recipient to
--     auth.uid(); these tests assert the returned error codes/status.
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
--   by the API gateway; set_config() is the local-PG equivalent used here.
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

-- ---------------------------------------------------------------------------
-- Fixtures for RPC tests (seeded users already exist: user-1..user-4).
-- ---------------------------------------------------------------------------

do $$
begin
  insert into tasks (id, hackathon_id, created_by, title, status, priority, reviewer_id)
  values
    ('task-valid'::uuid, 'hack-1'::uuid, 'user-3'::uuid,
     'Valid review task', 'backlog', 'normal', null),
    ('task-review-ok'::uuid, 'hack-1'::uuid, 'user-3'::uuid,
     'Reviewable task', 'ready_for_review', 'normal', 'user-1'::uuid),
    ('task-self'::uuid, 'hack-1'::uuid, 'user-1'::uuid,
     'Self-review task', 'ready_for_review', 'normal', 'user-1'::uuid),
    ('task-ack'::uuid, 'hack-1'::uuid, 'user-1'::uuid,
     'Handoff task', 'backlog', 'normal', null),
    ('task-downstream'::uuid, 'hack-1'::uuid, 'user-3'::uuid,
     'Downstream blocked task', 'blocked', 'normal', null)
  on conflict (id) do nothing;

  -- task-valid: assignee user-3, complete checklist -> submit succeeds
  insert into task_assignees (task_id, user_id, assigned_by)
  values ('task-valid'::uuid, 'user-3'::uuid, 'user-1'::uuid)
  on conflict (task_id, user_id) do nothing;
  insert into task_checklist_items (id, task_id, title, is_completed, sort_order)
  values ('chk-valid'::uuid, 'task-valid'::uuid, 'Acceptance criteria', true, 0)
  on conflict (id) do nothing;

  -- task-downstream is blocked and depends on task-review-ok (required_state approved)
  insert into task_dependencies (id, task_id, depends_on_task_id, required_state, created_by)
  values ('dep-downstream'::uuid, 'task-downstream'::uuid, 'task-review-ok'::uuid, 'approved', 'user-3'::uuid)
  on conflict (id) do nothing;

  -- task-ack downstream recipient is user-2
  update tasks set downstream_recipient_id = 'user-2'::uuid where id = 'task-ack'::uuid;
end $$;

-- ---------------------------------------------------------------------------
-- submit_task_for_review
--   - non-assignee non-admin -> 'forbidden'
--   - blocked/approved/done task -> 'invalid_transition'
--   - incomplete checklist -> 'validation_error'
--   - valid assignee -> status ready_for_review + activity_event created
-- ---------------------------------------------------------------------------

do $$
declare v_res jsonb; v_cnt int;
begin
  -- Forbidden: non-assignee non-admin (user-4 viewer) on task-5
  perform set_auth_user('user-4'::uuid);
  select submit_task_for_review('task-5'::uuid, null, null, null) into v_res;
  if (v_res->>'error') is distinct from 'forbidden' then
    raise exception 'FAIL [submit] non-assignee expected forbidden, got %', v_res;
  end if;
  raise notice 'PASS [submit] non-assignee viewer -> forbidden';

  -- Invalid transition: approved task-1, assignee user-1
  perform set_auth_user('user-1'::uuid);
  select submit_task_for_review('task-1'::uuid, null, null, null) into v_res;
  if (v_res->>'error') is distinct from 'invalid_transition' then
    raise exception 'FAIL [submit] approved task expected invalid_transition, got %', v_res;
  end if;
  raise notice 'PASS [submit] approved task -> invalid_transition';

  -- Invalid transition: blocked task-4, assignee user-3
  perform set_auth_user('user-3'::uuid);
  select submit_task_for_review('task-4'::uuid, null, null, null) into v_res;
  if (v_res->>'error') is distinct from 'invalid_transition' then
    raise exception 'FAIL [submit] blocked task expected invalid_transition, got %', v_res;
  end if;
  raise notice 'PASS [submit] blocked task -> invalid_transition';

  -- Validation error: incomplete checklist task-3, assignee user-1
  perform set_auth_user('user-1'::uuid);
  select submit_task_for_review('task-3'::uuid, null, null, null) into v_res;
  if (v_res->>'error') is distinct from 'validation_error' then
    raise exception 'FAIL [submit] incomplete checklist expected validation_error, got %', v_res;
  end if;
  raise notice 'PASS [submit] incomplete checklist -> validation_error';

  -- Success: valid assignee user-3 on task-valid -> ready_for_review
  perform set_auth_user('user-3'::uuid);
  select submit_task_for_review('task-valid'::uuid, 'notes', 'branch', 'https://pr.example/1') into v_res;
  if (v_res->>'status') is distinct from 'ready_for_review' then
    raise exception 'FAIL [submit] valid assignee expected ready_for_review, got %', v_res;
  end if;
  raise notice 'PASS [submit] valid assignee -> ready_for_review';

  -- Activity event created for the submission
  select count(*) into v_cnt from activity_events
  where entity_id = 'task-valid'::uuid and event_type = 'task_submitted_for_review';
  if v_cnt <> 1 then
    raise exception 'FAIL [submit] expected 1 activity event, got %', v_cnt;
  end if;
  raise notice 'PASS [submit] activity event created';
end $$;

-- ---------------------------------------------------------------------------
-- review_task
--   - non-reviewer -> 'forbidden'
--   - self-approval (caller = creator) -> 'self_approval_not_allowed'
--   - approved unlocks downstream blocked tasks whose prereqs all satisfied
-- ---------------------------------------------------------------------------

do $$
declare v_res jsonb; v_st text;
begin
  -- Forbidden: non-reviewer user-3 on task-review-ok (reviewer is user-1)
  perform set_auth_user('user-3'::uuid);
  select review_task('task-review-ok'::uuid, 'approved', null) into v_res;
  if (v_res->>'error') is distinct from 'forbidden' then
    raise exception 'FAIL [review] non-reviewer expected forbidden, got %', v_res;
  end if;
  raise notice 'PASS [review] non-reviewer -> forbidden';

  -- Self-approval not allowed: user-1 is both creator and reviewer of task-self
  perform set_auth_user('user-1'::uuid);
  select review_task('task-self'::uuid, 'approved', null) into v_res;
  if (v_res->>'error') is distinct from 'self_approval_not_allowed' then
    raise exception 'FAIL [review] self-approval expected self_approval_not_allowed, got %', v_res;
  end if;
  raise notice 'PASS [review] self-approval -> self_approval_not_allowed';

  -- Approved unlocks downstream: user-1 reviews task-review-ok approved;
  -- task-downstream is blocked and its only prereq (task-review-ok) satisfied
  select review_task('task-review-ok'::uuid, 'approved', null) into v_res;
  if (v_res->>'status') is distinct from 'approved' then
    raise exception 'FAIL [review] approve expected status approved, got %', v_res;
  end if;
  raise notice 'PASS [review] review recorded as approved';

  select status into v_st from tasks where id = 'task-downstream'::uuid;
  if v_st is distinct from 'ready' then
    raise exception 'FAIL [review] downstream expected ready, got %', v_st;
  end if;
  raise notice 'PASS [review] approval unlocks downstream blocked task -> ready';
end $$;

-- ---------------------------------------------------------------------------
-- acknowledge_handoff
--   - non-recipient -> 'forbidden'
--   - recipient succeeds
-- ---------------------------------------------------------------------------

do $$
declare v_res jsonb; v_cnt int;
begin
  -- Forbidden: non-recipient user-3 (recipient is user-2)
  perform set_auth_user('user-3'::uuid);
  select acknowledge_handoff('task-ack'::uuid, 'acknowledged', null) into v_res;
  if (v_res->>'error') is distinct from 'forbidden' then
    raise exception 'FAIL [ack] non-recipient expected forbidden, got %', v_res;
  end if;
  raise notice 'PASS [ack] non-recipient -> forbidden';

  -- Recipient succeeds
  perform set_auth_user('user-2'::uuid);
  select acknowledge_handoff('task-ack'::uuid, 'acknowledged', 'received') into v_res;
  if (v_res->>'status') is distinct from 'acknowledged' then
    raise exception 'FAIL [ack] recipient expected acknowledged, got %', v_res;
  end if;
  raise notice 'PASS [ack] recipient -> acknowledged';

  -- Acknowledgement row recorded
  select count(*) into v_cnt from handoff_acknowledgements
  where task_id = 'task-ack'::uuid and recipient_id = 'user-2'::uuid and status = 'acknowledged';
  if v_cnt <> 1 then
    raise exception 'FAIL [ack] expected 1 acknowledgement row, got %', v_cnt;
  end if;
  raise notice 'PASS [ack] handoff acknowledgement recorded';
end $$;

-- ---------------------------------------------------------------------------
-- record_milestone_submission
--   - non-owner non-admin -> 'forbidden'
--   - ready_to_submit -> submitted ok
--   - submitted -> confirmed ok
--   - invalid transitions rejected
-- ---------------------------------------------------------------------------

do $$
declare v_res jsonb;
begin
  -- Forbidden: non-owner non-admin user-3 on ms-3 (owner is user-1)
  perform set_auth_user('user-3'::uuid);
  select record_milestone_submission('ms-3'::uuid, 'submitted', null, null) into v_res;
  if (v_res->>'error') is distinct from 'forbidden' then
    raise exception 'FAIL [milestone] non-owner expected forbidden, got %', v_res;
  end if;
  raise notice 'PASS [milestone] non-owner non-admin -> forbidden';

  -- ready_to_submit -> submitted (owner user-1)
  perform set_auth_user('user-1'::uuid);
  select record_milestone_submission('ms-3'::uuid, 'submitted', 'https://evidence.example/3', null) into v_res;
  if (v_res->>'status') is distinct from 'submitted' then
    raise exception 'FAIL [milestone] ready_to_submit->submitted expected submitted, got %', v_res;
  end if;
  raise notice 'PASS [milestone] ready_to_submit -> submitted';

  -- submitted -> confirmed (owner user-1)
  select record_milestone_submission('ms-3'::uuid, 'confirmed', null, 'CONF-3') into v_res;
  if (v_res->>'status') is distinct from 'confirmed' then
    raise exception 'FAIL [milestone] submitted->confirmed expected confirmed, got %', v_res;
  end if;
  raise notice 'PASS [milestone] submitted -> confirmed';

  -- Invalid transition: ms-1 is already confirmed -> submitted rejected
  select record_milestone_submission('ms-1'::uuid, 'submitted', null, null) into v_res;
  if (v_res->>'error') is distinct from 'invalid_transition' then
    raise exception 'FAIL [milestone] confirmed->submitted expected invalid_transition, got %', v_res;
  end if;
  raise notice 'PASS [milestone] confirmed->submitted -> invalid_transition';

  -- Invalid transition: ms-5 is not_started -> submitted rejected
  select record_milestone_submission('ms-5'::uuid, 'submitted', null, null) into v_res;
  if (v_res->>'error') is distinct from 'invalid_transition' then
    raise exception 'FAIL [milestone] not_started->submitted expected invalid_transition, got %', v_res;
  end if;
  raise notice 'PASS [milestone] not_started->submitted -> invalid_transition';

  -- Invalid status value
  select record_milestone_submission('ms-3'::uuid, 'bogus', null, null) into v_res;
  if (v_res->>'error') is distinct from 'validation_error' then
    raise exception 'FAIL [milestone] bogus status expected validation_error, got %', v_res;
  end if;
  raise notice 'PASS [milestone] bogus status -> validation_error';
end $$;

-- ===========================================================================
-- End of rpc_authz_test.sql. Run against a live Supabase project via psql.
-- See apps/backend/tests/README.md for exact commands.
-- ===========================================================================
