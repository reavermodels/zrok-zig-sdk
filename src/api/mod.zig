//! API groups of the zrok controller, mirroring the official zrok SDKs.
//!
//! Each sub-client is reached through an accessor on
//! [`ZrokClient`](../client.zig.ZrokClient): `account`, `admin`, `agent`,
//! `environment`, `metadata` and `share`.

pub const account = @import("account.zig");
pub const admin = @import("admin.zig");
pub const agent = @import("agent.zig");
pub const environment = @import("environment.zig");
pub const metadata = @import("metadata.zig");
pub const share = @import("share.zig");

pub const AccountApi = account.AccountApi;
pub const AdminApi = admin.AdminApi;
pub const AgentApi = agent.AgentApi;
pub const EnvironmentApi = environment.EnvironmentApi;
pub const MetadataApi = metadata.MetadataApi;
pub const ShareApi = share.ShareApi;
