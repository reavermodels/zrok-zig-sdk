//! Minimal in-process HTTP mock used by the test suite, mirroring what the
//! other zrok SDKs do with `httpmock`.
//!
//! The mock listens on a loopback port, records every raw request it
//! receives and replies with a canned response (`Connection: close`, so the
//! std HTTP client opens a fresh connection per request).

const std = @import("std");
const Io = std.Io;
const net = Io.net;

pub const MockServer = struct {
    server: net.Server,
    port: u16,
    io: Io,
    allocator: std.mem.Allocator,
    thread: ?std.Thread = null,
    requests: std.ArrayList([]const u8) = .empty,
    mutex: Io.Mutex = .init,
    done: std.atomic.Value(bool) = .init(false),
    response: []const u8,

    /// Starts a mock server on a loopback port replying with `response`.
    pub fn start(allocator: std.mem.Allocator, io: Io, response: []const u8) !*MockServer {
        var stack_marker: u8 = 0;
        var seed: u16 = @as(u16, @truncate(@intFromPtr(&stack_marker))) ^ 0x5a5a;
        var server: ?net.Server = null;
        var port: u16 = 0;
        var attempts: usize = 0;
        while (attempts < 64) : (attempts += 1) {
            seed +%= 7919;
            const candidate: u16 = 20000 + seed % 20000;
            const addr = try net.IpAddress.parseIp4("127.0.0.1", candidate);
            server = net.IpAddress.listen(&addr, io, .{ .reuse_address = true }) catch |err| switch (err) {
                error.AddressInUse => continue,
                else => return err,
            };
            port = candidate;
            break;
        }
        const s = server orelse return error.AddressInUse;

        const self = try allocator.create(MockServer);
        self.* = .{
            .server = s,
            .port = port,
            .io = io,
            .allocator = allocator,
            .response = response,
        };
        self.thread = try std.Thread.spawn(.{}, serve, .{self});
        return self;
    }

    fn serve(self: *MockServer) void {
        while (!self.done.load(.acquire)) {
            var stream = self.server.accept(self.io) catch return;
            while (!self.done.load(.acquire)) {
                var buf: [8192]u8 = undefined;
                var total: usize = 0;
                var complete = false;
                while (total < buf.len) {
                    var iovecs: [1][]u8 = .{buf[total..]};
                    const n = stream.read(self.io, &iovecs) catch break;
                    if (n == 0) break;
                    total += n;
                    if (std.mem.indexOf(u8, buf[0..total], "\r\n\r\n")) |hdr_end| {
                        var content_length: usize = 0;
                        var lines = std.mem.splitSequence(u8, buf[0..hdr_end], "\r\n");
                        while (lines.next()) |line| {
                            const cl = "content-length: ";
                            if (std.ascii.startsWithIgnoreCase(line, cl)) {
                                content_length = std.fmt.parseInt(usize, std.mem.trim(u8, line[cl.len..], " "), 10) catch 0;
                            }
                        }
                        if (total >= hdr_end + 4 + content_length) {
                            complete = true;
                            break;
                        }
                    }
                }
                if (!complete) break;
                {
                    self.mutex.lockUncancelable(self.io);
                    defer self.mutex.unlock(self.io);
                    const copy = self.allocator.dupe(u8, buf[0..total]) catch break;
                    self.requests.append(self.allocator, copy) catch break;
                }
                var wbuf: [8192]u8 = undefined;
                var w = net.Stream.Writer.init(stream, self.io, &wbuf);
                w.interface.writeAll(self.response) catch break;
                w.interface.flush() catch break;
            }
            stream.close(self.io);
        }
    }

    /// Stops the server, joins the worker thread and frees the recorded
    /// requests.
    pub fn stop(self: *MockServer) void {
        self.done.store(true, .release);
        const addr = net.IpAddress.parseIp4("127.0.0.1", self.port) catch unreachable;
        if (net.IpAddress.connect(&addr, self.io, .{ .mode = .stream })) |dummy| {
            dummy.close(self.io);
        } else |_| {}
        if (self.thread) |t| t.join();
        self.server.deinit(self.io);
        for (self.requests.items) |r| self.allocator.free(r);
        self.requests.deinit(self.allocator);
        self.allocator.destroy(self);
    }

    /// Returns the recorded requests, protected by the server mutex.
    pub fn recorded(self: *MockServer) []const []const u8 {
        self.mutex.lockUncancelable(self.io);
        defer self.mutex.unlock(self.io);
        return self.requests.items;
    }
};

/// Formats a canned HTTP response with a JSON body.
pub fn jsonResponse(
    allocator: std.mem.Allocator,
    status: []const u8,
    body: []const u8,
) error{OutOfMemory}![]u8 {
    return std.fmt.allocPrint(
        allocator,
        "HTTP/1.1 {s}\r\nContent-Type: application/zrok.v1+json\r\nContent-Length: {d}\r\nConnection: close\r\n\r\n{s}",
        .{ status, body.len, body },
    );
}

/// Asserts that a recorded request contains `expected`.
pub fn expectRequestContains(
    recorded: []const []const u8,
    index: usize,
    expected: []const u8,
) !void {
    if (index >= recorded.len) return error.TestUnexpectedResult;
    try std.testing.expect(
        std.mem.indexOf(u8, recorded[index], expected) != null,
    );
}

test "jsonResponse builds a valid response" {
    const resp = try jsonResponse(std.testing.allocator, "200 OK", "{\"a\":1}");
    defer std.testing.allocator.free(resp);
    try std.testing.expect(std.mem.startsWith(u8, resp, "HTTP/1.1 200 OK\r\n"));
    try std.testing.expect(std.mem.indexOf(u8, resp, "Content-Length: 7") != null);
    try std.testing.expect(std.mem.endsWith(u8, resp, "{\"a\":1}"));
}
