---
name: roblox-testing
description: Reproduce and report Roblox-DevKit verification results.
---

Install exact pinned tools with scripts/install_tools.py (Linux) and run scripts/check.sh. Run tests/studio with the separate project in Roblox Studio; follow docs/VERIFICATION.md. Never enable persistence against a production game.

Record actual versions, commands, results and defects. Distinguish Luau type analysis, Luau runtime assertions, Rojo builds, GitHub CI, Studio smoke tests, live DataStore tests, and actual device tests. Do not fabricate passes or use labels like production-ready without evidence.
