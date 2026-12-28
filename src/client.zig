//! Client for the zrok controller REST API (`api/v2`).

const std = @import("std");
const Io = std.Io;
const jsonenc = @import("json.zig");
const errmod = @import("error.zig");
const api = @import("api/mod.zig");

pub const ZrokError = errmod.ZrokError;
pub const ApiError = errmod.ApiError;

/// MIME type consumed and produced by the zrok controller API.
pub const ZROK_MEDIA_TYPE: []const u8 = "application/zrok.v1+json";

/// Name of the HTTP header carrying the account API token.
pub const TOKEN_HEADER: []const u8 = "x-token";

/// Base path of the zrok v2 REST API.
pub const API_PATH: []const u8 = "/api/v2";

/// Default controller endpoint (the zrok.io service).
pub const DEFAULT_ENDPOINT: []const u8 = "https://api-v2.zrok.io";

/// Environment variable that overrides the controller endpoint.
pub const ENDPOINT_ENV: []const u8 = "ZROK2_API_ENDPOINT";

/// Deprecated alias of `ENDPOINT_ENV`, still honored for compatibility with
/// the official zrok tooling.
pub const ENDPOINT_ENV_LEGACY: []const u8 = "ZROK_API_ENDPOINT";

/// Environment variable holding the account API token used by
/// `initFromEnv`.
pub const TOKEN_ENV: []const u8 = "ZROK2_API_TOKEN";

/// Value of the `Accept` header sent with every request.
pub const ACCEPT: []const u8 = "application/json, application/zrok.v1+json";

/// Buffer reserved for the message of the last controller error.
const ErrorBufferSize: usize = 512;

/// Client for the zrok controller REST API (`api/v2`).
///
/// The client owns its HTTP connection pool and the normalized endpoint URL.
/// API operations are grouped into sub-clients, one per API group of the
/// controller, mirroring the official zrok SDKs:
///
/// * `account` — invitations, login, registration, password management
/// * `admin` — controller administration
/// * `agent` — remote agent operations
/// * `environment` — enable / disable environments
/// * `metadata` — configuration, overview, details, metrics
/// * `share` — shares, accesses and share names
///
/// Create the client once and pass it by pointer; the client embeds the HTTP
/// connection pool and must not be copied. The `Io` instance can be shared
/// with the rest of the application.
pub const ZrokClient = struct {
    /// Backing allocator used for the internals of the client.
    allocator: std.mem.Allocator,
    /// I/O interface used to open connections.
    io: Io,
    /// HTTP client with the connection pool.
    http: std.http.Client,
    /// Normalized API base URL, owned by the client.
    endpoint: []const u8,
    /// Account API token, owned by the client; empty when unset.
    token_storage: []const u8 = "",
    /// Details of the last controller rejection, set when returning `error.Api`.
    last_api_error: ApiError = .{},
    /// Backing buffer of `last_api_error.message`.
    error_message_buffer: [ErrorBufferSize]u8 = @splat(0),

    /// Creates a client for a controller endpoint such as
    /// `https://api-v2.zrok.io` or `http://localhost:18080`.
    ///
    /// The `API_PATH` suffix (`/api/v2`) is appended to the endpoint unless it
    /// is already present, so both a bare host and a fully qualified API URL
    /// are accepted. A custom path is treated as a mount prefix
    /// (`https://example.com/zrok` becomes `https://example.com/zrok/api/v2`).
    ///
    /// # Errors
    ///
    /// Returns `error.InvalidEndpoint` if the endpoint is not a valid URL.
    pub fn init(allocator: std.mem.Allocator, io: Io, endpoint: []const u8) ZrokError!ZrokClient {
        const normalized = try normalizeEndpointAlloc(allocator, endpoint);
        errdefer allocator.free(normalized);
        return .{
            .allocator = allocator,
            .io = io,
            .http = .{ .allocator = allocator, .io = io },
            .endpoint = normalized,
        };
    }

    /// Creates a client from the environment, mirroring the official zrok
    /// tooling: the controller endpoint is read from `ZROK2_API_ENDPOINT`
    /// (falling back to the deprecated `ZROK_API_ENDPOINT`), defaulting to the
    /// zrok.io service; the account token is read from `ZROK2_API_TOKEN` when
    /// set.
    ///
    /// # Errors
    ///
    /// Returns the same errors as `init`.
    pub fn initFromEnv(
        allocator: std.mem.Allocator,
        io: Io,
        env: *const std.process.Environ.Map,
    ) ZrokError!ZrokClient {
        const endpoint = env.get(ENDPOINT_ENV) orelse
            env.get(ENDPOINT_ENV_LEGACY) orelse
            DEFAULT_ENDPOINT;
        var client = try init(allocator, io, endpoint);
        errdefer client.deinit();
        if (env.get(TOKEN_ENV)) |env_token| {
            const trimmed = std.mem.trim(u8, env_token, " \t\r\n");
            if (trimmed.len != 0) client.setToken(trimmed) catch return error.OutOfMemory;
        }
        return client;
    }

    /// Releases the endpoint, the token and the HTTP connection pool.
    pub fn deinit(self: *ZrokClient) void {
        self.http.deinit();
        self.allocator.free(self.endpoint);
        if (self.token_storage.len != 0) self.allocator.free(self.token_storage);
        self.* = undefined;
    }

    /// Sets the account API token used to authenticate requests; the token is
    /// copied into memory owned by the client.
    ///
    /// # Errors
    ///
    /// Returns `error.OutOfMemory`.
    pub fn setToken(self: *ZrokClient, new_token: []const u8) error{OutOfMemory}!void {
        const owned = try self.allocator.dupe(u8, new_token);
        if (self.token_storage.len != 0) self.allocator.free(self.token_storage);
        self.token_storage = owned;
    }

    /// Returns the account API token, when one is configured.
    pub fn token(self: *const ZrokClient) ?[]const u8 {
        return if (self.token_storage.len != 0) self.token_storage else null;
    }

    /// Returns the fully qualified API base URL every request is sent to.
    pub fn endpointUrl(self: *const ZrokClient) []const u8 {
        return self.endpoint;
    }

    /// Returns the details of the last controller rejection; meaningful right
    /// after an operation returned `error.Api`. The message points into a
    /// buffer owned by the client and is overwritten by the next call.
    pub fn lastApiError(self: *const ZrokClient) ApiError {
        return self.last_api_error;
    }

    /// Account API operations (`/changePassword`, `/invite`, `/login`, ...).
    pub fn account(self: *ZrokClient) api.AccountApi {
        return .{ .client = self };
    }

    /// Admin API operations (`/account`, `/frontend`, `/namespace`, ...).
    pub fn admin(self: *ZrokClient) api.AdminApi {
        return .{ .client = self };
    }

    /// Agent API operations (`/agent/share`, `/agent/access`, ...).
    pub fn agent(self: *ZrokClient) api.AgentApi {
        return .{ .client = self };
    }

    /// Environment API operations (`/enable`, `/disable`).
    pub fn environment(self: *ZrokClient) api.EnvironmentApi {
        return .{ .client = self };
    }

    /// Metadata API operations (`/configuration`, `/overview`, ...).
    pub fn metadata(self: *ZrokClient) api.MetadataApi {
        return .{ .client = self };
    }

    /// Share API operations (`/share`, `/access`, `/unshare`, ...).
    pub fn share(self: *ZrokClient) api.ShareApi {
        return .{ .client = self };
    }

    // ------------------------------------------------------------------
    // plumbing used by the API groups
    // ------------------------------------------------------------------

    /// A raw controller response: the HTTP status and the body, allocated
    /// with the allocator passed to the request. The body is freed by
    /// `decodeInto` and `ensureOk`.
    pub const RawResponse = struct {
        status: u16,
        body: []const u8,
    };

    /// Sends a request and collects the raw response. A non-null `req_body`
    /// is sent with the zrok media type.
    pub fn requestRaw(
        self: *ZrokClient,
        allocator: std.mem.Allocator,
        method: std.http.Method,
        path: []const u8,
        query: []const u8,
        req_body: ?[]const u8,
    ) ZrokError!RawResponse {
        const url = std.fmt.allocPrint(allocator, "{s}{s}{s}", .{ self.endpoint, path, query }) catch
            return error.OutOfMemory;
        defer allocator.free(url);

        var headers: [2]std.http.Header = undefined;
        var nheaders: usize = 0;
        headers[nheaders] = .{ .name = "accept", .value = ACCEPT };
        nheaders += 1;
        if (self.token_storage.len != 0) {
            headers[nheaders] = .{ .name = TOKEN_HEADER, .value = self.token_storage };
            nheaders += 1;
        }

        var body: Io.Writer.Allocating = .init(allocator);
        defer body.deinit();

        const result = self.http.fetch(.{
            .location = .{ .url = url },
            .method = method,
            .payload = req_body,
            .extra_headers = headers[0..nheaders],
            .headers = if (req_body != null)
                .{ .content_type = .{ .override = ZROK_MEDIA_TYPE } }
            else
                .{},
            .response_writer = &body.writer,
        }) catch return error.Http;

        return .{
            .status = @backingInt(result.status),
            .body = allocator.dupe(u8, body.written()) catch return error.OutOfMemory,
        };
    }

    /// Decodes a raw response into the expected type, or records the
    /// controller error detail when the status is not a success.
    ///
    /// The returned `std.json.Parsed(T)` owns the decoded value; call
    /// `deinit()` on it to release it.
    pub fn decodeInto(
        self: *ZrokClient,
        comptime T: type,
        allocator: std.mem.Allocator,
        resp: RawResponse,
    ) ZrokError!std.json.Parsed(T) {
        defer allocator.free(resp.body);
        if (!isSuccess(resp.status)) {
            self.recordApiError(resp.body, resp.status);
            return error.Api;
        }
        if (resp.body.len == 0) return error.EmptyResponse;
        return std.json.parseFromSlice(T, allocator, resp.body, .{
            .ignore_unknown_fields = true,
            .allocate = .alloc_always,
        }) catch error.Decode;
    }

    /// Checks a raw response of an operation that has no response body.
    pub fn ensureOk(
        self: *ZrokClient,
        allocator: std.mem.Allocator,
        resp: RawResponse,
    ) ZrokError!void {
        defer allocator.free(resp.body);
        if (!isSuccess(resp.status)) {
            self.recordApiError(resp.body, resp.status);
            return error.Api;
        }
    }

    /// Sends a request with a typed body and decodes the typed response.
    pub fn send(
        self: *ZrokClient,
        comptime T: type,
        allocator: std.mem.Allocator,
        method: std.http.Method,
        path: []const u8,
        req_body: anytype,
    ) ZrokError!std.json.Parsed(T) {
        const payload = jsonenc.bodyAlloc(allocator, req_body) catch return error.OutOfMemory;
        defer allocator.free(payload);
        const resp = try self.requestRaw(allocator, method, path, "", payload);
        return self.decodeInto(T, allocator, resp);
    }

    /// Sends a request with a typed body and discards the response body.
    pub fn sendEmpty(
        self: *ZrokClient,
        allocator: std.mem.Allocator,
        method: std.http.Method,
        path: []const u8,
        req_body: anytype,
    ) ZrokError!void {
        const payload = jsonenc.bodyAlloc(allocator, req_body) catch return error.OutOfMemory;
        defer allocator.free(payload);
        const resp = try self.requestRaw(allocator, method, path, "", payload);
        return self.ensureOk(allocator, resp);
    }

    /// Sends a GET without query parameters and decodes the typed response.
    pub fn get(
        self: *ZrokClient,
        comptime T: type,
        allocator: std.mem.Allocator,
        path: []const u8,
    ) ZrokError!std.json.Parsed(T) {
        const resp = try self.requestRaw(allocator, .GET, path, "", null);
        return self.decodeInto(T, allocator, resp);
    }

    /// Sends a GET with a pre-built query string and decodes the typed response.
    pub fn getQuery(
        self: *ZrokClient,
        comptime T: type,
        allocator: std.mem.Allocator,
        path: []const u8,
        query: []const u8,
    ) ZrokError!std.json.Parsed(T) {
        const resp = try self.requestRaw(allocator, .GET, path, query, null);
        return self.decodeInto(T, allocator, resp);
    }

    /// Fills `last_api_error` with the details of an error response body.
    ///
    /// The controller usually reports errors as `{"code":401,"message":"..."}`,
    /// but a few paths return plain strings or `{"error":"..."}` objects, so
    /// every shape is understood.
    fn recordApiError(self: *ZrokClient, body: []const u8, status: u16) void {
        const dest = self.error_message_buffer[0..];
        var code: ?i64 = null;

        const ErrorBody = struct {
            code: ?i64 = null,
            message: ?[]const u8 = null,
            @"error": ?[]const u8 = null,
        };
        const parsed = std.json.parseFromSlice(ErrorBody, self.allocator, body, .{
            .ignore_unknown_fields = true,
            .allocate = .alloc_if_needed,
        }) catch {
            const trimmed = std.mem.trim(u8, body, " \t\r\n");
            if (trimmed.len == 0) {
                copyMessage(dest, "no error details returned by the controller");
            } else if (trimmed.len >= 2 and trimmed[0] == '"' and trimmed[trimmed.len - 1] == '"') {
                copyMessage(dest, trimmed[1 .. trimmed.len - 1]);
            } else {
                copyMessage(dest, trimmed);
            }
            self.last_api_error = .{
                .status = status,
                .code = null,
                .message = errorMessageSlice(&self.error_message_buffer),
            };
            return;
        };
        defer parsed.deinit();
        if (parsed.value.message orelse parsed.value.@"error") |message| {
            copyMessage(dest, message);
            code = parsed.value.code;
        } else {
            copyMessage(dest, std.mem.trim(u8, body, " \t\r\n"));
        }
        self.last_api_error = .{
            .status = status,
            .code = code,
            .message = errorMessageSlice(&self.error_message_buffer),
        };
    }

    fn copyMessage(dest: []u8, message: []const u8) void {
        const n = @min(dest.len - 1, message.len);
        @memcpy(dest[0..n], message[0..n]);
        dest[n] = 0;
    }

    /// Fills `lastApiError` from a raw error body; exposed for tests and
    /// tooling that want to inspect the error mapping without a controller.
    pub fn recordApiErrorForTests(self: *ZrokClient, body: []const u8, status: u16) void {
        self.recordApiError(body, status);
    }
};

/// Returns whether the HTTP status is a 2xx success.
fn isSuccess(status: u16) bool {
    return status >= 200 and status <= 299;
}

/// Returns the slice of the message stored in a client's error buffer.
///
/// The buffer is NUL terminated so the full message survives truncation
/// diagnostics; this helper trims the padding zeros.
pub fn errorMessageSlice(buffer: []const u8) []const u8 {
    return std.mem.sliceTo(buffer, 0);
}

/// Normalizes a controller endpoint into an API base URL.
///
/// * `https://api-v2.zrok.io` -> `https://api-v2.zrok.io/api/v2/`
/// * `https://example.com/prefix` -> `https://example.com/prefix/api/v2/`
/// * `http://localhost:18080/api/v2` -> `http://localhost:18080/api/v2/`
///
/// # Errors
///
/// Returns `error.InvalidEndpoint` when the URL cannot be parsed, the scheme is
/// not `http`/`https` or the host is missing, and `error.OutOfMemory` when
/// allocation fails.
pub fn normalizeEndpointAlloc(allocator: std.mem.Allocator, endpoint: []const u8) ZrokError![]const u8 {
    var trimmed = std.mem.trim(u8, endpoint, " \t\r\n");
    while (trimmed.len != 0 and trimmed[trimmed.len - 1] == '/') {
        trimmed = trimmed[0 .. trimmed.len - 1];
    }
    if (trimmed.len == 0) return error.InvalidEndpoint;

    // Valida el URL completo (esquema y host) sin conservar el parseo.
    const uri = std.Uri.parse(trimmed) catch return error.InvalidEndpoint;
    if (!std.ascii.eqlIgnoreCase(uri.scheme, "http") and !std.ascii.eqlIgnoreCase(uri.scheme, "https")) {
        return error.InvalidEndpoint;
    }
    if (uri.host == null) return error.InvalidEndpoint;

    // Separa el prefijo (esquema://host[:port]) de la ruta.
    const scheme_end = (std.mem.indexOf(u8, trimmed, "://") orelse return error.InvalidEndpoint) + 3;
    var path_start = std.mem.indexOfScalarPos(u8, trimmed, scheme_end, '/') orelse trimmed.len;
    // Un puerto no se debe confundir con una ruta.
    if (std.mem.indexOfScalarPos(u8, trimmed, scheme_end, '?')) |q| path_start = @min(path_start, q);

    var path = trimmed[@min(path_start, trimmed.len)..];
    if (std.mem.indexOfScalar(u8, path, '?')) |q| path = path[0..q];
    while (path.len != 0 and path[path.len - 1] == '/') {
        path = path[0 .. path.len - 1];
    }

    if (path.len == 0 or std.ascii.eqlIgnoreCase(path, API_PATH)) {
        return std.fmt.allocPrint(allocator, "{s}/api/v2/", .{trimmed}) catch error.OutOfMemory;
    }
    if (std.ascii.endsWithIgnoreCase(path, API_PATH)) {
        return std.fmt.allocPrint(allocator, "{s}/{s}/", .{ trimmed, path }) catch error.OutOfMemory;
    }
    return std.fmt.allocPrint(allocator, "{s}/{s}/api/v2/", .{ trimmed, path }) catch error.OutOfMemory;
}

test "normalizeEndpoint produces api base urls" {
    const allocator = std.testing.allocator;
    const cases = [_][2][]const u8{
        .{ "https://api-v2.zrok.io", "https://api-v2.zrok.io/api/v2/" },
        .{ "https://api-v2.zrok.io/", "https://api-v2.zrok.io/api/v2/" },
        .{ "https://api-v2.zrok.io/api/v2", "https://api-v2.zrok.io/api/v2/" },
        .{ "https://api-v2.zrok.io/api/v2/", "https://api-v2.zrok.io/api/v2/" },
        .{ "http://localhost:18080", "http://localhost:18080/api/v2/" },
        .{ "https://example.com/prefix", "https://example.com/prefix/api/v2/" },
    };
    for (cases) |case| {
        const normalized = try normalizeEndpointAlloc(allocator, case[0]);
        defer allocator.free(normalized);
        try std.testing.expectEqualStrings(case[1], normalized);
    }
    try std.testing.expectError(error.InvalidEndpoint, normalizeEndpointAlloc(allocator, "not a url"));
    try std.testing.expectError(error.InvalidEndpoint, normalizeEndpointAlloc(allocator, "ftp://example.com"));
    try std.testing.expectError(error.InvalidEndpoint, normalizeEndpointAlloc(allocator, ""));
}
