# zrok-zig

[Zig](https://ziglang.org) SDK for the [zrok](https://zrok.io) controller REST API.

[![CI](https://github.com/reavermodels/zrok-zig-sdk/actions/workflows/ci.yml/badge.svg)](https://github.com/reavermodels/zrok-zig-sdk/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)

[zrok](https://zrok.io) is an open-source, zero-trust sharing platform built on [OpenZiti](https://openziti.io). This package implements the **zrok controller `api/v2` control plane** — the same API the official Python, Node.js and Go SDKs target — so your Zig applications, services and tooling can manage zrok accounts, environments, shares, accesses, frontends and more, natively.

## Compatibility

| | |
| --- | --- |
| API | zrok controller `api/v2` (zrok >= 2.0, e.g. `v2.0.11`) |
| Default endpoint | `https://api-v2.zrok.io` (the zrok.io service) |
| Authentication | account API token, sent as the `x-token` header |
| Media type | `application/zrok.v1+json` |
| Zig | 0.17.1 (no third-party dependencies, std only) |
| TLS | std `crypto.tls` client |

The controller of the hosted zrok.io service also serves the legacy `api/v1` (used by zrok 1.x); point `ZROK2_API_ENDPOINT` at any zrok >= 2.0 controller (self-hosted or the hosted v2 endpoint) to use this SDK.

## Installation

Add the package to your `build.zig.zon`:

```bash
zig fetch --save=zrok https://github.com/reavermodels/zrok-zig-sdk/archive/<git-commit-or-tag>.tar.gz
```

and wire it up in `build.zig`:

```zig
const zrok = b.dependency("zrok", .{});
const mod = zrok.module("zrok");
```

Then `const zrok = @import("zrok");` in your sources.

Looking for a command line client? [`zigrok`](https://github.com/reavermodels/zigrok) is a standalone CLI built on this SDK.

## Quick start

```zig
const std = @import("std");
const zrok = @import("zrok");

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    var client = try zrok.ZrokClient.init(allocator, io, zrok.DEFAULT_ENDPOINT);
    defer client.deinit();
    try client.setToken("your-account-token"); // account API token

    var configuration = try client.metadata().configuration(allocator);
    defer configuration.deinit();
    std.debug.print("controller version: {s}\n", .{configuration.value.version});
}
```

Prefer reading the environment, like the official tooling? Use
`zrok.ZrokClient.initFromEnv(allocator, io, init.environ_map)`, which reads
`ZROK2_API_ENDPOINT` / `ZROK2_API_TOKEN` (see [Authentication](#authentication)).

Responses are returned as `std.json.Parsed(T)` values that own their memory:
call `deinit()` when you are done with them.

API operations are grouped into sub-clients, one per API group of the
controller — mirroring the official zrok SDKs:

| Accessor | API group | Operations |
| --- | --- | --- |
| `client.account()` | Account | `changePassword`, `invite`, `login`, `regenerateAccountToken`, `register`, `resetPassword`, `resetPasswordRequest`, `verify` |
| `client.admin()` | Admin | accounts, frontends and grants, identities, invite tokens, namespaces and grants, organizations and members, limit classes, skip-interstitial |
| `client.agent()` | Agent | `enroll`, `unenroll`, `ping`, `remoteShare`, `remoteUnshare`, `remoteAccess`, `remoteUnaccess`, `remoteStatus`, `shareHttpHealthcheck` |
| `client.environment()` | Environment | `enable`, `disable` |
| `client.metadata()` | Metadata | `configuration`, `clientVersionCheck`, `overview`, `orgAccountOverview`, details, filtered listings, metrics, sparklines, `versionInventory` |
| `client.share()` | Share | `share`, `updateShare`, `unshare`, `access`, `updateAccess`, `unaccess`, share names and namespaces |

## Authentication

Authenticated calls send the account API token as the `x-token` header:

```zig
var client = try zrok.ZrokClient.init(allocator, io, "https://api-v2.zrok.io");
defer client.deinit();
try client.setToken(token);
```

`ZrokClient.initFromEnv` reads the endpoint and the token from the
environment, matching the official zrok v2 tooling:

| Variable | Meaning | Default |
| --- | --- | --- |
| `ZROK2_API_ENDPOINT` | Controller endpoint (`ZROK_API_ENDPOINT` works but is deprecated) | `https://api-v2.zrok.io` |
| `ZROK2_API_TOKEN` | Account API token | — |

## Error handling

Transport, decoding and controller errors share one error set:

```zig
var share = client.share().share(allocator, request) catch |err| switch (err) {
    error.Api => {
        const detail = client.lastApiError();
        std.debug.print("controller rejected the share: {d} {s} (code {?d})\n",
            .{ detail.status, detail.message, detail.code });
    },
    else => std.debug.print("request failed: {s}\n", .{@errorName(err)}),
};
```

Controller errors keep the HTTP status (`detail.status`), the reported `code`
(e.g. `401`) and the message, e.g. `{"code":401,"message":"unauthenticated for
invalid credentials"}` surfaces as `error.Api` with those details in
`client.lastApiError()`.

## Share defaults (matching the official tooling)

`ShareRequest.init` always sends two fields the controller cares about, mirroring the official zrok SDKs and the `zrok2` CLI:

| Field | Default | How to change it |
| --- | --- | --- |
| `authScheme` | `"none"` | `.withBasicAuth(users)` sets `basic` + users, `.withOauth(provider, domains, interval)` sets `oauth` + provider |
| `permissionMode` | `"closed"` | `.withOpenPermission()` opens the share; `.withAccessGrants(accounts)` keeps it closed and lists the allowed accounts |

The controller rejects a `POST /share` without a known auth scheme (`error
parsing auth scheme`), so the scheme is never omitted; and the official CLI
creates shares closed by default, opting in with `--open`, so this SDK does
the same.

## Command line client

[`zigrok`](https://github.com/reavermodels/zigrok) is a command line client
built on this SDK, with JSON output covering all API groups. It is developed
in its own repository — see there for installation and usage.

## Examples

Runnable examples live in [`examples`](examples):

| Example | What it shows |
| --- | --- |
| `configuration` | Public controller information, no authentication |
| `overview` | Environments, shares and names of the account |
| `environment` | The enable/disable lifecycle |
| `share_lifecycle` | Creating, listing and deleting a share |

Build and run one with `zig build examples && ./zig-out/bin/configuration`.

## Testing

```bash
zig build test       # unit tests + integration suite against a mock controller
zig build examples   # the examples must compile
zig fmt --check .    # formatting
```

The integration tests run against an in-process mock of the controller —
no zrok instance is needed. The same suite runs on Linux, macOS and Windows
in [CI](.github/workflows/ci.yml) on every push.

## Roadmap

- **Data plane.** Like the official SDKs' bindings for Go/Python/Node, dialing and listening on shares requires the OpenZiti data plane. Zig has no OpenZiti bindings yet; a follow-up could link `libziti` over FFI. Until then this package covers the complete control plane: managing environments, shares, accesses, frontends and account resources.
- **Ecosystem packages.** A package registry entry once the API surface settles.

## License

Apache-2.0 — see [LICENSE](LICENSE).
