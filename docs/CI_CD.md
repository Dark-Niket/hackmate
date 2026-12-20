# CI/CD (GitHub Actions) — No Local Flutter Builds

This project uses **GitHub Actions as the only validation/build system** for the Flutter client. Developers/agents must **not** compile or run the Flutter app locally (`flutter run`, `flutter build`, local Gradle/MSBuild builds are not the acceptance gate).

## Policy

- No local Flutter compile/run for validation.
- All Flutter formatting checks, analyzer/lints, tests, and release builds run in GitHub Actions.
- Build artifacts come from CI only.
- Fix failures by pushing changes and inspecting runs with `gh`.

## Required workflows

Create/maintain workflows under `.github/workflows/`:

1. **`ci.yml` (PRs + pushes)**
   - `flutter pub get`
   - `dart format --output=none --set-exit-if-changed .`
   - `flutter analyze`
   - `flutter test`

2. **`release-android.yml` (arm64 release, signed)**
   - Trigger: manual (`workflow_dispatch`) and/or tag.
   - Build: `flutter build apk --release --target-platform android-arm64` (or split-per-abi with arm64 artifact; prefer arm64-focused output as agreed).
   - Signs the APK/AAB using a release keystore restored from GitHub secrets.
   - Uploads the signed artifact.

3. **`release-windows.yml` (Windows release)**
   - Trigger: manual (`workflow_dispatch`) and/or tag.
   - Runs on `windows-latest`.
   - Build: `flutter build windows --release`.
   - Packages output (zip/msix as decided) and uploads artifact.
   - If code signing is used, cert is restored from secrets; otherwise document unsigned status explicitly.

> Agents should prefer small, deterministic workflows and pin Flutter/action versions.

## Android signing (arm64 release)

### 1) Generate a release keystore locally (do NOT commit)

Example (run locally, keep file outside repo or ensure ignored):

```bash
keytool -genkey -v -keystore hackmate-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias hackmate
```

This creates `hackmate-release.jks` (or similar). Never commit it (`*.jks`/`*.keystore` are ignored).

### 2) Store secrets in the GitHub repo via `gh`

Base64 the keystore so it can be stored as a secret value:

```bash
base64 -w 0 hackmate-release.jks > hackmate-release.jks.b64
gh secret set ANDROID_KEYSTORE_BASE64 < hackmate-release.jks.b64
gh secret set ANDROID_KEYSTORE_PASSWORD --body '<keystore-password>'
gh secret set ANDROID_KEY_ALIAS --body 'hackmate'
gh secret set ANDROID_KEY_PASSWORD --body '<key-password>'
```

Notes:
- Use `gh secret set` interactively or via stdin; avoid leaking values in shell history where possible.
- For environment-scoped secrets use `--env <name>`.
- Never print secret values.

### 3) CI restores the keystore

Workflow step (Linux runner):

```bash
echo "$ANDROID_KEYSTORE_BASE64" | base64 --decode > android/app/hackmate-release.jks
```

Then provide `key.properties` (generated in CI, not committed) pointing at the keystore:

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=hackmate-release.jks
```

Wire `android/app/build.gradle(.kts)` signing config to read `key.properties` for release builds. The keystore/properties files exist only in the CI workspace.

## Windows release signing (optional but recommended)

If signing is required:
- Generate/export a code-signing cert locally (`.pfx`), never commit.
- Store as secrets via `gh`:

```bash
base64 -w 0 hackmate-windows.pfx > hackmate-windows.pfx.b64
gh secret set WINDOWS_CERT_BASE64 < hackmate-windows.pfx.b64
gh secret set WINDOWS_CERT_PASSWORD --body '<password>'
```

- Restore and sign in the Windows workflow (e.g. `signtool`). If not signing, the workflow should still produce a reproducible unsigned artifact and the release checklist must note it.

## How to run/check builds (no local Flutter)

```bash
# trigger release build
gh workflow run release-android.yml
gh workflow run release-windows.yml

# watch / inspect
gh run list --limit 10
gh run watch <run-id>
gh run view <run-id> --log
```

Download artifacts from the Actions run (`gh run download <run-id>`) for smoke testing.

## Release targets

- **Android:** arm64 release build only (signed). This is the primary Android artifact.
- **Windows:** release build artifact from `windows-latest`.

## What agents should do on failure

1. Read the failing Actions log with `gh run view --log`.
2. Fix source/config in the repo.
3. Push and re-run workflow.
4. Do not "verify" by building locally.
