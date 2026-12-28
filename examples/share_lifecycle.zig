//! Creates a public share of a local HTTP service, lists it and deletes it.
//!
//! The control plane registers the share, but the data plane (the OpenZiti
//! overlay that actually proxies traffic) is out of scope of the SDK for now,
//! so the share backend is not served: this example demonstrates the share
//! lifecycle only.
//!
//! Requires `ZROK2_API_TOKEN` (and optionally `ZROK2_API_ENDPOINT`):
//!
//! ```bash
//! ZROK2_API_TOKEN=<token> ZROK2_ENV_ZID=<zid> \
//!   zig build examples && ./zig-out/bin/share_lifecycle
//! ```

const std = @import("std");
const zrok = @import("zrok");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();
    const io = init.io;

    var stdout_buffer: [4096]u8 = undefined;
    var stdout_file: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout = &stdout_file.interface;
    defer stdout.flush() catch {};

    var client = try zrok.ZrokClient.initFromEnv(allocator, io, init.environ_map);
    defer client.deinit();

    if (client.token() == null) {
        try stdout.print("set ZROK2_API_TOKEN to the account token first\n", .{});
        std.process.exit(1);
    }

    // Environments need to exist first; enable one with the `environment`
    // example and set its ziti identity here.
    const env_zid = init.environ_map.get("ZROK2_ENV_ZID") orelse {
        try stdout.print("set ZROK2_ENV_ZID to the ziti identity of an enabled environment\n", .{});
        std.process.exit(1);
    };

    try stdout.print("creating share...\n", .{});
    var share = client.share().share(allocator, zrok.ShareRequest.init(
        env_zid,
        .public,
        .proxy,
        "http://localhost:8080",
    )) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    defer share.deinit();
    try stdout.print("created share: {s}\n", .{share.value.shareToken});
    for (share.value.frontendProxyEndpoints) |endpoint| {
        try stdout.print("endpoint: {s}\n", .{endpoint});
    }

    var list = client.metadata().listShares(allocator, .{
        .envZId = env_zid,
    }) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    defer list.deinit();
    try stdout.print("shares in environment: {d}\n", .{list.value.shares.len});

    client.share().unshare(allocator, .{
        .envZId = env_zid,
        .shareToken = share.value.shareToken,
    }) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    try stdout.print("deleted share: {s}\n", .{share.value.shareToken});
}

fn printError(stdout: *Io.Writer, err: zrok.ZrokError, client: *const zrok.ZrokClient) !void {
    switch (err) {
        error.Api => {
            const detail = client.lastApiError();
            try stdout.print("zrok api error ({d}): {s}\n", .{ detail.status, detail.message });
        },
        else => try stdout.print("{s}\n", .{@errorName(err)}),
    }
}
