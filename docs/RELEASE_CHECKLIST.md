# Release Checklist

## Product
- [ ] Core hackathon, milestone and task flows work.
- [ ] Prepared/submitted/confirmed are distinct.
- [ ] Review/approval/handoff works.
- [ ] Git events never silently approve work.
- [ ] Notification preferences are respected.

## Quality / CI
- [ ] GitHub Actions workflow green (analyze, test, Android arm64 release build, Windows release build).
- [ ] No local Flutter build/run was relied on as the validation gate; CI artifacts are the source of truth.
- [ ] Android arm64 release artifact downloaded from Actions and smoke-tested on at least one real device.
- [ ] Windows release artifact downloaded from Actions and smoke-tested at multiple window sizes.
- [ ] iOS tested before iOS release (when iOS target is enabled).
- [ ] Loading, empty, error and offline states reviewed.
- [ ] Keyboard navigation checked on Windows.
- [ ] Accessibility and contrast reviewed.

## Backend/security
- [ ] RLS policies tested with multiple users/teams.
- [ ] No secrets in client or repository.
- [ ] Webhook signature and duplicate delivery tests pass.
- [ ] Dependency cycles rejected.
- [ ] Audit events recorded for approvals and overrides.
- [ ] Rate limits/retries/error monitoring configured.

## Release operations
- [ ] Production environment isolated from development.
- [ ] Database migrations reviewed and backed up.
- [ ] Release signing cert/keystore generated locally (not committed); secret values stored in GitHub repo secrets via `gh`.
- [ ] Android arm64 release build is signed in CI using the stored secrets.
- [ ] Windows release build produced by CI and packaged for distribution.
- [ ] Privacy policy and terms prepared.
- [ ] Account/data deletion process documented.
- [ ] Support/contact route available.
- [ ] Version and changelog updated.
