# HackMate — Project Blueprint

**Product:** HackMate  
**Working tagline:** Build together. Submit on time.  
**Document status:** Foundational product and engineering blueprint  
**Primary clients:** Android and Windows; architecture should allow iOS and web later  
**Team:** Two developers — Dev 1 (frontend/UI/UX) and Dev 2 (backend/integrations)

> HackMate is a hackathon-focused project workspace. It helps individuals and teams manage hackathons, submission milestones, task ownership, review/approval handoffs, and Git activity in one coordinated system.

## Start here

1. Read `PRODUCT_BLUEPRINT.md` completely before implementing features.
2. Read `AGENTS.md` and follow its project-wide rules.
3. Dev 1: use `prompts/DEV1_FRONTEND_MASTER_PROMPT.md`.
4. Dev 2: use `prompts/DEV2_BACKEND_MASTER_PROMPT.md`.
5. Use `prompts/GOOGLE_STITCH_MASTER_PROMPT.md` to generate the design system and screen concepts.
6. Agree on API contracts in `architecture/API_CONTRACT.md` before connecting UI to backend.
7. Track decisions in `architecture/DECISIONS.md`. Do not silently change shared contracts.
8. Do not compile/run Flutter locally. Use GitHub Actions for analysis, tests and builds (see `docs/CI_CD.md`).

## Suggested repository structure

```text
hackmate/
├── AGENTS.md
├── README.md
├── PRODUCT_BLUEPRINT.md
├── CHANGELOG.md
├── .gitignore
├── docs/
│   ├── CONTRIBUTING.md
│   ├── CI_CD.md
│   ├── SECURITY.md
│   └── RELEASE_CHECKLIST.md
├── architecture/
│   ├── SYSTEM_ARCHITECTURE.md
│   ├── DATA_MODEL.md
│   ├── API_CONTRACT.md
│   └── DECISIONS.md
├── design/
│   ├── DESIGN_BRIEF.md
│   └── STITCH_HANDOFF.md
├── prompts/
│   ├── DEV1_FRONTEND_MASTER_PROMPT.md
│   ├── DEV2_BACKEND_MASTER_PROMPT.md
│   └── GOOGLE_STITCH_MASTER_PROMPT.md
└── apps/
    ├── client/       # Flutter app: Android + Windows; iOS-ready
    └── backend/      # Supabase migrations, Edge Functions, webhook handlers
```

The structure is a target, not a demand to create empty folders immediately. Adapt it to the repository after inspecting the actual scaffold.

## First-week outcome

- GitHub Actions CI is configured for Flutter analysis/tests and release builds (no local Flutter compile/run). Android release = arm64 only, signed via CI secrets; Windows release built in CI.
- Flutter app has routing, theme, responsive shell and mock data, validated through CI.
- Supabase project configuration is established without committing secrets.
- Database schema and row-level security are reviewed.
- A documented, versioned API contract exists.
- GitHub App/webhook integration is designed and tested with fixtures before production credentials.
- The team has a small end-to-end vertical slice: create a hackathon → add a milestone → create/assign a task → receive a local reminder → see it on another signed-in device, validated via CI-built artifacts.
