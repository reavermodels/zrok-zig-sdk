# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-12-29

Initial release, mirroring the layout and conventions of
[zrok-rust-sdk](https://github.com/reavermodels/zrok-rust-sdk).

### Added

- `ZrokClient`: client for the zrok controller `api/v2` REST API
  (zrok >= 2.0), with `x-token` authentication, the
  `application/zrok.v1+json` media type and `ZROK2_API_ENDPOINT` /
  `ZROK2_API_TOKEN` environment construction (deprecated `ZROK_API_ENDPOINT`
  still honored). Built on the Zig 0.17 standard library only — no
  third-party dependencies.
- Full API groups, mirroring the official zrok SDKs:
  - Account: invitations, login, registration, password management,
    token regeneration, registration-token verification.
  - Environment: enable and disable.
  - Share: create/update/delete shares and accesses, share names and
    namespaces, name reservations.
  - Metadata: configuration, overview (including per-organization accounts),
    account/environment/share/frontend details, filtered listings with
    operator and activity filters, metrics and sparklines, version inventory.
  - Admin: accounts, frontends and grants, identities, invite tokens,
    namespaces and grants, organizations and members, limit classes,
    skip-interstitial grants.
  - Agent: enroll, unenroll, ping, remote share/access lifecycle, remote
    status, share HTTP health checks.
- Typed request/response models with tolerant decoding (field defaults,
  unknown fields ignored) and enums for share/backend/permission modes.
- Request encoding that omits null fields, matching the official SDKs, and
  percent-encoded query building for the filtered listings.
- Unified error set that preserves controller error codes and messages
  (`lastApiError()` keeps the HTTP status, the reported code and the message).
- Runnable examples: configuration, overview, environment, share lifecycle.
- Integration suite against an in-process mock controller plus unit tests,
  and a live check against the zrok.io service in CI is not required
  (tests run fully offline).
- CI (fmt, build, tests on Linux/macOS/Windows).

[0.1.0]: https://github.com/reavermodels/zrok-zig-sdk/releases/tag/v0.1.0
