# Third-party notices and provenance

## Distributed runtime files

No third-party source packages, external art, recordings, sound IDs, stock meshes, or third-party binary tools are bundled. Runtime uses the Roblox engine API; this project does not license or redistribute the platform itself.

All project code was independently authored for this repository, including standard algorithms such as token buckets, state machines, depth-first maze generation, ring buffers and TTL caches. GitHub and Roblox documentation were consulted for API/security guidance. No third-party examples were copied into the source.

## Development toolchain (downloaded, not redistributed)

| Tool | Locked version | Upstream license/reference |
|---|---|---|
| Luau CLI | 0.751 | MIT; https://github.com/luau-lang/luau |
| Rojo | 7.5.1 | MPL-2.0; https://github.com/rojo-rbx/rojo |
| luau-lsp | 1.71.0 | MIT; https://github.com/JohnnyMorganz/luau-lsp |
| Roblox API declarations from luau-lsp | 1.71.0 | Upstream tool project and Roblox API metadata; fetched for analysis only |
| actions/checkout | 4.2.2 | MIT; https://github.com/actions/checkout |

Pin hashes and download locations are in toolchain.lock.json. Licenses for the tool binaries and their bundled transitive components remain with their respective upstream projects. These tools run on the developer machine or CI; they are not shipped in source archives or Roblox places.

## Audit scope

scripts/audit.py verifies strict/SPDX markers, searches for embedded numeric asset IDs and numeric module loading, checks the runtime-dependency list and pinned CI refs, and flags unexpected file types. A zero finding means these checks passed, not that a legal opinion, malware scan or exhaustive code similarity audit was performed. The maintainer should verify rights and the collective copyright notice before release. The toolkit itself has no runtime paid dependencies.
