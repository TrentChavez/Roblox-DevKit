---
name: roblox-security
description: Review DevKit client-server and data-persistence changes.
---

Treat every client request as untrusted. Read docs/SECURITY_MODEL.md. Review schema, rate limits, player identity, authorization, deterministic server state, range, cooldowns and budget limits. Reject arbitrary nested payloads and non-finite numbers. Never use remote module IDs or loadstring.

Keep all economy and persistent mutation server-only. Do not expose Inventory.trade directly over a remote. Add tests for duplicates, invalid values, replay, concurrent sessions, failure and shutdown. Record limitations honestly; don't claim total exploit prevention.
