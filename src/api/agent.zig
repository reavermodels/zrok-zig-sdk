//! Agent API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const model = @import("../model.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Remote access request executed by the environment agent
/// (`POST /api/v2/agent/access`).
pub const RemoteAccessRequest = struct {
    /// Ziti identity of the environment whose agent creates the access.
    envZId: []const u8,
    /// Token of the share to access.
    token: ?[]const u8 = null,
    /// Local address the share is bound to.
    bindAddress: ?[]const u8 = null,
    /// Whether to pick the bind address and port automatically.
    autoMode: ?bool = null,
    /// Address prefix used in auto mode.
    autoAddress: ?[]const u8 = null,
    /// First port of the auto mode port range.
    autoStartPort: ?i64 = null,
    /// Last port of the auto mode port range.
    autoEndPort: ?i64 = null,
    /// Response headers injected by the agent.
    responseHeaders: ?[]const []const u8 = null,
};

/// Response of a successful remote access creation.
pub const RemoteAccessResponse = struct {
    /// Token of the private frontend created for the access.
    frontendToken: []const u8 = "",
};

/// Enrollment request (`POST /api/v2/agent/enroll`).
pub const EnrollRequest = struct {
    /// Ziti identity of the environment to enroll.
    envZId: []const u8,
};

/// Response of a successful agent enrollment.
pub const EnrollResponse = struct {
    /// Agent token of the environment.
    token: []const u8 = "",
};

/// Ping request (`POST /api/v2/agent/ping`).
pub const PingRequest = struct {
    /// Ziti identity of the environment to ping.
    envZId: []const u8,
};

/// Response of a successful ping.
pub const PingResponse = struct {
    /// Version reported by the agent.
    version: []const u8 = "",
};

/// Remote share request executed by the environment agent
/// (`POST /api/v2/agent/share`).
pub const RemoteShareRequest = struct {
    /// Ziti identity of the environment whose agent creates the share.
    envZId: []const u8,
    /// Visibility of the share.
    shareMode: ?model.ShareMode = null,
    /// Token of the share, when re-attaching to an existing one.
    token: ?[]const u8 = null,
    /// Backend target of the share.
    target: ?[]const u8 = null,
    /// Basic-auth credentials in `user:password` form.
    basicAuth: ?[]const []const u8 = null,
    /// Names to register for the share.
    nameSelections: ?[]const model.NameSelection = null,
    /// Token of an existing private share to re-attach to.
    privateShareToken: ?[]const u8 = null,
    /// Backend handling the share.
    backendMode: ?model.BackendMode = null,
    /// Whether the agent skips TLS verification towards the backend.
    insecure: ?bool = null,
    /// OAuth provider for the share, e.g. `google` or `github`.
    oauthProvider: ?[]const u8 = null,
    /// Email domains allowed by the OAuth check.
    oauthEmailDomains: ?[]const []const u8 = null,
    /// Interval the OAuth check refreshes at, e.g. `1h`.
    oauthRefreshInterval: ?[]const u8 = null,
    /// Whether the share is an open share.
    open: ?bool = null,
    /// Accounts allowed to access the share.
    accessGrants: ?[]const []const u8 = null,
};

/// Response of a successful remote share creation.
pub const RemoteShareResponse = struct {
    /// Token of the share.
    token: []const u8 = "",
    /// Endpoints the share is reachable at.
    frontendEndpoints: []const []const u8 = &.{},
};

/// HTTP health check request for a remote share
/// (`POST /api/v2/agent/share/http-healthcheck`).
pub const ShareHttpHealthcheckRequest = struct {
    /// Ziti identity of the environment owning the share.
    envZId: []const u8,
    /// Token of the share to check.
    shareToken: []const u8,
    /// HTTP verb used by the check, e.g. `GET`.
    httpVerb: ?[]const u8 = null,
    /// Endpoint path checked on the share.
    endpoint: ?[]const u8 = null,
    /// Expected HTTP response status.
    expectedHttpResponse: ?f64 = null,
    /// Timeout of the check, in milliseconds.
    timeoutMs: ?f64 = null,
};

/// Response of a share HTTP health check.
pub const ShareHttpHealthcheckResponse = struct {
    /// Whether the check considered the share healthy.
    healthy: bool = false,
    /// Error details when the check failed.
    error_: []const u8 = "",
};

/// Remote status request (`POST /api/v2/agent/status`).
pub const RemoteStatusRequest = struct {
    /// Ziti identity of the environment to report the status of.
    envZId: []const u8,
};

/// Failure details of a remote share or access.
pub const RemoteStatusFailure = struct {
    /// Identifier of the failure.
    id: []const u8 = "",
    /// Number of consecutive failures.
    count: i64 = 0,
    /// Last error message.
    lastError: []const u8 = "",
    /// Next retry time, in RFC3339 format.
    nextRetry: []const u8 = "",
};

/// A share reported by the agent status.
pub const RemoteStatusShare = struct {
    /// Token of the share.
    token: []const u8 = "",
    /// Share mode (`public` or `private`).
    shareMode: []const u8 = "",
    /// Backend mode of the share.
    backendMode: []const u8 = "",
    /// Endpoints the share is reachable at.
    frontendEndpoints: []const []const u8 = &.{},
    /// Backend endpoint of the share.
    backendEndpoint: []const u8 = "",
    /// Whether the share is open.
    open: bool = false,
    /// Status of the share.
    status: []const u8 = "",
    /// Failure details, when the share is failing.
    failure: ?RemoteStatusFailure = null,
};

/// An access reported by the agent status.
pub const RemoteStatusAccess = struct {
    /// Token of the private frontend.
    frontendToken: []const u8 = "",
    /// Token of the accessed share.
    token: []const u8 = "",
    /// Local address the share is bound to.
    bindAddress: []const u8 = "",
    /// Response headers injected by the agent.
    responseHeaders: []const []const u8 = &.{},
    /// Status of the access.
    status: []const u8 = "",
    /// Failure details, when the access is failing.
    failure: ?RemoteStatusFailure = null,
};

/// Response of the agent status (`POST /api/v2/agent/status`).
pub const RemoteStatusResponse = struct {
    /// Shares managed by the agent.
    shares: []const RemoteStatusShare = &.{},
    /// Accesses managed by the agent.
    accesses: []const RemoteStatusAccess = &.{},
};

/// Remote unaccess request (`POST /api/v2/agent/unaccess`).
pub const RemoteUnaccessRequest = struct {
    /// Ziti identity of the environment owning the access.
    envZId: []const u8,
    /// Token of the private frontend to remove.
    frontendToken: []const u8,
};

/// Unenrollment request (`POST /api/v2/agent/unenroll`).
pub const UnenrollRequest = struct {
    /// Ziti identity of the environment to unenroll.
    envZId: []const u8,
};

/// Remote unshare request (`POST /api/v2/agent/unshare`).
pub const RemoteUnshareRequest = struct {
    /// Ziti identity of the environment owning the share.
    envZId: []const u8,
    /// Token of the share to remove.
    token: []const u8,
};

/// Remote agent operations: enrollment, ping, remote shares and accesses,
/// status and health checks executed by the agent of an environment.
///
/// The controller forwards these calls to the enrolled agent of the
/// environment; when the agent is unreachable the controller replies with
/// `502 Bad Gateway`, surfaced as `error.Api`.
///
/// Access these through [`ZrokClient.agent`](../client.zig.ZrokClient).
pub const AgentApi = struct {
    client: *ZrokClient,

    /// Creates a private access through the environment agent
    /// (`POST /api/v2/agent/access`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn remoteAccess(self: AgentApi, allocator: std.mem.Allocator, body: RemoteAccessRequest) ZrokError!std.json.Parsed(RemoteAccessResponse) {
        return self.client.send(RemoteAccessResponse, allocator, .POST, "agent/access", body);
    }

    /// Enrolls the environment agent (`POST /api/v2/agent/enroll`).
    ///
    /// # Errors
    ///
    /// Returns an error if the environment is already enrolled.
    pub fn enroll(self: AgentApi, allocator: std.mem.Allocator, env_zid: []const u8) ZrokError!std.json.Parsed(EnrollResponse) {
        return self.client.send(EnrollResponse, allocator, .POST, "agent/enroll", EnrollRequest{
            .envZId = env_zid,
        });
    }

    /// Pings the environment agent (`POST /api/v2/agent/ping`).
    ///
    /// # Errors
    ///
    /// Returns an error if the agent is unreachable.
    pub fn ping(self: AgentApi, allocator: std.mem.Allocator, env_zid: []const u8) ZrokError!std.json.Parsed(PingResponse) {
        return self.client.send(PingResponse, allocator, .POST, "agent/ping", PingRequest{
            .envZId = env_zid,
        });
    }

    /// Creates a share through the environment agent
    /// (`POST /api/v2/agent/share`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn remoteShare(self: AgentApi, allocator: std.mem.Allocator, body: RemoteShareRequest) ZrokError!std.json.Parsed(RemoteShareResponse) {
        return self.client.send(RemoteShareResponse, allocator, .POST, "agent/share", body);
    }

    /// Runs an HTTP health check against a remote share
    /// (`POST /api/v2/agent/share/http-healthcheck`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn shareHttpHealthcheck(self: AgentApi, allocator: std.mem.Allocator, body: ShareHttpHealthcheckRequest) ZrokError!std.json.Parsed(ShareHttpHealthcheckResponse) {
        return self.client.send(ShareHttpHealthcheckResponse, allocator, .POST, "agent/share/http-healthcheck", body);
    }

    /// Returns the shares and accesses managed by the environment agent
    /// (`POST /api/v2/agent/status`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn remoteStatus(self: AgentApi, allocator: std.mem.Allocator, env_zid: []const u8) ZrokError!std.json.Parsed(RemoteStatusResponse) {
        return self.client.send(RemoteStatusResponse, allocator, .POST, "agent/status", RemoteStatusRequest{
            .envZId = env_zid,
        });
    }

    /// Removes a private access through the environment agent
    /// (`POST /api/v2/agent/unaccess`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn remoteUnaccess(self: AgentApi, allocator: std.mem.Allocator, body: RemoteUnaccessRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "agent/unaccess", body);
    }

    /// Unenrolls the environment agent (`POST /api/v2/agent/unenroll`).
    ///
    /// # Errors
    ///
    /// Returns an error if the environment is not enrolled.
    pub fn unenroll(self: AgentApi, allocator: std.mem.Allocator, env_zid: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "agent/unenroll", UnenrollRequest{
            .envZId = env_zid,
        });
    }

    /// Removes a share through the environment agent
    /// (`POST /api/v2/agent/unshare`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the agent is unreachable.
    pub fn remoteUnshare(self: AgentApi, allocator: std.mem.Allocator, body: RemoteUnshareRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "agent/unshare", body);
    }
};
