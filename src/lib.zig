//! SDK for the [zrok](https://zrok.io) controller REST API.
//!
//! `zrok-zig` implements the `api/v2` control plane served by zrok >= 2.0
//! controllers, organized in the same API groups as the official zrok SDKs:
//!
//! * `ZrokClient.account` — invitations, login, registration, password management
//! * `ZrokClient.admin` — controller administration (frontends, namespaces, organizations, ...)
//! * `ZrokClient.agent` — remote agent operations (enroll, remote share/access, status)
//! * `ZrokClient.environment` — enable / disable environments
//! * `ZrokClient.metadata` — configuration, overview, details, listings, metrics
//! * `ZrokClient.share` — create / update / delete shares and accesses, share names
//!
//! # Example
//!
//! ```zig
//! var zrok = try zrok.Client.init(allocator, io, "https://api-v2.zrok.io");
//! defer zrok.deinit();
//! try zrok.setToken(account_token);
//! var configuration = try zrok.metadata().configuration(allocator);
//! defer configuration.deinit();
//! std.debug.print("controller version: {s}\n", .{configuration.value.version});
//! ```
//!
//! This crate covers the zrok control plane. Data-plane connectivity (the
//! OpenZiti overlay used to dial and listen on shares) is out of scope for now;
//! see the repository README for the roadmap.

const std = @import("std");

pub const client = @import("client.zig");
pub const model = @import("model.zig");
pub const json = @import("json.zig");
pub const errors = @import("error.zig");
pub const api = @import("api/mod.zig");

/// Client for the zrok controller REST API.
pub const Client = client.ZrokClient;
/// Error set shared by every SDK operation.
pub const ZrokError = errors.ZrokError;
/// Error set alias mirroring the other zrok SDKs.
pub const Error = errors.ZrokError;
/// Details of a controller rejection.
pub const ApiError = errors.ApiError;

// Client surface.
pub const ZrokClient = client.ZrokClient;
pub const ZROK_MEDIA_TYPE = client.ZROK_MEDIA_TYPE;
pub const TOKEN_HEADER = client.TOKEN_HEADER;
pub const API_PATH = client.API_PATH;
pub const DEFAULT_ENDPOINT = client.DEFAULT_ENDPOINT;
pub const ENDPOINT_ENV = client.ENDPOINT_ENV;
pub const ENDPOINT_ENV_LEGACY = client.ENDPOINT_ENV_LEGACY;
pub const TOKEN_ENV = client.TOKEN_ENV;
pub const ACCEPT = client.ACCEPT;

// Shared models.
pub const ShareMode = model.ShareMode;
pub const BackendMode = model.BackendMode;
pub const PermissionMode = model.PermissionMode;
pub const AUTH_SCHEME_NONE = model.AUTH_SCHEME_NONE;
pub const AUTH_SCHEME_BASIC = model.AUTH_SCHEME_BASIC;
pub const AUTH_SCHEME_OAUTH = model.AUTH_SCHEME_OAUTH;
pub const Name = model.Name;
pub const NameSelection = model.NameSelection;
pub const AuthUser = model.AuthUser;
pub const SparkDataSample = model.SparkDataSample;
pub const SparkData = model.SparkData;
pub const Environment = model.Environment;
pub const Frontend = model.Frontend;
pub const Share = model.Share;
pub const EnvironmentAndResources = model.EnvironmentAndResources;
pub const EnvironmentSummary = model.EnvironmentSummary;
pub const ShareSummary = model.ShareSummary;
pub const AccessSummary = model.AccessSummary;
pub const Metrics = model.Metrics;
pub const MetricsSample = model.MetricsSample;

// API groups.
pub const AccountApi = api.AccountApi;
pub const AdminApi = api.AdminApi;
pub const AgentApi = api.AgentApi;
pub const EnvironmentApi = api.EnvironmentApi;
pub const MetadataApi = api.MetadataApi;
pub const ShareApi = api.ShareApi;

// Account types.
pub const ChangePasswordRequest = api.account.ChangePasswordRequest;
pub const InviteRequest = api.account.InviteRequest;
pub const LoginRequest = api.account.LoginRequest;
pub const RegenerateAccountTokenRequest = api.account.RegenerateAccountTokenRequest;
pub const RegenerateAccountTokenResponse = api.account.RegenerateAccountTokenResponse;
pub const RegisterRequest = api.account.RegisterRequest;
pub const RegisterResponse = api.account.RegisterResponse;
pub const ResetPasswordRequest = api.account.ResetPasswordRequest;
pub const ResetPasswordRequestRequest = api.account.ResetPasswordRequestRequest;
pub const VerifyRequest = api.account.VerifyRequest;
pub const VerifyResponse = api.account.VerifyResponse;

// Environment types.
pub const EnableRequest = api.environment.EnableRequest;
pub const EnableResponse = api.environment.EnableResponse;
pub const DisableRequest = api.environment.DisableRequest;

// Share types.
pub const AccessRequest = api.share.AccessRequest;
pub const AccessResponse = api.share.AccessResponse;
pub const UpdateAccessRequest = api.share.UpdateAccessRequest;
pub const ShareRequest = api.share.ShareRequest;
pub const ShareResponse = api.share.ShareResponse;
pub const UpdateShareRequest = api.share.UpdateShareRequest;
pub const CreateShareNameRequest = api.share.CreateShareNameRequest;
pub const UpdateShareNameRequest = api.share.UpdateShareNameRequest;
pub const DeleteShareNameRequest = api.share.DeleteShareNameRequest;
pub const ShareNamespace = api.share.ShareNamespace;
pub const UnaccessRequest = api.share.UnaccessRequest;
pub const UnshareRequest = api.share.UnshareRequest;

// Metadata types.
pub const Configuration = api.metadata.Configuration;
pub const ListEnvironmentsParams = api.metadata.ListEnvironmentsParams;
pub const EnvironmentsList = api.metadata.EnvironmentsList;
pub const ListSharesParams = api.metadata.ListSharesParams;
pub const SharesList = api.metadata.SharesList;
pub const ListAccessesParams = api.metadata.ListAccessesParams;
pub const AccessesList = api.metadata.AccessesList;
pub const ClientVersionCheckRequest = api.metadata.ClientVersionCheckRequest;
pub const OrganizationMember = api.metadata.OrganizationMember;
pub const ListOrganizationMembersResponse = api.metadata.ListOrganizationMembersResponse;
pub const Membership = api.metadata.Membership;
pub const ListMembershipsResponse = api.metadata.ListMembershipsResponse;
pub const OverviewNamespace = api.metadata.OverviewNamespace;
pub const Overview = api.metadata.Overview;
pub const GetSparklinesRequest = api.metadata.GetSparklinesRequest;
pub const GetSparklinesResponse = api.metadata.GetSparklinesResponse;
pub const VersionInventoryResponse = api.metadata.VersionInventoryResponse;

// Admin types.
pub const CreateAccountRequest = api.admin.CreateAccountRequest;
pub const CreateAccountResponse = api.admin.CreateAccountResponse;
pub const UpdateAccountPasswordRequest = api.admin.UpdateAccountPasswordRequest;
pub const DeleteAccountRequest = api.admin.DeleteAccountRequest;
pub const CreateFrontendRequest = api.admin.CreateFrontendRequest;
pub const CreateFrontendResponse = api.admin.CreateFrontendResponse;
pub const UpdateFrontendRequest = api.admin.UpdateFrontendRequest;
pub const DeleteFrontendRequest = api.admin.DeleteFrontendRequest;
pub const AddFrontendGrantRequest = api.admin.AddFrontendGrantRequest;
pub const DeleteFrontendGrantRequest = api.admin.DeleteFrontendGrantRequest;
pub const FrontendNamespaceMapping = api.admin.FrontendNamespaceMapping;
pub const AdminFrontend = api.admin.AdminFrontend;
pub const CreateIdentityRequest = api.admin.CreateIdentityRequest;
pub const CreateIdentityResponse = api.admin.CreateIdentityResponse;
pub const DeleteIdentityRequest = api.admin.DeleteIdentityRequest;
pub const InviteTokenGenerateRequest = api.admin.InviteTokenGenerateRequest;
pub const CreateNamespaceRequest = api.admin.CreateNamespaceRequest;
pub const CreateNamespaceResponse = api.admin.CreateNamespaceResponse;
pub const UpdateNamespaceRequest = api.admin.UpdateNamespaceRequest;
pub const DeleteNamespaceRequest = api.admin.DeleteNamespaceRequest;
pub const AddNamespaceFrontendMappingRequest = api.admin.AddNamespaceFrontendMappingRequest;
pub const RemoveNamespaceFrontendMappingRequest = api.admin.RemoveNamespaceFrontendMappingRequest;
pub const NamespaceFrontendMapping = api.admin.NamespaceFrontendMapping;
pub const AddNamespaceGrantRequest = api.admin.AddNamespaceGrantRequest;
pub const RemoveNamespaceGrantRequest = api.admin.RemoveNamespaceGrantRequest;
pub const GetNameResponse = api.admin.GetNameResponse;
pub const AdminNamespace = api.admin.AdminNamespace;
pub const CreateOrganizationRequest = api.admin.CreateOrganizationRequest;
pub const CreateOrganizationResponse = api.admin.CreateOrganizationResponse;
pub const DeleteOrganizationRequest = api.admin.DeleteOrganizationRequest;
pub const AddOrganizationMemberRequest = api.admin.AddOrganizationMemberRequest;
pub const ListOrganizationMembersRequest = api.admin.ListOrganizationMembersRequest;
pub const RemoveOrganizationMemberRequest = api.admin.RemoveOrganizationMemberRequest;
pub const Organization = api.admin.Organization;
pub const ListOrganizationsResponse = api.admin.ListOrganizationsResponse;
pub const ListLimitClassesRequest = api.admin.ListLimitClassesRequest;
pub const LimitClass = api.admin.LimitClass;
pub const ApplyLimitClassesRequest = api.admin.ApplyLimitClassesRequest;
pub const ListAppliedLimitClassesRequest = api.admin.ListAppliedLimitClassesRequest;
pub const GetSkipInterstitialGrantResponse = api.admin.GetSkipInterstitialGrantResponse;

// Agent types.
pub const RemoteAccessRequest = api.agent.RemoteAccessRequest;
pub const RemoteAccessResponse = api.agent.RemoteAccessResponse;
pub const EnrollRequest = api.agent.EnrollRequest;
pub const EnrollResponse = api.agent.EnrollResponse;
pub const PingRequest = api.agent.PingRequest;
pub const PingResponse = api.agent.PingResponse;
pub const RemoteShareRequest = api.agent.RemoteShareRequest;
pub const RemoteShareResponse = api.agent.RemoteShareResponse;
pub const ShareHttpHealthcheckRequest = api.agent.ShareHttpHealthcheckRequest;
pub const ShareHttpHealthcheckResponse = api.agent.ShareHttpHealthcheckResponse;
pub const RemoteStatusRequest = api.agent.RemoteStatusRequest;
pub const RemoteStatusFailure = api.agent.RemoteStatusFailure;
pub const RemoteStatusShare = api.agent.RemoteStatusShare;
pub const RemoteStatusAccess = api.agent.RemoteStatusAccess;
pub const RemoteStatusResponse = api.agent.RemoteStatusResponse;
pub const RemoteUnaccessRequest = api.agent.RemoteUnaccessRequest;
pub const UnenrollRequest = api.agent.UnenrollRequest;
pub const RemoteUnshareRequest = api.agent.RemoteUnshareRequest;

pub const api_account = api.account;
pub const api_admin = api.admin;
pub const api_agent = api.agent;
pub const api_environment = api.environment;
pub const api_metadata = api.metadata;
pub const api_share = api.share;

pub const jsonEncoder = json;

test {
    _ = @import("client.zig");
    _ = @import("model.zig");
    _ = @import("json.zig");
    _ = @import("error.zig");
}
