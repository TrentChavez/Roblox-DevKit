# Roblox-DevKit

**An original, dependency-free Luau starter toolkit for Roblox game developers.**

Roblox-DevKit provides independent gameplay modules, a server-authoritative example, strict types, reusable testing utilities, and instructions for AI-assisted development. It is community software, not an official Roblox product.

Version: **0.1.0 — preview** · License: **MIT** · Runtime third-party packages: **0**

> The preview passes automated CLI checks and Roblox-aware type analysis. Actual Studio gameplay, live DataStore behavior, and device testing must still be verified before shipping a production experience.

## Get started

1. Install [Roblox Studio](https://create.roblox.com/) and [Rojo](https://rojo.space/).
2. Clone or download this repository and open its root.
3. Build the demonstration:

   ```sh
   rojo build default.project.json -o Roblox-DevKit-Demo.rbxl
   ```

4. Open the generated place in Roblox Studio and press **Play**. Do not publish the demonstration before reviewing the [security notes](docs/SECURITY_MODEL.md).

For live synchronization, run `rojo serve default.project.json`, connect the Rojo Studio plugin, and use a new empty place. The project generates a training area, three primitive target rigs, a connected maze and low-height terrain, all at runtime. Data persistence is intentionally off by default, including outside Studio.

### Demo controls

| Action | Keyboard/mouse | Gamepad |
|---|---|---|
| Light attack | Left click | R2 |
| Heavy attack | F | R1 |
| Sprint (hold) | Left Shift | L3 |
| Block (hold) | R | L2 |
| Dash | Q | B |
| Slide | C | X |

Touch actions appear through ContextActionService. Walk toward a target, face it, hit five times, and claim the training reward in the HUD. The demo intentionally excludes PvP, animations, licensed sound assets, visual equipment attachments, and an NPC follower rig.

## Modules

| Area | Reusable implementation |
| --- | --- |
| Combat | Combo timing, cooldowns, damage mitigation; server-side overlap/ray checks |
| Movement | Bounded stamina, sprint, speed bursts, ground and cooldown checks |
| Inventory | Stack limits, equipment slots, validated add/remove, atomic in-memory exchange |
| Progression | Quest progress, completion and one-time claim |
| Player data | Whitelisted versioned profiles and session lease transforms, optional UpdateAsync adapter |
| Networking | Request schemas, global and per-route token buckets, rejection counters |
| NPCs | Finite state transitions, opt-in pathfinding follower for your rig |
| World | Seeded connected mazes and procedural primitive terrain |
| UI & FX | Responsive HUD, touch/gamepad inputs, geometry hit flashes and optional camera shake |
| Audio | Optional authorized sound playback wrapper; no included audio content |
| Optimization | Capacity-bounded pool and TTL cache, timings and bounded ring logs |
| Testing | CLI assertions and a Studio smoke-test place |
| AI tools | Repository-aware development/testing skill instructions |

See [API reference](docs/API.md) and [examples](examples/demo/README.md).

## Architecture

```
src/
  Shared/
    Core/                 pure typed Luau modules
    Config.luau           demo configuration, replicated
  Server/
    init.server.luau       demo composition root
    Services/             engine-dependent server adapters
  Client/
    init.client.luau       input and client event handlers
    HUD.luau              UI
    Effects.luau          visual effects
    Audio.luau            authorized sound wrapper
tests/
  luau/                   offline executable unit tests
  studio/                 engine smoke scripts
docs/                     API, architecture and verification
ai-skills/                agent development instructions
scripts/                  reproducible checks and tool installer
```

No runtime dependency manager is required. Use a single Core module directly or use the demo service composition as a reference. Core controllers do not depend on Roblox services, while server/client adapters depend on Studio.

## Run the checks

On Linux x86-64 (or WSL):

```sh
python3 scripts/install_tools.py
bash scripts/check.sh
```

The installer downloads pinned official tool releases, verifies SHA-256 checksums and keeps them in the Git-ignored `.tools/` directory. For other systems, install equivalent versions of Luau, Rojo and luau-lsp manually. Set `DEVKIT_TOOLS` to their directory along with the locked Roblox type declaration file. The same check runs in GitHub Actions. Source files all use strict Luau. The automated checks do not launch Studio.

For Engine testing:

```sh
rojo build studio-tests.project.json -o Roblox-DevKit-Studio-Smoke.rbxl
```

Open it in Studio and press Play. Look for the two smoke-test PASS messages. See [verification steps](docs/VERIFICATION.md) and the full [release checklist](docs/RELEASE_CHECKLIST.md).

## Contribute

See [CONTRIBUTING.md](CONTRIBUTING.md). Bug reports, testing improvements, new modules, documentation and accessibility fixes are welcome. Please follow the [security policy](SECURITY.md) for sensitive findings.

## License and provenance

All newly authored source and documentation are intended for MIT distribution, with the standard notice in [LICENSE](LICENSE). No third-party runtime code, Roblox marketplace assets, licensed music, or proprietary game material is bundled. Standard algorithms are implemented independently. Development tools are not redistributed; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Roblox is a trademark of its respective owner. The project is an independent community toolkit and does not imply endorsement or affiliation.

## First-run troubleshooting

| Symptom | What to check |
| --- | --- |
| Rojo cannot build the demo | Run the build command from the repository root and confirm that `default.project.json` is present. Check that the installed Rojo version is compatible with the locked toolchain. |
| Studio opens an empty place | Confirm that you opened the generated demo file, then press Play to allow the runtime world generator to execute. Check the Studio Output window for errors. |
| CLI checks pass but the demo fails in Studio | CLI tests do not exercise the Roblox engine. Build and run the Studio smoke-test place and capture the first relevant error from Output. |
| Player progress disappears between sessions | Persistence is deliberately disabled in the preview; see the player-data and security documentation before enabling it in a separate test experience. |

When opening a bug report, include the commit or tag, operating system, Studio and Rojo versions, reproduction steps, expected and actual results, and relevant sanitized error output. Never include access tokens, private player data, or credentials.
