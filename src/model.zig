//! Shared model types used by several API groups.
//!
//! Field names match the JSON wire format of the zrok controller exactly
//! (quoted identifiers such as `envZId`), and every field carries a default so
//! tolerant decoding never fails on fields the controller omits.

/// Visibility of a share (`shareMode`).
pub const ShareMode = enum {
    /// Public shares are reachable through the public frontend of the service.
    public,
    /// Private shares require an explicit access to be reachable.
    private,

    pub fn string(self: ShareMode) []const u8 {
        return @tagName(self);
    }

    pub fn parse(value: []const u8) ?ShareMode {
        const enum_info = @typeInfo(ShareMode).@"enum";
        inline for (enum_info.field_names, enum_info.field_values) |name, tag_value| {
            if (std.mem.eql(u8, name, value)) return @fromBackingInt(@intCast(tag_value));
        }
        return null;
    }
};

/// Backend handling a share (`backendMode`).
pub const BackendMode = enum {
    /// Reverse proxy for HTTP(S) targets.
    proxy,
    /// Static web site served from a local directory.
    web,
    /// Raw TCP tunnel.
    tcpTunnel,
    /// Raw UDP tunnel.
    udpTunnel,
    /// Caddy data plane integration.
    caddy,
    /// WebDAV drive serving a local directory.
    drive,
    /// SOCKS proxy.
    socks,

    pub fn string(self: BackendMode) []const u8 {
        return @tagName(self);
    }

    pub fn parse(value: []const u8) ?BackendMode {
        const enum_info = @typeInfo(BackendMode).@"enum";
        inline for (enum_info.field_names, enum_info.field_values) |name, tag_value| {
            if (std.mem.eql(u8, name, value)) return @fromBackingInt(@intCast(tag_value));
        }
        return null;
    }
};

/// Access policy of a share (`permissionMode`).
pub const PermissionMode = enum {
    /// Anyone can access the share.
    open,
    /// Only accounts listed in the access grants can access the share.
    closed,

    pub fn string(self: PermissionMode) []const u8 {
        return @tagName(self);
    }

    pub fn parse(value: []const u8) ?PermissionMode {
        const enum_info = @typeInfo(PermissionMode).@"enum";
        inline for (enum_info.field_names, enum_info.field_values) |name, tag_value| {
            if (std.mem.eql(u8, name, value)) return @fromBackingInt(@intCast(tag_value));
        }
        return null;
    }
};

/// Authentication scheme a share can use (`authScheme`), mirroring the official
/// zrok SDKs. The controller requires a known scheme on every `POST /share`
/// (an empty value is rejected with `error parsing auth scheme`), so
/// [`ShareRequest.init`](api.share.ShareRequest) always sends `none`.
pub const AUTH_SCHEME_NONE: []const u8 = "none";
/// HTTP basic authentication (`authScheme: "basic"`).
pub const AUTH_SCHEME_BASIC: []const u8 = "basic";
/// OAuth authentication (`authScheme: "oauth"`).
pub const AUTH_SCHEME_OAUTH: []const u8 = "oauth";

/// A named share (`name`): a memorable address bound to a share token.
pub const Name = struct {
    /// Token of the namespace the name belongs to.
    namespaceToken: []const u8 = "",
    /// Name of the namespace.
    namespaceName: []const u8 = "",
    /// The share name.
    name: []const u8 = "",
    /// Token of the share the name is bound to.
    shareToken: []const u8 = "",
    /// Whether the name is reserved (kept when the share is released).
    reserved: bool = false,
    /// Creation time of the name, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
};

/// Selection of a share name within a namespace (`nameSelection`).
pub const NameSelection = struct {
    /// Token of the namespace to register the name in.
    namespaceToken: []const u8,
    /// The share name.
    name: []const u8,
};

/// Credentials of a basic-auth user of a share (`authUser`).
pub const AuthUser = struct {
    /// User name.
    username: []const u8,
    /// Password.
    password: []const u8,
};

/// One activity sample of a sparkline (`sparkDataSample`).
pub const SparkDataSample = struct {
    /// Bytes received in the sample period.
    rx: f64 = 0,
    /// Bytes transmitted in the sample period.
    tx: f64 = 0,
};

/// Activity sparkline data (`sparkData`).
pub const SparkData = []const SparkDataSample;

/// An environment enabled for an account (`environment`).
pub const Environment = struct {
    /// Description given when the environment was enabled.
    description: []const u8 = "",
    /// Host name reported when the environment was enabled.
    host: []const u8 = "",
    /// Address the environment connects from.
    address: []const u8 = "",
    /// Ziti identity of the environment (the `envZId` used by other calls).
    zId: []const u8 = "",
    /// Whether a remote agent is enrolled for the environment.
    remoteAgent: bool = false,
    /// Recent activity of the environment.
    activity: SparkData = &.{},
    /// Whether the environment is currently limited by a limit class.
    limited: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// A private frontend bound to a share (`frontend`).
pub const Frontend = struct {
    /// Numeric identifier of the frontend.
    id: i64 = 0,
    /// Token of the frontend.
    frontendToken: []const u8 = "",
    /// Token of the accessed share.
    shareToken: []const u8 = "",
    /// Backend mode of the accessed share.
    backendMode: []const u8 = "",
    /// Local address the share is bound to.
    bindAddress: []const u8 = "",
    /// Description of the access.
    description: []const u8 = "",
    /// Ziti identity of the environment owning the frontend.
    zId: []const u8 = "",
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// A share with full details (`share`).
pub const Share = struct {
    /// Token of the share.
    shareToken: []const u8 = "",
    /// Ziti identity of the share.
    zId: []const u8 = "",
    /// Ziti identity of the environment owning the share.
    envZId: []const u8 = "",
    /// Share mode (`public` or `private`).
    shareMode: []const u8 = "",
    /// Backend mode of the share.
    backendMode: []const u8 = "",
    /// Endpoints the share is reachable at.
    frontendEndpoints: []const []const u8 = &.{},
    /// Backend target of the share.
    target: []const u8 = "",
    /// Recent activity of the share.
    activity: SparkData = &.{},
    /// Whether the share is currently limited by a limit class.
    limited: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// An environment together with its frontends and shares
/// (`environmentAndResources`).
pub const EnvironmentAndResources = struct {
    /// The environment.
    environment: Environment = .{},
    /// Private frontends of the environment.
    frontends: []const Frontend = &.{},
    /// Shares of the environment.
    shares: []const Share = &.{},
};

/// Summary of an environment from a listing (`environmentSummary`).
pub const EnvironmentSummary = struct {
    /// Ziti identity of the environment.
    envZId: []const u8 = "",
    /// Description of the environment.
    description: []const u8 = "",
    /// Host name reported when the environment was enabled.
    host: []const u8 = "",
    /// Address the environment connects from.
    address: []const u8 = "",
    /// Whether a remote agent is enrolled for the environment.
    remoteAgent: bool = false,
    /// Number of active shares in the environment.
    shareCount: i64 = 0,
    /// Number of active accesses in the environment.
    accessCount: i64 = 0,
    /// Whether the environment is currently limited by a limit class.
    limited: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Summary of a share from a listing (`shareSummary`).
pub const ShareSummary = struct {
    /// Token of the share.
    shareToken: []const u8 = "",
    /// Ziti identity of the share.
    zId: []const u8 = "",
    /// Ziti identity of the environment owning the share.
    envZId: []const u8 = "",
    /// Share mode (`public` or `private`).
    shareMode: []const u8 = "",
    /// Backend mode of the share.
    backendMode: []const u8 = "",
    /// Endpoints the share is reachable at.
    frontendEndpoints: []const []const u8 = &.{},
    /// Backend target of the share.
    target: []const u8 = "",
    /// Whether the share is currently limited by a limit class.
    limited: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Summary of a private access from a listing (`accessSummary`).
pub const AccessSummary = struct {
    /// Numeric identifier of the access.
    id: i64 = 0,
    /// Token of the private frontend.
    frontendToken: []const u8 = "",
    /// Ziti identity of the environment owning the access.
    envZId: []const u8 = "",
    /// Token of the accessed share.
    shareToken: []const u8 = "",
    /// Backend mode of the accessed share.
    backendMode: []const u8 = "",
    /// Local address the share is bound to.
    bindAddress: []const u8 = "",
    /// Description of the access.
    description: []const u8 = "",
    /// Whether the access is currently limited by a limit class.
    limited: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Metrics of an account, environment or share (`metrics`).
pub const Metrics = struct {
    /// Scope the metrics were collected for (`account`, `environment`, `share`).
    scope: []const u8 = "",
    /// Identifier of the scoped resource.
    id: []const u8 = "",
    /// Duration of the metrics period, in seconds.
    period: f64 = 0,
    /// Samples of the metrics period.
    samples: []const MetricsSample = &.{},
};

/// One metrics sample (`metricsSample`).
pub const MetricsSample = struct {
    /// Bytes received in the sample period.
    rx: f64 = 0,
    /// Bytes transmitted in the sample period.
    tx: f64 = 0,
    /// Timestamp of the sample, in seconds since the Unix epoch.
    timestamp: f64 = 0,
};

const std = @import("std");

test "enums round-trip through their api values" {
    try std.testing.expectEqualStrings("private", ShareMode.private.string());
    try std.testing.expectEqualStrings("tcpTunnel", BackendMode.tcpTunnel.string());
    try std.testing.expectEqualStrings("closed", PermissionMode.closed.string());
    try std.testing.expectEqual(ShareMode.public, ShareMode.parse("public").?);
    try std.testing.expectEqual(BackendMode.udpTunnel, BackendMode.parse("udpTunnel").?);
    try std.testing.expect(BackendMode.parse("bogus") == null);
}
