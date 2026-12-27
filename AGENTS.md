# Coding agent instructions

- Read README.md, docs/ARCHITECTURE.md, docs/API.md and docs/SECURITY_MODEL.md.
- Follow relevant ai-skills/*/SKILL.md.
- New Luau scripts must start with --!strict and an MIT SPDX line.
- Preserve the Core/Server/Client layering. Server-side authority for economy and damage. No user-supplied asset IDs, third-party copied code, secrets, remote requires or unpinned dependencies.
- Run scripts/check.sh. If Roblox Studio is unavailable, report that limitation; don't invent runtime results.
- Update documentation, test coverage, provenance and changelog with meaningful changes.
- Ask the project owner before publishing or changing repository visibility.
