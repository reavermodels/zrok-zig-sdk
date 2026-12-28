//! Prints the environments, shares and names of the account.
//!
//! Requires `ZROK2_API_TOKEN` (and optionally `ZROK2_API_ENDPOINT`):
//!
//! ```bash
//! ZROK2_API_TOKEN=<token> zig build examples && ./zig-out/bin/overview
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

    var overview = client.metadata().overview(allocator) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    defer overview.deinit();

    try stdout.print("account limited: {}\n", .{overview.value.accountLimited});
    try stdout.print("environments: {d}\n", .{overview.value.environments.len});
    for (overview.value.environments) |env| {
        try stdout.print("  {s} ({s})\n", .{
            env.environment.zId,
            env.environment.description,
        });
        for (env.shares) |share| {
            try stdout.print("    share {s} ({s}/{s})\n", .{
                share.shareToken,
                share.shareMode,
                share.backendMode,
            });
        }
        for (env.frontends) |frontend| {
            try stdout.print("    access {s} -> {s}\n", .{
                frontend.shareToken,
                frontend.bindAddress,
            });
        }
    }
    try stdout.print("namespaces: {d}\n", .{overview.value.namespaces.len});
    try stdout.print("names: {d}\n", .{overview.value.names.len});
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
