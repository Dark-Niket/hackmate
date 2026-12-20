# System Architecture

## 1. Logical components

```text
                 ┌────────────────────────────┐
                 │ Flutter clients            │
                 │ Android / Windows / iOS    │
                 └─────────────┬──────────────┘
                               │ HTTPS / Realtime
                 ┌─────────────▼──────────────┐
                 │ Supabase                  │
                 │ Auth / Postgres / Storage  │
                 │ RLS / Realtime             │
                 └──────┬──────────────┬──────┘
                        │              │
              ┌─────────▼──────┐  ┌────▼─────────────────┐
              │ Trusted server │  │ Notification service │
              │ Edge Functions │  │ FCM + local schedule │
              └──────┬────────┘  └──────────────────────┘
                     │
             ┌───────▼──────────┐
             │ GitHub App       │
             │ REST API/Webhooks│
             └──────────────────┘
```

## 2. Client responsibilities

- Render UI and handle navigation.
- Cache authorized data.
- Schedule personal local reminders.
- Subscribe to relevant Realtime channels.
- Submit user actions to trusted backend/database policies.
- Never hold service-role or GitHub App private credentials.

## 3. Backend responsibilities

- Authenticate users.
- Enforce team/hackathon/task authorization.
- Validate state transitions and dependencies.
- Persist audit/activity records.
- Receive and verify GitHub webhooks.
- Fetch permitted GitHub metadata.
- Dispatch push notifications.
- Reconcile reminders when deadlines/statuses change.

## 4. GitHub integration flow

1. Team admin installs HackMate GitHub App on selected account/repositories.
2. Backend stores installation ID and selected repository metadata.
3. GitHub sends webhook to trusted endpoint.
4. Endpoint verifies `X-Hub-Signature-256`.
5. Endpoint checks `X-GitHub-Delivery` for idempotency.
6. Event is normalized into an internal event.
7. Relevant repository/task records are updated.
8. Activity event is written.
9. Notification rules decide who should be notified.
10. Client receives Realtime update and/or push notification.

Do not treat webhook payload as trusted until signature verification succeeds.

## 5. Reminder architecture

- Store milestone due timestamp in UTC and IANA timezone identifier.
- Client schedules local notifications for its signed-in user's reminder preferences.
- Backend maintains durable reminder jobs for team-wide events and cross-device delivery.
- Deduplicate by milestone, reminder offset, recipient and delivery channel.
- When due date/status changes, cancel/recompute pending jobs.
- Handle device permission denial and OS scheduling limits honestly.
- Do not promise exact delivery under battery restrictions.

## 6. Local Git agent (future)

Potential Windows-only companion:
- User explicitly selects repository folders.
- Reads local Git metadata through safe Git commands or a maintained library.
- Reports current branch, dirty state, ahead/behind counts and latest local commit.
- Does not read source file contents.
- Does not run arbitrary commands from the backend.
- Requires explicit pairing/authentication.
- Can be paused or disconnected.
- Sends only minimum metadata over authenticated TLS.

Do not include this agent in the initial MVP unless the core workflow is stable.

## 7. Deployment environments

Maintain separate:
- dev (isolated Supabase project/environment)
- staging
- production

Use separate Supabase projects or isolated environments. Never point test data at production. Keep secrets in environment variables or a managed secret store. Flutter validation/builds run in GitHub Actions (not on developer machines).
