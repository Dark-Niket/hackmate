-- HackMate Row-Level Security policies (Dev 2 backend)
-- Enforced server-side; client-side hiding is NOT authorization.
-- See AGENTS.md §7 and PRODUCT_BLUEPRINT.md §5.

alter table profiles enable row level security;
alter table teams enable row level security;
alter table team_members enable row level security;
alter table team_invitations enable row level security;
alter table hackathons enable row level security;
alter table hackathon_members enable row level security;
alter table milestones enable row level security;
alter table tasks enable row level security;
alter table task_assignees enable row level security;
alter table task_checklist_items enable row level security;
alter table task_dependencies enable row level security;
alter table task_reviews enable row level security;
alter table handoff_acknowledgements enable row level security;
alter table attachments enable row level security;
alter table github_installations enable row level security;
alter table repositories enable row level security;
alter table task_git_links enable row level security;
alter table git_events enable row level security;
alter table notification_preferences enable row level security;
alter table device_tokens enable row level security;
alter table notifications enable row level security;
alter table activity_events enable row level security;

-- Helper: current user is a member of a team (any role)
create or replace function is_team_member(team_id uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from team_members
    where team_id = is_team_member.team_id
      and user_id = auth.uid()
  );
$$;

-- Helper: current user is admin or owner of a team
create or replace function is_team_admin(team_id uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from team_members
    where team_id = is_team_admin.team_id
      and user_id = auth.uid()
      and role in ('owner','admin')
  );
$$;

-- Helper: current user is a member of a hackathon (via team or direct)
create or replace function is_hackathon_member(hackathon_id uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from hackathon_members hm
    where hm.hackathon_id = is_hackathon_member.hackathon_id
      and hm.user_id = auth.uid()
  )
  or exists (
    select 1 from hackathons h
    join team_members tm on tm.team_id = h.team_id
    where h.id = is_hackathon_member.hackathon_id
      and tm.user_id = auth.uid()
  );
$$;

-- Helper: current user is hackathon admin/owner
create or replace function is_hackathon_admin(hackathon_id uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from hackathon_members hm
    where hm.hackathon_id = is_hackathon_admin.hackathon_id
      and hm.user_id = auth.uid()
      and (hm.role = 'owner' or hm.role = 'admin')
  )
  or exists (
    select 1 from hackathons h
    join team_members tm on tm.team_id = h.team_id
    where h.id = is_hackathon_admin.hackathon_id
      and tm.user_id = auth.uid()
      and tm.role in ('owner','admin')
  );
$$;

-- ---------------------------------------------------------------------------
-- profiles
-- ---------------------------------------------------------------------------
create policy profiles_select_own on profiles
  for select using (auth.uid() = id);
create policy profiles_insert_own on profiles
  for insert with check (auth.uid() = id);
create policy profiles_update_own on profiles
  for update using (auth.uid() = id);

-- ---------------------------------------------------------------------------
-- teams
-- ---------------------------------------------------------------------------
create policy teams_select_member on teams
  for select using (is_team_member(id));
create policy teams_insert_auth on teams
  for insert with check (auth.uid() = created_by);
create policy teams_update_admin on teams
  for update using (is_team_admin(id));
create policy teams_delete_admin on teams
  for delete using (is_team_admin(id));

-- ---------------------------------------------------------------------------
-- team_members
-- ---------------------------------------------------------------------------
create policy team_members_select_own_team on team_members
  for select using (is_team_member(team_id));
create policy team_members_insert_admin on team_members
  for insert with check (is_team_admin(team_id));
create policy team_members_update_admin on team_members
  for update using (is_team_admin(team_id));
create policy team_members_delete_admin on team_members
  for delete using (is_team_admin(team_id));

-- ---------------------------------------------------------------------------
-- team_invitations
-- ---------------------------------------------------------------------------
create policy team_invitations_select_admin on team_invitations
  for select using (is_team_admin(team_id));
create policy team_invitations_insert_admin on team_invitations
  for insert with check (is_team_admin(team_id));
create policy team_invitations_update_admin on team_invitations
  for update using (is_team_admin(team_id));

-- ---------------------------------------------------------------------------
-- hackathons
-- ---------------------------------------------------------------------------
create policy hackathons_select_member on hackathons
  for select using (
    team_id is null and created_by = auth.uid()
    or is_hackathon_member(id)
  );
create policy hackathons_insert_auth on hackathons
  for insert with check (auth.uid() = created_by);
create policy hackathons_update_admin on hackathons
  for update using (is_hackathon_admin(id));
create policy hackathons_delete_admin on hackathons
  for delete using (is_hackathon_admin(id));

-- ---------------------------------------------------------------------------
-- hackathon_members
-- ---------------------------------------------------------------------------
create policy hackathon_members_select_member on hackathon_members
  for select using (is_hackathon_member(hackathon_id));
create policy hackathon_members_insert_admin on hackathon_members
  for insert with check (is_hackathon_admin(hackathon_id));

-- ---------------------------------------------------------------------------
-- milestones
-- ---------------------------------------------------------------------------
create policy milestones_select_member on milestones
  for select using (
    exists (
      select 1 from hackathons h
      where h.id = milestones.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy milestones_insert_member on milestones
  for insert with check (
    exists (
      select 1 from hackathons h
      where h.id = milestones.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_admin(h.id))
    )
  );
create policy milestones_update_member on milestones
  for update using (
    exists (
      select 1 from hackathons h
      where h.id = milestones.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_admin(h.id))
    )
  );

-- ---------------------------------------------------------------------------
-- tasks
-- ---------------------------------------------------------------------------
create policy tasks_select_member on tasks
  for select using (
    exists (
      select 1 from hackathons h
      where h.id = tasks.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy tasks_insert_member on tasks
  for insert with check (
    exists (
      select 1 from hackathons h
      where h.id = tasks.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_admin(h.id))
    )
    and auth.uid() = created_by
  );
create policy tasks_update_assignee_or_admin on tasks
  for update using (
    auth.uid() = created_by
    or exists (
      select 1 from task_assignees ta
      where ta.task_id = tasks.id and ta.user_id = auth.uid()
    )
    or auth.uid() = reviewer_id
    or exists (
      select 1 from hackathons h
      where h.id = tasks.hackathon_id and is_hackathon_admin(h.id)
    )
  );

-- ---------------------------------------------------------------------------
-- task_assignees
-- ---------------------------------------------------------------------------
create policy task_assignees_select_member on task_assignees
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_assignees.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy task_assignees_insert_admin on task_assignees
  for insert with check (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_assignees.task_id
        and is_hackathon_admin(h.id)
    )
  );

-- ---------------------------------------------------------------------------
-- task_checklist_items
-- ---------------------------------------------------------------------------
create policy task_checklist_items_select_member on task_checklist_items
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_checklist_items.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy task_checklist_items_update_assignee on task_checklist_items
  for update using (
    exists (
      select 1 from task_assignees ta
      where ta.task_id = task_checklist_items.task_id
        and ta.user_id = auth.uid()
    )
  );

-- ---------------------------------------------------------------------------
-- task_dependencies
-- ---------------------------------------------------------------------------
create policy task_dependencies_select_member on task_dependencies
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_dependencies.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy task_dependencies_insert_admin on task_dependencies
  for insert with check (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_dependencies.task_id
        and is_hackathon_admin(h.id)
    )
  );

-- ---------------------------------------------------------------------------
-- task_reviews
-- ---------------------------------------------------------------------------
create policy task_reviews_select_member on task_reviews
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_reviews.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy task_reviews_insert_reviewer_or_admin on task_reviews
  for insert with check (
    auth.uid() = reviewer_id
    or exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_reviews.task_id and is_hackathon_admin(h.id)
    )
  );

-- ---------------------------------------------------------------------------
-- handoff_acknowledgements
-- ---------------------------------------------------------------------------
create policy handoff_acknowledgements_select_member on handoff_acknowledgements
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = handoff_acknowledgements.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy handoff_acknowledgements_insert_recipient on handoff_acknowledgements
  for insert with check (
    auth.uid() = recipient_id
  );

-- ---------------------------------------------------------------------------
-- attachments
-- ---------------------------------------------------------------------------
create policy attachments_select_member on attachments
  for select using (
    exists (
      select 1 from hackathons h
      where h.id = attachments.hackathon_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
    or exists (
      select 1 from milestones m
      where m.id = attachments.milestone_id
        and exists (
          select 1 from hackathons h
          where h.id = m.hackathon_id
            and (h.created_by = auth.uid() or is_hackathon_member(h.id))
        )
    )
    or exists (
      select 1 from tasks t
      where t.id = attachments.task_id
        and exists (
          select 1 from hackathons h
          where h.id = t.hackathon_id
            and (h.created_by = auth.uid() or is_hackathon_member(h.id))
        )
    )
  );
create policy attachments_insert_member on attachments
  for insert with check (auth.uid() = uploaded_by);

-- ---------------------------------------------------------------------------
-- GitHub integration (read via trusted functions; RLS limits direct access)
-- ---------------------------------------------------------------------------
create policy github_installations_select_team_member on github_installations
  for select using (is_team_member(team_id));
create policy repositories_select_team_member on repositories
  for select using (
    exists (
      select 1 from github_installations gi
      where gi.id = repositories.installation_id and is_team_member(gi.team_id)
    )
  );
create policy task_git_links_select_member on task_git_links
  for select using (
    exists (
      select 1 from tasks t
      join hackathons h on h.id = t.hackathon_id
      where t.id = task_git_links.task_id
        and (h.created_by = auth.uid() or is_hackathon_member(h.id))
    )
  );
create policy git_events_select_member on git_events
  for select using (
    exists (
      select 1 from repositories r
      join github_installations gi on gi.id = r.installation_id
      where r.id = git_events.repository_id and is_team_member(gi.team_id)
    )
  );

-- ---------------------------------------------------------------------------
-- Notifications & devices
-- ---------------------------------------------------------------------------
create policy notification_preferences_select_own on notification_preferences
  for select using (auth.uid() = user_id);
create policy notification_preferences_upsert_own on notification_preferences
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy device_tokens_select_own on device_tokens
  for select using (auth.uid() = user_id);
create policy device_tokens_insert_own on device_tokens
  for insert with check (auth.uid() = user_id);
create policy device_tokens_update_own on device_tokens
  for update using (auth.uid() = user_id);

create policy notifications_select_own on notifications
  for select using (auth.uid() = recipient_id);
create policy notifications_update_own on notifications
  for update using (auth.uid() = recipient_id);

create policy activity_events_select_member on activity_events
  for select using (
    team_id is null
    or exists (
      select 1 from team_members tm
      where tm.team_id = activity_events.team_id and tm.user_id = auth.uid()
    )
  );
