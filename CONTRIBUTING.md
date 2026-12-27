# Contributing

We welcome original code, documentation, bug fixes and reproducible tests.

1. Fork the repository and create a focused branch.
2. Use strict Luau and clear exported types. Do not add unaudited dependencies or remotely loaded modules.
3. Keep pure logic independent of Roblox services when practical; inject clocks for deterministic tests.
4. Add regression tests, run scripts/check.sh, and run the Studio checklist for engine-dependent modifications.
5. Document what was tested and what was not. Avoid promises about throughput or anti-cheat completeness.
6. Open a pull request with a short explanation and relevant screenshots or logs (without private data).

By submitting a contribution, you represent that you have the rights necessary to provide it under this project's MIT license. Identify third-party material and its exact upstream version/license; do not submit ripped assets, company IP, copied scripts, or unreviewed AI output.

For changes generated with AI, review each public API and security boundary, run the same tests, and state meaningful known limitations. Automated checks are not a substitute for developer review.
