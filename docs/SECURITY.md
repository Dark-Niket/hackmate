# Security Baseline

- Never commit `.env`, private keys, service-role keys, signing keys, keystores/certs, or tokens.
- Flutter clients may contain only public configuration intended for clients.
- Release signing material (Android keystore/cert, Windows signing cert if used) must be generated locally, kept out of git, and stored as GitHub Actions secrets via `gh secret set`. CI reads them only at build time.
- Do not run local Flutter builds as a workaround for CI; fix CI so secrets/paths are correct.
- Enforce team and resource access through RLS and trusted server checks.
- Use least-privilege GitHub App permissions.
- Verify GitHub webhook signatures and delivery idempotency.
- Do not trust client-supplied actor/role/reviewer fields.
- Validate URLs, uploads and invitation tokens.
- Keep invitation tokens hashed at rest.
- Redact secrets from logs.
- Do not ingest source code for basic Git activity.
- Do not implement hidden monitoring or surveillance.
- Add cross-team authorization tests before launch.
