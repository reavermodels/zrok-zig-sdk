//! Share API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const model = @import("../model.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Request to create a private access to a share (`POST /api/v2/access`).
pub const AccessRequest = struct {
    /// Ziti identity of the environment that accesses the share.
    envZId: []const u8,
    /// Token of the share to access.
    shareToken: []const u8,
    /// Local address the share is bound to, e.g. `127.0.0.1:9191`.
    bindAddress: []const u8,
    /// Optional description for the access.
    description: ?[]const u8 = null,
};

/// Response of a successful access creation.
pub const AccessResponse = struct {
    /// Token of the private frontend created for the access.
    frontendToken: []const u8 = "",
    /// Backend mode of the accessed share.
    backendMode: []const u8 = "",
};

/// Request to update an existing access (`PATCH /api/v2/access`).
pub const UpdateAccessRequest = struct {
    /// Token of the private frontend to update.
    frontendToken: []const u8,
    /// New bind address.
    bindAddress: ?[]const u8 = null,
    /// New description.
    description: ?[]const u8 = null,
};

/// Request to create a share (`POST /api/v2/share`).
///
/// Fields beyond the ones taken by [`ShareRequest.init`](ShareRequest) are
/// optional and left out of the request body unless set, with two exceptions
/// that the controller requires and that `init` therefore always sets:
/// `authScheme` (the official SDKs always send it; the controller rejects an
/// unknown or missing scheme with `error parsing auth scheme`) and
/// `permissionMode` (the official `zrok2` CLI defaults to `closed`, matching
/// the controller's own default).
pub const ShareRequest = struct {
    /// Ziti identity of the environment hosting the share.
    envZId: []const u8,
    /// Visibility of the share.
    shareMode: model.ShareMode,
    /// Names to register for the share.
    nameSelections: ?[]const model.NameSelection = null,
    /// Token of an existing private share to re-attach to.
    privateShareToken: ?[]const u8 = null,
    /// Backend handling the share.
    backendMode: model.BackendMode,
    /// Backend target: a URL for `proxy`, a path for `web`/`drive`, etc.
    target: []const u8,
    /// Authentication scheme: `none`, `basic` or `oauth`. Always sent; use
    /// `withBasicAuth` or `withOauth` to switch it away from `none` together
    /// with its credentials.
    authScheme: []const u8 = model.AUTH_SCHEME_NONE,
    /// Basic-auth users for the share.
    basicAuthUsers: ?[]const model.AuthUser = null,
    /// OAuth provider for the share, e.g. `google` or `github`.
    oauthProvider: ?[]const u8 = null,
    /// Email domains allowed by the OAuth check.
    oauthEmailDomains: ?[]const []const u8 = null,
    /// Interval the OAuth check refreshes at, e.g. `1h`.
    oauthRefreshInterval: ?[]const u8 = null,
    /// Access policy of the share. Always sent; the official `zrok2` CLI
    /// defaults to `closed` and opts in with `--open`.
    permissionMode: model.PermissionMode = .closed,
    /// Accounts allowed to access the share when the permission mode is closed.
    accessGrants: ?[]const []const u8 = null,

    /// Creates a share request with the mandatory fields, mirroring the
    /// official zrok tooling: `authScheme` defaults to `none` and
    /// `permissionMode` to `closed` (both are always sent; the controller
    /// rejects a missing auth scheme and the official CLI keeps closed
    /// shares unless `--open` is passed).
    pub fn init(
        env_zid: []const u8,
        share_mode: model.ShareMode,
        backend_mode: model.BackendMode,
        target: []const u8,
    ) ShareRequest {
        return .{
            .envZId = env_zid,
            .shareMode = share_mode,
            .backendMode = backend_mode,
            .target = target,
        };
    }

    /// Protects the share with HTTP basic auth, mirroring the official SDKs:
    /// sets `authScheme` to `basic` and the given users.
    pub fn withBasicAuth(self: ShareRequest, users: []const model.AuthUser) ShareRequest {
        var out = self;
        out.authScheme = model.AUTH_SCHEME_BASIC;
        out.basicAuthUsers = users;
        return out;
    }

    /// Protects the share with OAuth, mirroring the official SDKs: sets
    /// `authScheme` to `oauth` and the given provider (e.g. `github` or
    /// `google`), optional email domain patterns and refresh interval.
    pub fn withOauth(
        self: ShareRequest,
        provider: []const u8,
        email_domains: ?[]const []const u8,
        refresh_interval: ?[]const u8,
    ) ShareRequest {
        var out = self;
        out.authScheme = model.AUTH_SCHEME_OAUTH;
        out.oauthProvider = provider;
        out.oauthEmailDomains = email_domains;
        out.oauthRefreshInterval = refresh_interval;
        return out;
    }

    /// Opens the share to any account, mirroring `zrok2 share --open`: sets
    /// `permissionMode` to `open`. Shares are `closed` by default.
    pub fn withOpenPermission(self: ShareRequest) ShareRequest {
        var out = self;
        out.permissionMode = .open;
        return out;
    }

    /// Restricts the share to the given accounts, mirroring
    /// `zrok2 share --closed --access-grant`: sets `permissionMode` to
    /// `closed` and the accounts in the access grants.
    pub fn withAccessGrants(self: ShareRequest, grants: []const []const u8) ShareRequest {
        var out = self;
        out.permissionMode = .closed;
        out.accessGrants = grants;
        return out;
    }
};

/// Response of a successful share creation.
pub const ShareResponse = struct {
    /// Public frontend endpoints the share is reachable at.
    frontendProxyEndpoints: []const []const u8 = &.{},
    /// Token of the created share.
    shareToken: []const u8 = "",
};

/// Request to update the access grants of a share (`PATCH /api/v2/share`).
pub const UpdateShareRequest = struct {
    /// Token of the share to update.
    shareToken: []const u8,
    /// Accounts to add to the access grants.
    addAccessGrants: ?[]const []const u8 = null,
    /// Accounts to remove from the access grants.
    removeAccessGrants: ?[]const []const u8 = null,
};

/// Request to register a share name (`POST /api/v2/share/name`).
pub const CreateShareNameRequest = struct {
    /// Token of the namespace to register the name in.
    namespaceToken: []const u8,
    /// The share name.
    name: []const u8,
};

/// Request to update a share name (`PATCH /api/v2/share/name`).
pub const UpdateShareNameRequest = struct {
    /// Token of the namespace the name belongs to.
    namespaceToken: []const u8,
    /// The share name.
    name: []const u8,
    /// `true` reserves the name, `false` releases it.
    reserved: bool,
};

/// Request to delete a share name (`DELETE /api/v2/share/name`).
pub const DeleteShareNameRequest = struct {
    /// Token of the namespace the name belongs to.
    namespaceToken: []const u8,
    /// The share name.
    name: []const u8,
};

/// A namespace a share name can be registered in
/// (item of `GET /api/v2/share/namespaces`).
pub const ShareNamespace = struct {
    /// Token of the namespace.
    namespaceToken: []const u8 = "",
    /// Name of the namespace.
    name: []const u8 = "",
    /// Description of the namespace.
    description: []const u8 = "",
};

/// Request to remove a private access (`DELETE /api/v2/unaccess`).
pub const UnaccessRequest = struct {
    /// Token of the private frontend to remove.
    frontendToken: []const u8,
    /// Ziti identity of the environment that owns the access.
    envZId: []const u8,
    /// Token of the accessed share.
    shareToken: []const u8,
};

/// Request to remove a share (`DELETE /api/v2/unshare`).
pub const UnshareRequest = struct {
    /// Ziti identity of the environment that owns the share.
    envZId: []const u8,
    /// Token of the share to remove.
    shareToken: []const u8,
};

/// Share operations: creating, updating and removing shares and private
/// accesses, plus named-share management.
///
/// Access these through [`ZrokClient.share`](../client.zig.ZrokClient).
pub const ShareApi = struct {
    client: *ZrokClient,

    /// Creates a private access to a share (`POST /api/v2/access`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the share is unknown.
    pub fn access(self: ShareApi, allocator: std.mem.Allocator, body: AccessRequest) ZrokError!std.json.Parsed(AccessResponse) {
        return self.client.send(AccessResponse, allocator, .POST, "access", body);
    }

    /// Updates the bind address or description of a private access
    /// (`PATCH /api/v2/access`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the access is unknown.
    pub fn updateAccess(self: ShareApi, allocator: std.mem.Allocator, body: UpdateAccessRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "access", body);
    }

    /// Creates a share (`POST /api/v2/share`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails, the environment is unknown or
    /// the controller rejects the share configuration.
    pub fn share(self: ShareApi, allocator: std.mem.Allocator, body: ShareRequest) ZrokError!std.json.Parsed(ShareResponse) {
        return self.client.send(ShareResponse, allocator, .POST, "share", body);
    }

    /// Updates the access grants of a share (`PATCH /api/v2/share`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the share is unknown.
    pub fn updateShare(self: ShareApi, allocator: std.mem.Allocator, body: UpdateShareRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "share", body);
    }

    /// Registers a share name in a namespace (`POST /api/v2/share/name`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace is unknown or the name is taken.
    pub fn createShareName(self: ShareApi, allocator: std.mem.Allocator, body: CreateShareNameRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "share/name", body);
    }

    /// Reserves or releases a share name (`PATCH /api/v2/share/name`).
    ///
    /// # Errors
    ///
    /// Returns an error if the name is unknown.
    pub fn updateShareName(self: ShareApi, allocator: std.mem.Allocator, body: UpdateShareNameRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "share/name", body);
    }

    /// Deletes a share name (`DELETE /api/v2/share/name`).
    ///
    /// # Errors
    ///
    /// Returns an error if the name is unknown or still attached to a share.
    pub fn deleteShareName(self: ShareApi, allocator: std.mem.Allocator, body: DeleteShareNameRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "share/name", body);
    }

    /// Lists all share names (`GET /api/v2/share/names`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listAllNames(self: ShareApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const model.Name) {
        return self.client.get([]const model.Name, allocator, "share/names");
    }

    /// Lists the share names of a namespace
    /// (`GET /api/v2/share/names/{namespaceToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace is unknown.
    pub fn listNamesForNamespace(self: ShareApi, allocator: std.mem.Allocator, namespace_token: []const u8) ZrokError!std.json.Parsed([]const model.Name) {
        const path = std.fmt.allocPrint(allocator, "share/names/{s}", .{namespace_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get([]const model.Name, allocator, path);
    }

    /// Lists the namespaces share names can be registered in
    /// (`GET /api/v2/share/namespaces`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listShareNamespaces(self: ShareApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const ShareNamespace) {
        return self.client.get([]const ShareNamespace, allocator, "share/namespaces");
    }

    /// Removes a private access (`DELETE /api/v2/unaccess`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the access is unknown.
    pub fn unaccess(self: ShareApi, allocator: std.mem.Allocator, body: UnaccessRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "unaccess", body);
    }

    /// Removes a share (`DELETE /api/v2/unshare`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the share is unknown.
    pub fn unshare(self: ShareApi, allocator: std.mem.Allocator, body: UnshareRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "unshare", body);
    }
};
