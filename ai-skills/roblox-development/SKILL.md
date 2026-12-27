---
name: roblox-development
description: Develop independent strict Luau gameplay modules and Roblox adapters in Roblox-DevKit.
---

Read AGENTS.md, docs/API.md and docs/ARCHITECTURE.md before editing. Prefer pure Core functions and explicitly typed state. Never write new proprietary game clones, copy third-party scripts or include asset IDs without authorization.

1. Identify the relevant public API and its callers.
2. Design state, ownership, bounds and cleanup. Keep core logic separate from services.
3. Write strict Luau with an SPDX marker. Integrate Roblox adapters through Rojo paths.
4. Add unit tests, especially failure paths; add Studio smoke coverage for engine changes.
5. Run scripts/check.sh, and independently review docs and license manifest.
6. Describe verified checks and unresolved runtime limitations. Never claim that a place build is a playtest.
