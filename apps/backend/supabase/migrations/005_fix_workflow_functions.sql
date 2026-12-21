-- HackMate workflow RPC hardening & contract alignment (Dev 2 backend)
-- Fixes:
-- 1. Sets explicit `search_path = public, pg_temp` on all SECURITY DEFINER RPCs.
-- 2. Guards against unauthenticated callers (`auth.uid() is null`).
-- 3. Adds `dependency_not_satisfied` check to `submit_task_for_review` per API_CONTRACT.md.
-- 4. Validates `p_decision` and current `status` in `review_task` per API_CONTRACT.md.
-- 5. Aligns `record_milestone_submission` error codes (`milestone_not_ready` vs `invalid_transition`).

-- ---------------------------------------------------------------------------
-- submit_task_for_review
-- ---------------------------------------------------------------------------

create or replace function submit_task_for_review(
  p_task_id uuid,
  p_handoff_notes text default null,
  p_linked_branch text default null,
  p_pull_request_url text default null
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_caller uuid := auth.uid();
  v_status text;
  v_hackathon_id uuid;
  v_is_assignee boolean;
  v_is_admin boolean;
  v_incomplete int;
begin
  if v_caller is null then
    return jsonb_build_object(
      'error', 'unauthenticated',
      'message', 'Authentication required'
    );
  end if;

  select t.status, t.hackathon_id
    into v_status, v_hackathon_id
    from tasks t
   where t.id = p_task_id;

  if not found then
    return jsonb_build_object(
      'error', 'not_found',
      'message', 'Task not found',
      'task_id', p_task_id
    );
  end if;

  select exists (
    select 1 from task_assignees ta
    where ta.task_id = p_task_id and ta.user_id = v_caller
  ) into v_is_assignee;

  select is_hackathon_admin(v_hackathon_id) into v_is_admin;

  if not v_is_assignee and not v_is_admin then
    return jsonb_build_object(
      'error', 'forbidden',
      'message', 'Only assignees or authorized admins can submit for review'
    );
  end if;

  if v_status in ('blocked', 'approved', 'done') then
    return jsonb_build_object(
      'error', 'invalid_transition',
      'message', 'Task cannot be submitted for review in its current state',
      'current_status', v_status
    );
  end if;

  if exists (
    select 1
      from task_dependencies td
      join tasks tp on tp.id = td.depends_on_task_id
     where td.task_id = p_task_id
       and tp.status not in ('approved', 'done')
  ) then
    return jsonb_build_object(
      'error', 'dependency_not_satisfied',
      'message', 'All prerequisite tasks must be approved or done before submitting for review'
    );
  end if;

  select count(*)
    into v_incomplete
    from task_checklist_items tci
   where tci.task_id = p_task_id and not tci.is_completed;

  if v_incomplete > 0 then
    return jsonb_build_object(
      'error', 'validation_error',
      'message', 'Acceptance checklist must be fully completed before review'
    );
  end if;

  update tasks
     set status = 'ready_for_review',
         handoff_notes = coalesce(p_handoff_notes, handoff_notes),
         linked_branch = coalesce(p_linked_branch, linked_branch),
         pull_request_url = coalesce(p_pull_request_url, pull_request_url),
         updated_at = now()
   where id = p_task_id;

  insert into activity_events (actor_id, hackathon_id, event_type, entity_type, entity_id, safe_metadata)
  values (v_caller, v_hackathon_id, 'task_submitted_for_review', 'task', p_task_id,
          jsonb_build_object('task_id', p_task_id, 'status', 'ready_for_review'));

  return jsonb_build_object(
    'task_id', p_task_id,
    'status', 'ready_for_review',
    'message', 'Task submitted for review'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- review_task
-- ---------------------------------------------------------------------------

create or replace function review_task(
  p_task_id uuid,
  p_decision text,
  p_comment text default null
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_caller uuid := auth.uid();
  v_status text;
  v_hackathon_id uuid;
  v_reviewer_id uuid;
  v_creator_id uuid;
  v_is_assigned_reviewer boolean;
  v_is_admin boolean;
  v_new_status text;
begin
  if v_caller is null then
    return jsonb_build_object(
      'error', 'unauthenticated',
      'message', 'Authentication required'
    );
  end if;

  if p_decision is null or p_decision not in ('approved', 'changes_requested', 'blocked') then
    return jsonb_build_object(
      'error', 'validation_error',
      'message', 'Decision must be approved, changes_requested, or blocked'
    );
  end if;

  select t.status, t.hackathon_id, t.reviewer_id, t.created_by
    into v_status, v_hackathon_id, v_reviewer_id, v_creator_id
    from tasks t
   where t.id = p_task_id;

  if not found then
    return jsonb_build_object('error','not_found','message','Task not found','task_id',p_task_id);
  end if;

  select exists (
    select 1 from tasks t2
    where t2.id = p_task_id and t2.reviewer_id = v_caller
  ) into v_is_assigned_reviewer;

  select is_hackathon_admin(v_hackathon_id) into v_is_admin;

  if not v_is_assigned_reviewer and not v_is_admin then
    return jsonb_build_object(
      'error', 'forbidden',
      'message', 'Only the assigned reviewer or an authorized admin can review'
    );
  end if;

  if v_status in ('approved', 'done') then
    return jsonb_build_object(
      'error', 'invalid_transition',
      'message', 'Task is already approved or done',
      'current_status', v_status
    );
  end if;

  if p_decision = 'approved' and v_caller = v_creator_id then
    return jsonb_build_object(
      'error', 'self_approval_not_allowed',
      'message', 'Self-approval is not allowed by default'
    );
  end if;

  v_new_status := p_decision;

  insert into task_reviews (task_id, reviewer_id, decision, comment)
  values (p_task_id, v_caller, p_decision, p_comment);

  update tasks
     set status = v_new_status,
         updated_at = now()
   where id = p_task_id;

  -- Re-evaluate downstream blocked tasks when approved.
  if p_decision = 'approved' then
    update tasks t2
       set status = 'ready', updated_at = now()
     from task_dependencies td
    where td.task_id = t2.id
      and td.depends_on_task_id = p_task_id
      and t2.status = 'blocked'
      and not exists (
        select 1 from task_dependencies td2
        join tasks tp on tp.id = td2.depends_on_task_id
       where td2.task_id = t2.id
         and tp.status not in ('approved','done')
      );
  end if;

  insert into activity_events (actor_id, hackathon_id, event_type, entity_type, entity_id, safe_metadata)
  values (v_caller, v_hackathon_id, 'task_reviewed', 'task', p_task_id,
          jsonb_build_object('task_id', p_task_id, 'decision', p_decision, 'new_status', v_new_status));

  return jsonb_build_object(
    'task_id', p_task_id,
    'status', v_new_status,
    'decision', p_decision,
    'message', 'Review recorded'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- acknowledge_handoff
-- ---------------------------------------------------------------------------

create or replace function acknowledge_handoff(
  p_task_id uuid,
  p_status text default 'acknowledged',
  p_note text default null
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_caller uuid := auth.uid();
  v_hackathon_id uuid;
  v_recipient_id uuid;
begin
  if v_caller is null then
    return jsonb_build_object(
      'error', 'unauthenticated',
      'message', 'Authentication required'
    );
  end if;

  select t.hackathon_id, t.downstream_recipient_id
    into v_hackathon_id, v_recipient_id
    from tasks t
   where t.id = p_task_id;

  if not found then
    return jsonb_build_object('error','not_found','message','Task not found','task_id',p_task_id);
  end if;

  if v_recipient_id is null then
    return jsonb_build_object(
      'error', 'validation_error',
      'message', 'No downstream recipient is set for this task'
    );
  end if;

  if v_caller <> v_recipient_id then
    return jsonb_build_object(
      'error', 'forbidden',
      'message', 'Only the downstream recipient can acknowledge this handoff'
    );
  end if;

  if p_status not in ('acknowledged','declined') then
    return jsonb_build_object(
      'error', 'validation_error',
      'message', 'Status must be acknowledged or declined'
    );
  end if;

  insert into handoff_acknowledgements (task_id, recipient_id, status, note)
  values (p_task_id, v_caller, p_status, p_note);

  update tasks
     set updated_at = now()
   where id = p_task_id;

  insert into activity_events (actor_id, hackathon_id, event_type, entity_type, entity_id, safe_metadata)
  values (v_caller, v_hackathon_id, 'handoff_acknowledged', 'task', p_task_id,
          jsonb_build_object('task_id', p_task_id, 'recipient_id', v_caller, 'status', p_status));

  return jsonb_build_object(
    'task_id', p_task_id,
    'recipient_id', v_caller,
    'status', p_status,
    'message', 'Handoff acknowledgement recorded'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- record_milestone_submission
-- ---------------------------------------------------------------------------

create or replace function record_milestone_submission(
  p_milestone_id uuid,
  p_status text,
  p_evidence_url text default null,
  p_confirmation_reference text default null
) returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_caller uuid := auth.uid();
  v_status text;
  v_hackathon_id uuid;
  v_owner_user_id uuid;
  v_is_owner boolean;
  v_is_admin boolean;
begin
  if v_caller is null then
    return jsonb_build_object(
      'error', 'unauthenticated',
      'message', 'Authentication required'
    );
  end if;

  select m.status, m.hackathon_id, m.owner_user_id
    into v_status, v_hackathon_id, v_owner_user_id
    from milestones m
   where m.id = p_milestone_id;

  if not found then
    return jsonb_build_object('error','not_found','message','Milestone not found','milestone_id',p_milestone_id);
  end if;

  select is_hackathon_admin(v_hackathon_id) into v_is_admin;
  select v_caller = v_owner_user_id into v_is_owner;

  if not v_is_owner and not v_is_admin then
    return jsonb_build_object(
      'error', 'forbidden',
      'message', 'Only the milestone owner or an authorized admin can record a submission'
    );
  end if;

  if p_status = 'submitted' then
    if v_status in ('not_started', 'in_progress') then
      return jsonb_build_object(
        'error', 'milestone_not_ready',
        'message', 'Milestone must be marked ready to submit before recording submission',
        'current_status', v_status
      );
    elsif v_status <> 'ready_to_submit' then
      return jsonb_build_object(
        'error', 'invalid_transition',
        'message', 'Milestone is already submitted or confirmed',
        'current_status', v_status
      );
    end if;
  elsif p_status = 'confirmed' then
    if v_status in ('not_started', 'in_progress', 'ready_to_submit') then
      return jsonb_build_object(
        'error', 'milestone_not_ready',
        'message', 'Milestone must be submitted before it can be confirmed',
        'current_status', v_status
      );
    end if;
  else
    return jsonb_build_object(
      'error', 'validation_error',
      'message', 'Status must be submitted or confirmed'
    );
  end if;

  update milestones
     set status = p_status,
         submitted_at = case when p_status = 'submitted' then now() else submitted_at end,
         evidence_url = coalesce(p_evidence_url, evidence_url),
         confirmation_reference = coalesce(p_confirmation_reference, confirmation_reference),
         updated_at = now()
   where id = p_milestone_id;

  insert into activity_events (actor_id, hackathon_id, event_type, entity_type, entity_id, safe_metadata)
  values (v_caller, v_hackathon_id, 'milestone_submission_recorded', 'milestone', p_milestone_id,
          jsonb_build_object('milestone_id', p_milestone_id, 'status', p_status));

  return jsonb_build_object(
    'milestone_id', p_milestone_id,
    'status', p_status,
    'message', 'Milestone submission recorded'
  );
end;
$$;
