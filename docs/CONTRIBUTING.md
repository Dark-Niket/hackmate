# Contributing

1. Read `AGENTS.md` and relevant product/architecture docs.
2. Create a focused feature branch.
3. Agree on cross-boundary contracts before implementation.
4. Keep PRs small and describe behaviour and any relevant screenshots where useful.
5. Do **not** run `flutter build`, `flutter run`, or local compile/lint cycles as the primary validation path. Push to a branch and let GitHub Actions run formatting checks, analyzer/lints, tests, and release builds.
6. Use `gh` to inspect workflow runs/logs and to manage secrets (e.g. signing certs/keystores) when needed.
7. Update docs for schema, API, permissions or state-transition changes.
8. Never commit secrets, signing material, or unrelated generated files.
9. Request review from the other developer for shared contracts and security-sensitive changes.

See `docs/CI_CD.md` for the CI/CD and signing workflow.
