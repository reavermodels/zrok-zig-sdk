//! Admin API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const jsonenc = @import("../json.zig");
const model = @import("../model.zig");
const metadata_mod = @import("metadata.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Request to create an account (`POST /api/v2/account`).
pub const CreateAccountRequest = struct {
    /// Email address of the new account.
    email: []const u8,
    /// Initial password of the new account.
    password: []const u8,
};

/// Response with the account token of a freshly created account.
pub const CreateAccountResponse = struct {
    /// Token of the created account.
    accountToken: []const u8 = "",
};

/// Request to update an account password (`PATCH /api/v2/account`).
pub const UpdateAccountPasswordRequest = struct {
    /// Email address of the account.
    email: []const u8,
    /// New password of the account.
    password: []const u8,
};

/// Request to delete an account (`DELETE /api/v2/account`).
pub const DeleteAccountRequest = struct {
    /// Email address of the account.
    email: []const u8,
};

/// Request to create a frontend (`POST /api/v2/frontend`).
///
/// The controller expects the `url_template` and `public_name` fields in
/// snake case, unlike the update and list operations.
pub const CreateFrontendRequest = struct {
    /// Ziti identity the frontend belongs to.
    zId: []const u8,
    /// URL template the frontend serves, e.g. `https://{svcName}.example.com`.
    url_template: []const u8,
    /// Public name of the frontend.
    public_name: []const u8,
    /// Access policy of the frontend.
    permission_mode: ?model.PermissionMode = null,
    /// Whether the frontend is dynamic.
    dynamic: ?bool = null,
};

/// Response with the token of a freshly created frontend.
pub const CreateFrontendResponse = struct {
    /// Token of the created frontend.
    frontendToken: []const u8 = "",
};

/// Request to update a frontend (`PATCH /api/v2/frontend`).
///
/// Unlike `CreateFrontendRequest`, the controller expects the `publicName`
/// and `urlTemplate` fields in camel case here.
pub const UpdateFrontendRequest = struct {
    /// Token of the frontend to update.
    frontendToken: []const u8,
    /// New public name of the frontend.
    publicName: ?[]const u8 = null,
    /// New URL template of the frontend.
    urlTemplate: ?[]const u8 = null,
    /// Whether the frontend is dynamic.
    dynamic: ?bool = null,
    /// Whether the `dynamic` field should be updated.
    dynamicSet: ?bool = null,
};

/// Request to delete a frontend (`DELETE /api/v2/frontend`).
pub const DeleteFrontendRequest = struct {
    /// Token of the frontend to delete.
    frontendToken: []const u8,
};

/// Request to grant a frontend to an account (`POST /api/v2/frontend/grant`).
pub const AddFrontendGrantRequest = struct {
    /// Token of the frontend.
    frontendToken: []const u8,
    /// Email address of the account to grant the frontend to.
    email: []const u8,
};

/// Request to remove a frontend grant (`DELETE /api/v2/frontend/grant`).
pub const DeleteFrontendGrantRequest = struct {
    /// Token of the frontend.
    frontendToken: []const u8,
    /// Email address of the account to remove the grant from.
    email: []const u8,
};

/// Namespace mapped to a frontend (`GET /api/v2/frontend/namespace/mapping/...`).
pub const FrontendNamespaceMapping = struct {
    /// Token of the namespace.
    namespaceToken: []const u8 = "",
    /// Token of the frontend.
    frontendToken: []const u8 = "",
    /// Whether the frontend is the default of the namespace.
    isDefault: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
};

/// A frontend as listed by the admin API (`GET /api/v2/frontends`).
pub const AdminFrontend = struct {
    /// Token of the frontend.
    frontendToken: []const u8 = "",
    /// Ziti identity the frontend belongs to.
    zId: []const u8 = "",
    /// URL template the frontend serves.
    urlTemplate: []const u8 = "",
    /// Public name of the frontend.
    publicName: []const u8 = "",
    /// Access policy of the frontend (`open` or `closed`).
    permissionMode: []const u8 = "",
    /// Whether the frontend is dynamic.
    dynamic: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Request to create a ziti identity (`POST /api/v2/identity`).
pub const CreateIdentityRequest = struct {
    /// Name of the identity.
    name: []const u8,
};

/// Response of a successful identity creation.
pub const CreateIdentityResponse = struct {
    /// Ziti identity of the created identity.
    identity: []const u8 = "",
    /// Ziti identity configuration as a JSON document.
    cfg: []const u8 = "",
};

/// Request to delete a ziti identity (`DELETE /api/v2/identity`).
pub const DeleteIdentityRequest = struct {
    /// Ziti identity to delete.
    zId: []const u8,
};

/// Request to generate invite tokens (`POST /api/v2/invite/token/generate`).
pub const InviteTokenGenerateRequest = struct {
    /// Invite tokens to create.
    inviteTokens: []const []const u8,
};

/// Request to create a namespace (`POST /api/v2/namespace`).
pub const CreateNamespaceRequest = struct {
    /// Token the namespace is created for.
    token: []const u8,
    /// Name of the namespace.
    name: []const u8,
    /// Description of the namespace.
    description: ?[]const u8 = null,
    /// Whether the namespace accepts names from any account.
    open: ?bool = null,
};

/// Response with the token of a freshly created namespace.
pub const CreateNamespaceResponse = struct {
    /// Token of the created namespace.
    namespaceToken: []const u8 = "",
};

/// Request to update a namespace (`PATCH /api/v2/namespace`).
pub const UpdateNamespaceRequest = struct {
    /// Token of the namespace to update.
    namespaceToken: []const u8,
    /// New name of the namespace.
    name: ?[]const u8 = null,
    /// New description of the namespace.
    description: ?[]const u8 = null,
    /// Whether the namespace accepts names from any account.
    open: ?bool = null,
    /// Whether the `open` field should be updated.
    openSet: ?bool = null,
};

/// Request to delete a namespace (`DELETE /api/v2/namespace`).
pub const DeleteNamespaceRequest = struct {
    /// Token of the namespace to delete.
    namespaceToken: []const u8,
};

/// Request to map a namespace to a frontend
/// (`POST /api/v2/namespace/frontend/mapping`).
pub const AddNamespaceFrontendMappingRequest = struct {
    /// Token of the namespace.
    namespaceToken: []const u8,
    /// Token of the frontend.
    frontendToken: []const u8,
    /// Whether the frontend is the default of the namespace.
    isDefault: bool,
};

/// Request to remove a namespace frontend mapping
/// (`DELETE /api/v2/namespace/frontend/mapping`).
pub const RemoveNamespaceFrontendMappingRequest = struct {
    /// Token of the namespace.
    namespaceToken: []const u8,
    /// Token of the frontend.
    frontendToken: []const u8,
};

/// Frontend mapped to a namespace (`GET /api/v2/namespace/frontend/mapping/...`).
pub const NamespaceFrontendMapping = struct {
    /// Token of the namespace.
    namespaceToken: []const u8 = "",
    /// Token of the frontend.
    frontendToken: []const u8 = "",
    /// Whether the frontend is the default of the namespace.
    isDefault: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
};

/// Request to grant a namespace to an account (`POST /api/v2/namespace/grant`).
pub const AddNamespaceGrantRequest = struct {
    /// Token of the namespace.
    namespaceToken: []const u8,
    /// Email address of the account to grant the namespace to.
    email: []const u8,
};

/// Request to remove a namespace grant (`DELETE /api/v2/namespace/grant`).
pub const RemoveNamespaceGrantRequest = struct {
    /// Token of the namespace.
    namespaceToken: []const u8,
    /// Email address of the account to remove the grant from.
    email: []const u8,
};

/// A share name as returned by the admin lookup
/// (`GET /api/v2/name/{namespaceToken}/{name}`).
pub const GetNameResponse = struct {
    /// Token of the namespace the name belongs to.
    namespaceToken: []const u8 = "",
    /// Name of the namespace.
    namespaceName: []const u8 = "",
    /// The share name.
    name: []const u8 = "",
    /// Email address of the account owning the name.
    accountEmail: []const u8 = "",
    /// Token of the share the name is bound to.
    shareToken: []const u8 = "",
    /// Whether the name is reserved.
    reserved: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
};

/// A namespace as listed by the admin API (`GET /api/v2/namespaces`).
pub const AdminNamespace = struct {
    /// Token of the namespace.
    namespaceToken: []const u8 = "",
    /// Name of the namespace.
    name: []const u8 = "",
    /// Description of the namespace.
    description: []const u8 = "",
    /// Whether the namespace accepts names from any account.
    open: bool = false,
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Request to create an organization (`POST /api/v2/organization`).
pub const CreateOrganizationRequest = struct {
    /// Description of the organization.
    description: []const u8,
};

/// Response with the token of a freshly created organization.
pub const CreateOrganizationResponse = struct {
    /// Token of the created organization.
    organizationToken: []const u8 = "",
};

/// Request to delete an organization (`DELETE /api/v2/organization`).
pub const DeleteOrganizationRequest = struct {
    /// Token of the organization to delete.
    organizationToken: []const u8,
};

/// Request to add a member to an organization (`POST /api/v2/organization/add`).
pub const AddOrganizationMemberRequest = struct {
    /// Token of the organization.
    organizationToken: []const u8,
    /// Email address of the account to add.
    email: []const u8,
    /// Whether the new member administers the organization.
    admin: bool,
};

/// Request to list the members of an organization
/// (`POST /api/v2/organization/list`).
pub const ListOrganizationMembersRequest = struct {
    /// Token of the organization.
    organizationToken: []const u8,
};

/// Request to remove a member from an organization
/// (`POST /api/v2/organization/remove`).
pub const RemoveOrganizationMemberRequest = struct {
    /// Token of the organization.
    organizationToken: []const u8,
    /// Email address of the member to remove.
    email: []const u8,
};

/// An organization as listed by the admin API (`GET /api/v2/organizations`).
pub const Organization = struct {
    /// Token of the organization.
    organizationToken: []const u8 = "",
    /// Description of the organization.
    description: []const u8 = "",
};

/// Response of `GET /api/v2/organizations` (`listOrganizations`).
pub const ListOrganizationsResponse = struct {
    /// Known organizations.
    organizations: []const Organization = &.{},
};

/// Request to list the limit classes (`POST /api/v2/limit-class/list`).
pub const ListLimitClassesRequest = struct {
    /// Case-insensitive substring match on the label.
    label: ?[]const u8 = null,
};

/// A limit class constraining an account (`limitClass`).
pub const LimitClass = struct {
    /// Numeric identifier of the limit class.
    id: i64 = 0,
    /// Label of the limit class.
    label: []const u8 = "",
    /// Backend mode the limit class applies to.
    backendMode: []const u8 = "",
    /// Maximum number of environments (`-1` for unlimited).
    environments: i64 = 0,
    /// Maximum number of shares (`-1` for unlimited).
    shares: i64 = 0,
    /// Maximum number of reserved shares (`-1` for unlimited).
    reservedShares: i64 = 0,
    /// Maximum number of unique names (`-1` for unlimited).
    uniqueNames: i64 = 0,
    /// Maximum number of share frontends (`-1` for unlimited).
    shareFrontends: i64 = 0,
    /// Period the bandwidth limits apply to, in minutes.
    periodMinutes: i64 = 0,
    /// Maximum received bytes per period (`-1` for unlimited).
    rxBytes: i64 = 0,
    /// Maximum transmitted bytes per period (`-1` for unlimited).
    txBytes: i64 = 0,
    /// Maximum total bytes per period (`-1` for unlimited).
    totalBytes: i64 = 0,
    /// Action taken when a limit is hit (`warn` or `limit`).
    limitAction: []const u8 = "",
    /// Creation time, in milliseconds since the Unix epoch.
    createdAt: i64 = 0,
    /// Last update time, in milliseconds since the Unix epoch.
    updatedAt: i64 = 0,
};

/// Request to apply or remove limit classes on an account
/// (`POST`/`DELETE /api/v2/applied-limit-class`).
pub const ApplyLimitClassesRequest = struct {
    /// Email address of the account.
    email: []const u8,
    /// Numeric identifiers of the limit classes.
    limitClassIds: []const i64,
};

/// Request to list the limit classes applied to an account
/// (`POST /api/v2/applied-limit-class/list`).
pub const ListAppliedLimitClassesRequest = struct {
    /// Email address of the account.
    email: []const u8,
};

/// Response of `GET /api/v2/skip-interstitial-grant`.
pub const GetSkipInterstitialGrantResponse = struct {
    /// Email address of the account.
    email: []const u8 = "",
    /// Whether the account skips the interstitial.
    granted: bool = false,
};

/// Single-field request bodies of the skip-interstitial endpoints.
const SkipInterstitialRequest = struct {
    email: []const u8,
};

/// Query parameter of `GET /api/v2/skip-interstitial-grant`.
const SkipInterstitialParams = struct {
    email: []const u8,
};

/// Controller administration: accounts, frontends, identities, namespaces,
/// organizations, invite tokens, limit classes and interstitial grants.
///
/// These calls require an admin token, i.e. a client created with the
/// controller admin token.
///
/// Access these through [`ZrokClient.admin`](../client.zig.ZrokClient).
pub const AdminApi = struct {
    client: *ZrokClient,

    /// Creates an account (`POST /api/v2/account`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the account already exists.
    pub fn createAccount(self: AdminApi, allocator: std.mem.Allocator, body: CreateAccountRequest) ZrokError!std.json.Parsed(CreateAccountResponse) {
        return self.client.send(CreateAccountResponse, allocator, .POST, "account", body);
    }

    /// Updates the password of an account (`PATCH /api/v2/account`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn updateAccountPassword(self: AdminApi, allocator: std.mem.Allocator, body: UpdateAccountPasswordRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "account", body);
    }

    /// Deletes an account (`DELETE /api/v2/account`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn deleteAccount(self: AdminApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "account", DeleteAccountRequest{ .email = email });
    }

    /// Creates a frontend (`POST /api/v2/frontend`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the identity is unknown.
    pub fn createFrontend(self: AdminApi, allocator: std.mem.Allocator, body: CreateFrontendRequest) ZrokError!std.json.Parsed(CreateFrontendResponse) {
        return self.client.send(CreateFrontendResponse, allocator, .POST, "frontend", body);
    }

    /// Updates a frontend (`PATCH /api/v2/frontend`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend is unknown.
    pub fn updateFrontend(self: AdminApi, allocator: std.mem.Allocator, body: UpdateFrontendRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "frontend", body);
    }

    /// Deletes a frontend (`DELETE /api/v2/frontend`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend is unknown.
    pub fn deleteFrontend(self: AdminApi, allocator: std.mem.Allocator, frontend_token: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "frontend", DeleteFrontendRequest{
            .frontendToken = frontend_token,
        });
    }

    /// Grants a frontend to an account (`POST /api/v2/frontend/grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend or the account is unknown.
    pub fn addFrontendGrant(self: AdminApi, allocator: std.mem.Allocator, body: AddFrontendGrantRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "frontend/grant", body);
    }

    /// Removes a frontend grant (`DELETE /api/v2/frontend/grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend or the account is unknown.
    pub fn deleteFrontendGrant(self: AdminApi, allocator: std.mem.Allocator, body: DeleteFrontendGrantRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "frontend/grant", body);
    }

    /// Lists the namespaces mapped to a frontend
    /// (`GET /api/v2/frontend/namespace/mapping/{frontendToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the frontend is unknown.
    pub fn listFrontendNamespaceMappings(self: AdminApi, allocator: std.mem.Allocator, frontend_token: []const u8) ZrokError!std.json.Parsed([]const FrontendNamespaceMapping) {
        const path = std.fmt.allocPrint(allocator, "frontend/namespace/mapping/{s}", .{frontend_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get([]const FrontendNamespaceMapping, allocator, path);
    }

    /// Lists all frontends (`GET /api/v2/frontends`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listFrontends(self: AdminApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const AdminFrontend) {
        return self.client.get([]const AdminFrontend, allocator, "frontends");
    }

    /// Creates a ziti identity (`POST /api/v2/identity`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn createIdentity(self: AdminApi, allocator: std.mem.Allocator, name: []const u8) ZrokError!std.json.Parsed(CreateIdentityResponse) {
        return self.client.send(CreateIdentityResponse, allocator, .POST, "identity", CreateIdentityRequest{
            .name = name,
        });
    }

    /// Deletes a ziti identity (`DELETE /api/v2/identity`).
    ///
    /// # Errors
    ///
    /// Returns an error if the identity is unknown.
    pub fn deleteIdentity(self: AdminApi, allocator: std.mem.Allocator, z_id: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "identity", DeleteIdentityRequest{ .zId = z_id });
    }

    /// Generates invite tokens (`POST /api/v2/invite/token/generate`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn inviteTokenGenerate(self: AdminApi, allocator: std.mem.Allocator, body: InviteTokenGenerateRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "invite/token/generate", body);
    }

    /// Creates a namespace (`POST /api/v2/namespace`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the namespace already exists.
    pub fn createNamespace(self: AdminApi, allocator: std.mem.Allocator, body: CreateNamespaceRequest) ZrokError!std.json.Parsed(CreateNamespaceResponse) {
        return self.client.send(CreateNamespaceResponse, allocator, .POST, "namespace", body);
    }

    /// Updates a namespace (`PATCH /api/v2/namespace`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace is unknown.
    pub fn updateNamespace(self: AdminApi, allocator: std.mem.Allocator, body: UpdateNamespaceRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .PATCH, "namespace", body);
    }

    /// Deletes a namespace (`DELETE /api/v2/namespace`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace is unknown.
    pub fn deleteNamespace(self: AdminApi, allocator: std.mem.Allocator, namespace_token: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "namespace", DeleteNamespaceRequest{
            .namespaceToken = namespace_token,
        });
    }

    /// Maps a namespace to a frontend (`POST /api/v2/namespace/frontend/mapping`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace or the frontend is unknown.
    pub fn addNamespaceFrontendMapping(self: AdminApi, allocator: std.mem.Allocator, body: AddNamespaceFrontendMappingRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "namespace/frontend/mapping", body);
    }

    /// Removes a namespace frontend mapping
    /// (`DELETE /api/v2/namespace/frontend/mapping`).
    ///
    /// # Errors
    ///
    /// Returns an error if the mapping is unknown.
    pub fn removeNamespaceFrontendMapping(self: AdminApi, allocator: std.mem.Allocator, body: RemoveNamespaceFrontendMappingRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "namespace/frontend/mapping", body);
    }

    /// Lists the frontends mapped to a namespace
    /// (`GET /api/v2/namespace/frontend/mapping/{namespaceToken}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace is unknown.
    pub fn listNamespaceFrontendMappings(self: AdminApi, allocator: std.mem.Allocator, namespace_token: []const u8) ZrokError!std.json.Parsed([]const NamespaceFrontendMapping) {
        const path = std.fmt.allocPrint(allocator, "namespace/frontend/mapping/{s}", .{namespace_token}) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get([]const NamespaceFrontendMapping, allocator, path);
    }

    /// Grants a namespace to an account (`POST /api/v2/namespace/grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace or the account is unknown.
    pub fn addNamespaceGrant(self: AdminApi, allocator: std.mem.Allocator, body: AddNamespaceGrantRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "namespace/grant", body);
    }

    /// Removes a namespace grant (`DELETE /api/v2/namespace/grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the namespace or the account is unknown.
    pub fn removeNamespaceGrant(self: AdminApi, allocator: std.mem.Allocator, body: RemoveNamespaceGrantRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "namespace/grant", body);
    }

    /// Looks a share name up in a namespace
    /// (`GET /api/v2/name/{namespaceToken}/{name}`).
    ///
    /// # Errors
    ///
    /// Returns an error if the name is unknown.
    pub fn getName(self: AdminApi, allocator: std.mem.Allocator, namespace_token: []const u8, name: []const u8) ZrokError!std.json.Parsed(GetNameResponse) {
        const path = std.fmt.allocPrint(allocator, "name/{s}/{s}", .{ namespace_token, name }) catch return error.OutOfMemory;
        defer allocator.free(path);
        return self.client.get(GetNameResponse, allocator, path);
    }

    /// Lists all namespaces (`GET /api/v2/namespaces`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listNamespaces(self: AdminApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed([]const AdminNamespace) {
        return self.client.get([]const AdminNamespace, allocator, "namespaces");
    }

    /// Creates an organization (`POST /api/v2/organization`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn createOrganization(self: AdminApi, allocator: std.mem.Allocator, body: CreateOrganizationRequest) ZrokError!std.json.Parsed(CreateOrganizationResponse) {
        return self.client.send(CreateOrganizationResponse, allocator, .POST, "organization", body);
    }

    /// Deletes an organization (`DELETE /api/v2/organization`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization is unknown.
    pub fn deleteOrganization(self: AdminApi, allocator: std.mem.Allocator, organization_token: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "organization", DeleteOrganizationRequest{
            .organizationToken = organization_token,
        });
    }

    /// Adds a member to an organization (`POST /api/v2/organization/add`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization or the member account is unknown.
    pub fn addOrganizationMember(self: AdminApi, allocator: std.mem.Allocator, body: AddOrganizationMemberRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "organization/add", body);
    }

    /// Lists the members of an organization (`POST /api/v2/organization/list`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization is unknown.
    pub fn listOrganizationMembers(self: AdminApi, allocator: std.mem.Allocator, body: ListOrganizationMembersRequest) ZrokError!std.json.Parsed(metadata_mod.ListOrganizationMembersResponse) {
        return self.client.send(metadata_mod.ListOrganizationMembersResponse, allocator, .POST, "organization/list", body);
    }

    /// Removes a member from an organization
    /// (`POST /api/v2/organization/remove`).
    ///
    /// # Errors
    ///
    /// Returns an error if the organization or the member is unknown.
    pub fn removeOrganizationMember(self: AdminApi, allocator: std.mem.Allocator, body: RemoveOrganizationMemberRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "organization/remove", body);
    }

    /// Lists all organizations (`GET /api/v2/organizations`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listOrganizations(self: AdminApi, allocator: std.mem.Allocator) ZrokError!std.json.Parsed(ListOrganizationsResponse) {
        return self.client.get(ListOrganizationsResponse, allocator, "organizations");
    }

    /// Lists the limit classes (`POST /api/v2/limit-class/list`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn listLimitClasses(self: AdminApi, allocator: std.mem.Allocator, body: ListLimitClassesRequest) ZrokError!std.json.Parsed([]const LimitClass) {
        return self.client.send([]const LimitClass, allocator, .POST, "limit-class/list", body);
    }

    /// Applies limit classes to an account (`POST /api/v2/applied-limit-class`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account or a limit class is unknown.
    pub fn applyLimitClasses(self: AdminApi, allocator: std.mem.Allocator, body: ApplyLimitClassesRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "applied-limit-class", body);
    }

    /// Removes applied limit classes from an account
    /// (`DELETE /api/v2/applied-limit-class`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account or a limit class is unknown.
    pub fn removeAppliedLimitClasses(self: AdminApi, allocator: std.mem.Allocator, body: ApplyLimitClassesRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "applied-limit-class", body);
    }

    /// Lists the limit classes applied to an account
    /// (`POST /api/v2/applied-limit-class/list`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn listAppliedLimitClasses(self: AdminApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!std.json.Parsed([]const LimitClass) {
        return self.client.send([]const LimitClass, allocator, .POST, "applied-limit-class/list", ListAppliedLimitClassesRequest{
            .email = email,
        });
    }

    /// Returns whether an account skips the interstitial
    /// (`GET /api/v2/skip-interstitial-grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn getSkipInterstitialGrant(self: AdminApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!std.json.Parsed(GetSkipInterstitialGrantResponse) {
        var qb = jsonenc.QueryBuilder.init(allocator);
        defer qb.deinit();
        try qb.addParams(SkipInterstitialParams{ .email = email });
        return self.client.getQuery(GetSkipInterstitialGrantResponse, allocator, "skip-interstitial-grant", qb.finish());
    }

    /// Grants the interstitial skip to an account
    /// (`POST /api/v2/skip-interstitial-grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn grantSkipInterstitial(self: AdminApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "skip-interstitial-grant", SkipInterstitialRequest{ .email = email });
    }

    /// Revokes the interstitial skip of an account
    /// (`DELETE /api/v2/skip-interstitial-grant`).
    ///
    /// # Errors
    ///
    /// Returns an error if the account is unknown.
    pub fn revokeSkipInterstitial(self: AdminApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .DELETE, "skip-interstitial-grant", SkipInterstitialRequest{ .email = email });
    }
};
