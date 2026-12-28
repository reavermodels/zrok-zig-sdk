//! JSON encoding of request bodies.
//!
//! The zrok controller expects optional fields to be omitted from request
//! bodies (matching the official SDKs), so this encoder skips `null` struct
//! fields instead of writing them. Everything else is delegated to
//! `std.json.Stringify`.

/// Incremental builder of a URL query string, skipping null parameters.
///
/// The query string starts with `?` once the first pair is added; the builder
/// serializes to an empty string when no pair was added.
pub const QueryBuilder = struct {
    buf: std.ArrayList(u8) = .empty,
    allocator: std.mem.Allocator,
    started: bool = false,

    pub fn init(allocator: std.mem.Allocator) QueryBuilder {
        return .{ .allocator = allocator };
    }

    pub fn deinit(self: *QueryBuilder) void {
        self.buf.deinit(self.allocator);
    }

    /// Adds one `name=value` pair; `value` is formatted with `{}` and
    /// percent-encoded.
    pub fn add(self: *QueryBuilder, name: []const u8, value: anytype) !void {
        if (self.started) {
            try self.buf.append(self.allocator, '&');
        } else {
            try self.buf.append(self.allocator, '?');
            self.started = true;
        }
        try appendQueryPair(&self.buf, self.allocator, name, value);
    }

    /// Adds every field of a parameter struct; null fields are skipped.
    pub fn addParams(self: *QueryBuilder, params: anytype) !void {
        const T = @TypeOf(params);
        const info = switch (@typeInfo(T)) {
            .@"struct" => |i| i,
            else => @compileError("addParams expects a struct, got " ++ @typeName(T)),
        };
        inline for (info.field_names, info.field_types) |name, FieldType| {
            const value = @field(params, name);
            switch (@typeInfo(FieldType)) {
                .optional => if (value) |payload| try self.add(name, payload),
                else => try self.add(name, value),
            }
        }
    }

    /// Returns the accumulated query string, empty when no pair was added.
    pub fn finish(self: *const QueryBuilder) []const u8 {
        return self.buf.items;
    }
};

const std = @import("std");
const Io = std.Io;

/// Writes `value` as minified JSON, skipping `null` struct fields.
pub fn writeBody(writer: *Io.Writer, value: anytype) Io.Writer.Error!void {
    const T = @TypeOf(value);
    switch (@typeInfo(T)) {
        .@"struct" => |info| {
            try writer.writeByte('{');
            var first = true;
            inline for (info.field_names, info.field_types) |name, FieldType| {
                const field_value = @field(value, name);
                const skip_field = switch (@typeInfo(FieldType)) {
                    .optional => field_value == null,
                    else => false,
                };
                if (!skip_field) {
                    if (!first) try writer.writeByte(',');
                    first = false;
                    try std.json.Stringify.value(name, .{}, writer);
                    try writer.writeByte(':');
                    try writeBody(writer, field_value);
                }
            }
            try writer.writeByte('}');
        },
        .optional => {
            if (value) |payload| {
                try writeBody(writer, payload);
            } else {
                try writer.writeAll("null");
            }
        },
        else => try std.json.Stringify.value(value, .{}, writer),
    }
}

/// Serializes `value` into a freshly allocated buffer owned by the caller.
pub fn bodyAlloc(allocator: std.mem.Allocator, value: anytype) error{OutOfMemory}![]u8 {
    var aw: Io.Writer.Allocating = .init(allocator);
    defer aw.deinit();
    writeBody(&aw.writer, value) catch return error.OutOfMemory;
    return allocator.dupe(u8, aw.written());
}

/// Percent-encodes `value` and appends it as a query parameter.
///
/// Values are formatted with `{}` first; the unreserved characters of
/// RFC 3986 are written verbatim and everything else is percent-encoded.
pub fn appendQueryPair(list: *std.ArrayList(u8), allocator: std.mem.Allocator, name: []const u8, value: anytype) !void {
    var value_buf: [256]u8 = undefined;
    const V = @TypeOf(value);
    const formatted: []const u8 = switch (@typeInfo(V)) {
        .pointer => |p| if (p.size == .slice) value else std.fmt.bufPrint(&value_buf, "{}", .{value}) catch "",
        else => std.fmt.bufPrint(&value_buf, "{}", .{value}) catch "",
    };
    try appendEncoded(list, allocator, name);
    try list.append(allocator, '=');
    try appendEncoded(list, allocator, formatted);
}

fn appendEncoded(list: *std.ArrayList(u8), allocator: std.mem.Allocator, s: []const u8) !void {
    for (s) |c| {
        const safe = std.ascii.isAlphanumeric(c) or switch (c) {
            '-', '_', '.', '~' => true,
            else => false,
        };
        if (safe) {
            try list.append(allocator, c);
        } else {
            var encoded: [3]u8 = .{ '%', 0, 0 };
            _ = std.fmt.bufPrint(encoded[1..], "{X:0>2}", .{c}) catch unreachable;
            try list.appendSlice(allocator, &encoded);
        }
    }
}

test "writeBody skips null fields and keeps names" {
    const model = @import("model.zig");
    const Child = struct { count: i64, label: []const u8 };
    const Req = struct {
        envZId: []const u8,
        nameSelections: ?[]const model.NameSelection = null,
        basicAuthUsers: ?[]const model.AuthUser = null,
        authScheme: []const u8 = "none",
        permissionMode: model.PermissionMode = .closed,
        count: i64 = 0,
        nested: Child = .{ .count = 2, .label = "x" },
    };

    const req = Req{
        .envZId = "zid-1234",
        .count = 7,
        .nameSelections = &.{.{ .namespaceToken = "ns", .name = "demo" }},
    };

    var aw: Io.Writer.Allocating = .init(std.testing.allocator);
    defer aw.deinit();
    try writeBody(&aw.writer, req);
    const out = aw.written();
    try std.testing.expect(std.mem.indexOf(u8, out, "\"envZId\":\"zid-1234\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"authScheme\":\"none\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"permissionMode\":\"closed\"") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"nameSelections\":[") != null);
    try std.testing.expect(std.mem.indexOf(u8, out, "basicAuthUsers") == null);
    try std.testing.expect(std.mem.indexOf(u8, out, "\"count\":7") != null);
}

test "writeBody serializes empty structs to {}" {
    const Empty = struct { description: ?[]const u8 = null, host: ?[]const u8 = null };
    var aw: Io.Writer.Allocating = .init(std.testing.allocator);
    defer aw.deinit();
    try writeBody(&aw.writer, Empty{});
    try std.testing.expectEqualStrings("{}", aw.written());
}

test "QueryBuilder skips null params and percent-encodes" {
    const Params = struct {
        envZId: ?[]const u8 = null,
        shareMode: ?[]const u8 = null,
        activityDuration: ?[]const u8 = null,
        limit: ?i64 = null,
    };
    var qb = QueryBuilder.init(std.testing.allocator);
    defer qb.deinit();
    try qb.addParams(Params{ .envZId = "zid-1", .shareMode = "public", .activityDuration = "24h", .limit = 5 });
    const query = qb.finish();
    try std.testing.expectEqualStrings("?envZId=zid-1&shareMode=public&activityDuration=24h&limit=5", query);

    var qb2 = QueryBuilder.init(std.testing.allocator);
    defer qb2.deinit();
    try qb2.addParams(Params{});
    try std.testing.expectEqualStrings("", qb2.finish());
}
