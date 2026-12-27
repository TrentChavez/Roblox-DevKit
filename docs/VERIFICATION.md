# Verification

Status as of 2026-12-27: **preview; CLI verified, engine runtime unverified**.

Run `bash scripts/check.sh` to reproduce the following:

| Check | Result |
|---|---|
| Source provenance/hygiene audit | 30 strict Luau files, 0 flagged issues |
| Unit suite in Luau 0.751 | 30 passed, 0 failed |
| Standalone strict type analysis | Passed for all Core modules, configuration and unit suite |
| Luau compilation | Passed for all source/test .luau files |
| Roblox-aware strict type analysis with luau-lsp 1.71.0 | Passed for demo and smoke-test projects |
| Rojo 7.5.1 sourcemaps and binary place builds | Both passed |
| Live Studio client/server and smoke test | Not run (Studio unavailable in build environment) |
| GitHub-hosted workflow | Not yet verified at preparation time |
| Private experience DataStore, cross-server, mobile/gamepad physical devices | Not yet run |

The automated checks cover pure functions, including 50 maze seeds, schema rejection, refill, cache/pool bounds, atomic in-memory exchange, one-time quest claims, profile session ownership, and finite-value handling. They do not prove actual engine behavior.

## Runtime checklist

1. Build/open **Roblox-DevKit-Demo.rbxl** in a separate Studio session. Press Play and inspect Output. Verify the training targets are alive and respawn.
2. Face a target from within range, attack and verify damage. Verify cooldown and combo, no damage through walls or at out-of-range targets, no damage to another player.
3. Test stamina drain/regen, sprint release, burst and block inputs, respawn, collision, keyboard, gamepad and touch emulator. Test device safe-area and low resolution; camera shake is off.
4. Confirm a five-hit training quest grants exactly 25 coins once, and snapshot shows your own inventory. Confirm repeated claim and equip invalid ID don't grant anything.
5. Build/open **Roblox-DevKit-Studio-Smoke.rbxl**; use one local player, inspect both server and client Output for PASS. Test scripts race a bounded startup handshake; rerun if Studio startup exceeds their timeout.
6. In multiplayer Studio testing, confirm each player is isolated, malformed remote requests are rejected, and spam calls cannot grant rewards.
7. Test NPC.follow with your own compatible rig; verify blocked paths, invalid rigs, disposal, and behavior when target/player disappears.
8. Only in a separate private published test experience: enable persistence, exercise reconnect, parallel server lock, expired lease, autosave and shutdown; simulate API failure. Do not enable it for live experience data first.
9. Run Creator Hub performance profiling with realistic server/client counts and mobile devices. No FPS or throughput claims are made by this preview.
