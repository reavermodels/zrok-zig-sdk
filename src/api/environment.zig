//! Environment API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Request to enable a new environment for the account (`POST /api/v2/enable`).
///
/// Both fields are optional; null fields are omitted from the request body.
pub const EnableRequest = struct {
    /// Optional description for the environment.
    description: ?[]const u8 = null,
    /// Optional host name reported for the environment, defaults to the
    /// system host name in the official tooling.
    host: ?[]const u8 = null,
};

/// Response of a successful enable call.
pub const EnableResponse = struct {
    /// Ziti identity of the new environment; used as `envZId` by other calls.
    identity: []const u8 = "",
    /// Ziti identity configuration as a JSON document, stored by the
    /// official tooling under `~/.zrok2` to bring up the data plane.
    cfg: []const u8 = "",
};

/// Request to disable an environment (`POST /api/v2/disable`).
pub const DisableRequest = struct {
    /// Ziti identity of the environment to disable.
    identity: []const u8,
};

/// Environment lifecycle operations: `enable` and `disable`.
///
/// Access these through [`ZrokClient.environment`](../client.zig.ZrokClient).
pub const EnvironmentApi = struct {
    client: *ZrokClient,

    /// Enables a new environment for the account (`POST /api/v2/enable`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails, the token is invalid or the
    /// controller rejects the request.
    pub fn enable(self: EnvironmentApi, allocator: std.mem.Allocator, body: EnableRequest) ZrokError!std.json.Parsed(EnableResponse) {
        return self.client.send(EnableResponse, allocator, .POST, "enable", body);
    }

    /// Disables an environment identified by its ziti identity
    /// (`POST /api/v2/disable`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the controller rejects it,
    /// for example when the environment is unknown.
    pub fn disable(self: EnvironmentApi, allocator: std.mem.Allocator, identity: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "disable", DisableRequest{
            .identity = identity,
        });
    }
};
