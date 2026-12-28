//! The enable/disable lifecycle of an environment.
//!
//! Requires `ZROK2_API_TOKEN` (and optionally `ZROK2_API_ENDPOINT`):
//!
//! ```bash
//! ZROK2_API_TOKEN=<token> zig build examples && ./zig-out/bin/environment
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

    stdout.print("enabling environment...\n", .{}) catch return error.WriteFailed;
    var enabled = client.environment().enable(allocator, .{
        .description = "zrok-zig-sdk example",
        .host = "zrok-zig",
    }) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    defer enabled.deinit();
    try stdout.print("enabled: {s}\n", .{enabled.value.identity});
    try stdout.print("cfg: {s}...\n", .{enabled.value.cfg[0..@min(enabled.value.cfg.len, 64)]});

    defer {
        client.environment().disable(allocator, enabled.value.identity) catch |err| {
            stdout.print("failed to disable: {s}\n", .{@errorName(err)}) catch {};
        };
    }
    try stdout.print("environment disabled\n", .{});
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
