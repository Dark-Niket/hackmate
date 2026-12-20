# Shared Edge Functions — Environment Variables

The following environment variables must be configured for the HackMate backend
Edge Functions. They are secrets: set them via `gh secret set` (GitHub Actions/
repository secrets) or the Supabase dashboard project settings. **Never commit
them to the repository.**

## `apps/backend/functions/github-webhook`

| Variable | Required | Description |
|---|---|---|
| `HACKMATE_WEBHOOK_SECRET` | yes | GitHub App webhook secret used to verify `X-Hub-Signature-256` HMAC-SHA256. |
| `SUPABASE_URL` | yes | Supabase project URL. |
| `SUPABASE_SERVICE_ROLE_KEY` | yes | Service-role key used by the trusted function to write `git_events` / `activity_events`. Server-side only. |

## `apps/backend/functions/send-push-notification`

| Variable | Required | Description |
|---|---|---|
| `FCM_SERVER_KEY` | yes | FCM credential used as the Bearer token for FCM v1 `messages:send`. |
| `FCM_PROJECT_ID` | yes | GCP project ID for the FCM v1 endpoint URL. |
| `SUPABASE_URL` | yes | Supabase project URL. |
| `SUPABASE_SERVICE_ROLE_KEY` | yes | Service-role key used to read preferences/device tokens and write `notifications`. |

## Behaviour when credentials are absent

- `send-push-notification` returns `200 { status: 'skipped', reason: 'no_fcm_credentials' }` when FCM credentials are not configured; the durable `notifications` row is still written so the in-app inbox is not affected.

## Security notes

- Webhook secrets, service-role keys and FCM credentials must never be logged or returned in responses.
- All privileged writes go through the service-role client inside these trusted functions; the Flutter client never holds these values.
