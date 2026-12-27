# Release checklist

- [x] Initial independent source implementation and MIT notice.
- [x] No third-party runtime dependencies or incorporated assets found in repository scan.
- [x] SHA-256 locked development tools with read-only CI permissions.
- [x] Pure unit suite passes; all source compiles.
- [x] Roblox-aware strict type analysis and Rojo builds pass.
- [x] Documentation, contribution and security policies.
- [ ] Review correctness of copyright holder and ensure contributor rights before a public release.
- [ ] Run GitHub Actions on the actual repository, inspect all logs.
- [ ] Complete Studio runtime smoke test, actual playtest and device checks.
- [ ] Validate DataStore adapter in isolated test experience before enabling public persistent game.
- [ ] For stable release, resolve discovered defects, document compatibility and publish verified changelog.

This preview is suitable for review and contribution, not a claim of production certification. No automatic public publishing step exists.
