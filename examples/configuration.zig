//! Prints the public configuration of the controller; no authentication
//! required.
//!
//! ```bash
//! zig build examples && ./zig-out/bin/configuration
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

    var client = try zrok.ZrokClient.init(allocator, io, zrok.DEFAULT_ENDPOINT);
    defer client.deinit();

    var configuration = client.metadata().configuration(allocator) catch |err| {
        try printError(stdout, err, &client);
        std.process.exit(1);
    };
    defer configuration.deinit();

    try stdout.print("controller version: {s}\n", .{configuration.value.version});
    try stdout.print("invites open:        {}\n", .{configuration.value.invitesOpen});
    if (configuration.value.inviteTokenContact.len != 0) {
        try stdout.print("invite contact:      {s}\n", .{configuration.value.inviteTokenContact});
    }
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
