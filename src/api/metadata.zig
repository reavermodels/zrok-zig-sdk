//! Metadata API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const jsonenc = @import("../json.zig");
const model = @import("../model.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Public configuration of a zrok controller service.
///
/// Returned by `configuration`; fields the controller omits default to empty
/// values.
pub const Configuration = struct {
    /// Version reported by the controller, e.g. `v2.0.11 [d8e5316d]`.
    version: []const u8 = "",
    /// Link to the terms of use.
    touLink: []const u8 = "",
    /// Link used to create new accounts.
    newAccountLink: []const u8 = "",
    /// Whether the service accepts open invitations.
    invitesOpen: bool = false,
    /// Whether an invite token is required to create accounts.
    requiresInviteToken: bool = false,
    /// Contact address used to request invite tokens.
    inviteTokenContact: []const u8 = "",
};

/// Filters accepted by `GET /api/v2/environments` (`listEnvironments`).
///
/// All fields are optional; null filters are left out of the query string.
/// See the endpoint documentation for the accepted `shareCount` and
/// `accessCount` operators (e.g. `">0"`, `">=5"`) and the date format
/// (RFC3339).
pub const ListEnvironmentsParams = struct {
    /// Case-insensitive substring match on the description.
    description: ?[]const u8 = null,
    /// Case-insensitive substring match on the host.
    host: ?[]const u8 = null,
    /// Exact match on the address.
    address: ?[]const u8 = null,
    /// Whether a remote agent is enrolled.
    remoteAgent: ?bool = null,
    /// Whether the environment has active shares.
    hasShares: ?bool = null,
    /// Whether the environment has active accesses.
    hasAccesses: ?bool = null,
    /// Whether the environment has activity within `activityDuration`.
    hasActivity: ?bool = null,
    /// Inverse of `hasActivity`: environments without recent activity.
    idle: ?bool = null,
    /// Share count filter with operator, e.g. `">0"`.
    shareCount: ?[]const u8 = null,
    /// Access count filter with operator, e.g. `">=5"`.
    accessCount: ?[]const u8 = null,
    /// Created at or after this RFC3339 datetime (inclusive).
    createdAfter: ?[]const u8 = null,
    /// Created at or before this RFC3339 datetime (inclusive).
    createdBefore: ?[]const u8 = null,
    /// Updated at or after this RFC3339 datetime (inclusive).
    updatedAfter: ?[]const u8 = null,
    /// Updated at or before this RFC3339 datetime (inclusive).
    updatedBefore: ?[]const u8 = null,
    /// Timeframe of the activity filters, e.g. `"24h"` (maximum `"720h"`).
    activityDuration: ?[]const u8 = null,
};

/// Response of `GET /api/v2/environments` (`listEnvironments`).
pub const EnvironmentsList = struct {
    /// Environments matching the filters.
    environments: []const model.EnvironmentSummary = &.{},
};

/// Filters accepted by `GET /api/v2/shares` (`listShares`).
///
/// All fields are optional; null filters are left out of the query string.
pub const ListSharesParams = struct {
    /// Filter by the ziti identity of the environment.
    envZId: ?[]const u8 = null,
    /// Filter by share mode (`public` or `private`).
    shareMode: ?[]const u8 = null,
    /// Filter by backend mode.
    backendMode: ?[]const u8 = null,
    /// Substring match on the share token.
    shareToken: ?[]const u8 = null,
    /// Substring match on the backend target.
    target: ?[]const u8 = null,
    /// Filter by permission mode (`open` or `closed`).
    permissionMode: ?[]const u8 = null,
    /// Whether the shares have recent activity.
    hasActivity: ?bool = null,
    /// Inverse of `hasActivity`: shares without recent activity.
    idle: ?bool = null,
    /// Timeframe of the activity filters, e.g. `"24h"` (maximum `"720h"`).
    activityDuration: ?[]const u8 = null,
    /// Created at or after this RFC3339 datetime (inclusive).
    createdAfter: ?[]const u8 = null,
    /// Created at or before this RFC3339 datetime (inclusive).
    createdBefore: ?[]const u8 = null,
    /// Updated at or after this RFC3339 datetime (inclusive).
    updatedAfter: ?[]const u8 = null,
    /// Updated at or before this RFC3339 datetime (inclusive).
    updatedBefore: ?[]const u8 = null,
};

/// Response of `GET /api/v2/shares` (`listShares`).
pub const SharesList = struct {
    /// Shares matching the filters.
    shares: []const model.ShareSummary = &.{},
};

/// Filters accepted by `GET /api/v2/accesses` (`listAccesses`).
///
/// All fields are optional; null filters are left out of the query string.
pub const ListAccessesParams = struct {
    /// Filter by the ziti identity of the environment.
    envZId: ?[]const u8 = null,
    /// Filter by the token of the accessed share.
    shareToken: ?[]const u8 = null,
    /// Substring match on the bind address.
    bindAddress: ?[]const u8 = null,
    /// Substring match on the description.
    description: ?[]const u8 = null,
    /// Created at or after this RFC3339 datetime (inclusive).
    createdAfter: ?[]const u8 = null,
    /// Created at or before this RFC3339 datetime (inclusive).
    createdBefore: ?[]const u8 = null,
    /// Updated at or after this RFC3339 datetime (inclusive).
    updatedAfter: ?[]const u8 = null,
    /// Updated at or before this RFC3339 datetime (inclusive).
    updatedBefore: ?[]const u8 = null,
};

/// Response of `GET /api/v2/accesses` (`listAccesses`).
pub const AccessesList = struct {
    /// Accesses matching the filters.
    accesses: []const model.AccessSummary = &.{},
};

/// Client version check request (`POST /api/v2/clientVersionCheck`).
pub const ClientVersionCheckRequest = struct {
    /// Version of the client, e.g. `0.1.0`.
    clientVersion: []const u8,
};

/// Member of an organization (`email` + `admin` flag).
pub const OrganizationMember = struct {
    /// Email address of the member.
    email: []const u8 = "",
    /// Whether the member administers the organization.
    admin: bool = false,
};

/// Response of the organization member listings.
pub const ListOrganizationMembersResponse = struct {
    /// Members of the organization.
    members: []const OrganizationMember = &.{},
};

/// An organization the account belongs to (`membership`).
pub const Membership = struct {
    /// Token of the organization.
    organizationToken: []const u8 = "",
    /// Description of the organization.
    description: []const u8 = "",
    /// Whether the account administers the organization.
    admin: bool = false,
};

/// Response of `GET /api/v2/memberships` (`listMemberships`).
pub const ListMembershipsResponse = struct {
    /// Organizations the account belongs to.
    memberships: []const Membership = &.{},
};

/// Namespace summary included in an overview.
pub const OverviewNamespace = struct {
    /// Token of the namespace.
    namespaceToken: []const u8 = "",
    /// Name of the namespace.
    name: []const u8 = "",
    /// Description of the namespace.
    description: []const u8 = "",
};

/// Overview of an account (`overview`): its environments, shares, accesses,
/// namespaces and names.
pub const Overview = struct {
    /// Whether the account is currently limited by a limit class.
    accountLimited: bool = false,
    /// Environments with their frontends and shares.
    environments: []const model.EnvironmentAndResources = &.{},
    /// Namespaces available to the account.
    namespaces: []const OverviewNamespace = &.{},
    /// Share names available to the account.
    names: []const model.Name = &.{},
};

/// Sparklines request (`POST /api/v2/sparklines`).
pub const GetSparklinesRequest = struct {
    /// Whether sparkline data for the whole account is included.
    account: ?bool = null,
    /// Ziti identities of the environments to include.
    environments: ?[]const []const u8 = null,
    /// Tokens of the shares to include.
    shares: ?[]const []const u8 = null,
};

/// Sparklines response (`POST /api/v2/sparklines`).
pub const GetSparklinesResponse = struct {
    /// Sparkline data for the requested scopes.
    sparklines: []const model.Metrics = &.{},
};

/// Response of `GET /api/v2/versions` (`versionInventory`).
pub const VersionInventoryResponse = struct {
    /// Version of the controller.
    controllerVersion: []const u8 = "",
};

/// Optional `duration` query parameter of the metrics endpoints.
const MetricsParams = struct {
    duration: ?[]const u8 = null,
};

/// Metadata operations: configuration, overview, account and environment
/// details, share/access/environment listings, metrics and sparklines.
///
/// Access these through [`ZrokClient.metadata`](../client.zig.ZrokClient).
pub const MetadataApi = struct {
    client: *ZrokClient,

    /// Returns the public configuration of the controller
    /// (`GET /api/v2/configuration`).
    ///
    /// This call does not require authentication.
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn configuration(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed(Configuration) {
        return self.client.get(Configuration, allocator, "configuration");
    }

    /// Checks whether the client version is compatible with the controller
    /// (`POST /api/v2/clientVersionCheck`).
    ///
    /// # Errors
    ///
    /// Returns an error if the controller considers the version incompatible.
    pub fn clientVersionCheck(self: MetadataApi, allocator: std.mem.Allocator, body: ClientVersionCheckRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "clientVersionCheck", body);
    }

    /// Lists the environments of the account (`GET /api/v2/detail/account`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn getAccountDetail(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const model.Environment) {
        return self.client.get([]const model.Environment, allocator, "detail/account");
    }

    /// Returns an environment with its frontends and shares
    /// (`GET /api/v2/detail/environment/{envZId}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the environment is unknown.
    pub fn getEnvironmentDetail(self: MetadataApi, allocator: std.mem.Allocator, env_zid: []const u8) ZrokError!std.json.Parsed(model.EnvironmentAndResources) {
        const path = std.fmt.allocPrint(allocator, "detail/environment/{s}", .{env_zid}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(model.EnvironmentAndResources, allocator, path);
    }

    /// Lists environments with summary information and filters
    /// (`GET /api/v2/environments`).
    ///
    /// # Errors
    ///
    /// Returns an error if the filters are invalid or the request fails.
    pub fn listEnvironments(self: MetadataApi, allocator: std.mem.Allocator, params: ListEnvironmentsParams) ZrokError!std.json.Parsed(EnvironmentsList) {
        var qb = jsonenc.QueryBuilder.init(allocator);
        defer qb.deinit();
        try qb.addParams(params);
        return self.client.getQuery(EnvironmentsList, allocator, "environments", qb.finish());
    }

    /// Lists shares with summary information and filters (`GET /api/v2/shares`).
    ///
    /// # Errors
    ///
    /// Returns an error if the filters are invalid or the request fails.
    pub fn listShares(self: MetadataApi, allocator: std.mem.Allocator, params: ListSharesParams) ZrokError!std.json.Parsed(SharesList) {
        var qb = jsonenc.QueryBuilder.init(allocator);
        defer qb.deinit();
        try qb.addParams(params);
        return self.client.getQuery(SharesList, allocator, "shares", qb.finish());
    }

    /// Lists private accesses with summary information and filters
    /// (`GET /api/v2/accesses`).
    ///
    /// # Errors
    ///
    /// Returns an error if the filters are invalid or the request fails.
    pub fn listAccesses(self: MetadataApi, allocator: std.mem.Allocator, params: ListAccessesParams) ZrokError!std.json.Parsed(AccessesList) {
        var qb = jsonenc.QueryBuilder.init(allocator);
        defer qb.deinit();
        try qb.addParams(params);
        return self.client.getQuery(AccessesList, allocator, "accesses", qb.finish());
    }

    /// Returns a private frontend by its numeric identifier
    /// (`GET /api/v2/detail/frontend/{frontendId}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend is unknown.
    pub fn getFrontendDetail(self: MetadataApi, allocator: std.mem.Allocator, frontend_id: i64) ZrokError!std.json.Parsed(model.Frontend) {
        const path = std.fmt.allocPrint(allocator, "detail/frontend/{d}", .{frontend_id}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(model.Frontend, allocator, path);
    }

    /// Returns a share with full details by its token
    /// (`GET /api/v2/detail/share/{shareToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the share is unknown.
    pub fn getShareDetail(self: MetadataApi, allocator: std.mem.Allocator, share_token: []const u8) ZrokError!std.json.Parsed(model.Share) {
        const path = std.fmt.allocPrint(allocator, "detail/share/{s}", .{share_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(model.Share, allocator, path);
    }

    /// Lists the members of an organization
    /// (`GET /api/v2/members/{organizationToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization is unknown.
    pub fn listOrgMembers(self: MetadataApi, allocator: std.mem.Allocator, organization_token: []const u8) ZrokError!std.json.Parsed(ListOrganizationMembersResponse) {
        const path = std.fmt.allocPrint(allocator, "members/{s}", .{organization_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(ListOrganizationMembersResponse, allocator, path);
    }

    /// Lists the organizations the account belongs to (`GET /api/v2/memberships`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listMemberships(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed(ListMembershipsResponse) {
        return self.client.get(ListMembershipsResponse, allocator, "memberships");
    }

    /// Returns the overview of the account: environments, shares, accesses,
    /// namespaces and names (`GET /api/v2/overview`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn overview(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed(Overview) {
        return self.client.get(Overview, allocator, "overview");
    }

    /// Returns the overview of a member account of an organization
    /// (`GET /api/v2/overview/{organizationToken}/{accountEmail}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization or the member account is unknown.
    pub fn orgAccountOverview(self: MetadataApi, allocator: std.mem.Allocator, organization_token: []const u8, account_email: []const u8) ZrokError!std.json.Parsed(Overview) {
        const path = std.fmt.allocPrint(allocator, "overview/{s}/{s}", .{ organization_token, account_email }) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(Overview, allocator, path);
    }

    /// Returns account metrics (`GET /api/v2/metrics/account`).
    ///
    /// # Errors
    ///
    /// Returns an error if the duration is invalid or the request fails.
    pub fn getAccountMetrics(self: MetadataApi, allocator: std.mem.Allocator, duration: ?[]const u8) ZrokError!std.json.Parsed(model.Metrics) {
        return self.metricsQuery(allocator, "metrics/account", duration);
    }

    /// Returns environment metrics (`GET /api/v2/metrics/environment/{envId}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the environment is unknown or the duration is invalid.
    pub fn getEnvironmentMetrics(self: MetadataApi, allocator: std.mem.Allocator, env_id: []const u8, duration: ?[]const u8) ZrokError!std.json.Parsed(model.Metrics) {
        const path = std.fmt.allocPrint(allocator, "metrics/environment/{s}", .{env_id}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.metricsQuery(allocator, path, duration);
    }

    /// Returns share metrics (`GET /api/v2/metrics/share/{shareToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the share is unknown or the duration is invalid.
    pub fn getShareMetrics(self: MetadataApi, allocator: std.mem.Allocator, share_token: []const u8, duration: ?[]const u8) ZrokError!std.json.Parsed(model.Metrics) {
        const path = std.fmt.allocPrint(allocator, "metrics/share/{s}", .{share_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.metricsQuery(allocator, path, duration);
    }

    fn metricsQuery(self: MetadataApi, allocator: std.mem.Allocator, path: []const u8, duration: ?[]const u8) ZrokError!std.json.Parsed(model.Metrics) {
        var qb = jsonenc.QueryBuilder.init(allocator);
        defer qb.deinit();
        try qb.addParams(MetricsParams{ .duration = duration });
        return self.client.getQuery(model.Metrics, allocator, path, qb.finish());
    }

    /// Returns sparkline data for the account, selected environments and
    /// selected shares (`POST /api/v2/sparklines`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn getSparklines(self: MetadataApi, allocator: std.mem.Allocator, body: GetSparklinesRequest) ZrokError!std.json.Parsed(GetSparklinesResponse) {
        return self.client.send(GetSparklinesResponse, allocator, .POST, "sparklines", body);
    }

    /// Returns the controller version (`GET /api/v2/versions`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn versionInventory(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed(VersionInventoryResponse) {
        return self.client.get(VersionInventoryResponse, allocator, "versions");
    }

    /// Returns the controller version (`GET /api/v2/version`).
    ///
    /// # Deprecated
    ///
    /// Deprecated in favor of `versionInventory`; kept for legacy controllers.
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn version(self: MetadataApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const u8) {
        return self.client.get([]const u8, allocator, "version");
    }
};
