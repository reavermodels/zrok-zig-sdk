//! Account API operations.

const std = @import("std");
const client_mod = @import("../client.zig");
const ZrokClient = client_mod.ZrokClient;
const ZrokError = client_mod.ZrokError;

/// Request to change the account password (`POST /api/v2/changePassword`).
pub const ChangePasswordRequest = struct {
    /// Email address of the account.
    email: []const u8,
    /// Current password.
    oldPassword: []const u8,
    /// New password.
    newPassword: []const u8,
};

/// Invitation request (`POST /api/v2/invite`).
pub const InviteRequest = struct {
    /// Email address to invite.
    email: []const u8,
    /// Invite token, required by services configured with
    /// `requiresInviteToken`.
    inviteToken: ?[]const u8 = null,
};

/// Login request (`POST /api/v2/login`).
pub const LoginRequest = struct {
    /// Email address of the account.
    email: []const u8,
    /// Password of the account.
    password: []const u8,
};

/// Request to regenerate the account token (`POST /api/v2/regenerateAccountToken`).
pub const RegenerateAccountTokenRequest = struct {
    /// Email address of the account.
    emailAddress: []const u8,
};

/// Response with the regenerated account token.
pub const RegenerateAccountTokenResponse = struct {
    /// The new account token.
    accountToken: []const u8 = "",
};

/// Registration request (`POST /api/v2/register`).
pub const RegisterRequest = struct {
    /// Registration token received by email after an invitation.
    registerToken: []const u8,
    /// New password for the account.
    password: []const u8,
};

/// Response with the account token of the freshly registered account.
pub const RegisterResponse = struct {
    /// The account token used to authenticate API calls.
    accountToken: []const u8 = "",
};

/// Password reset request (`POST /api/v2/resetPassword`).
pub const ResetPasswordRequest = struct {
    /// Reset token received by email.
    resetToken: []const u8,
    /// New password for the account.
    password: []const u8,
};

/// Password reset request creation (`POST /api/v2/resetPasswordRequest`).
///
/// Named after the `resetPasswordRequest` operation to match the generated
/// clients of the official SDKs.
pub const ResetPasswordRequestRequest = struct {
    /// Email address of the account.
    emailAddress: []const u8,
};

/// Registration token verification request (`POST /api/v2/verify`).
pub const VerifyRequest = struct {
    /// Registration token received by email.
    registerToken: []const u8,
};

/// Response with the email address of a registration token.
pub const VerifyResponse = struct {
    /// Email address the registration token was issued to.
    email: []const u8 = "",
};

/// Account operations: invitations, login, registration and password
/// management.
///
/// Access these through [`ZrokClient.account`](../client.zig.ZrokClient).
pub const AccountApi = struct {
    client: *ZrokClient,

    /// Changes the password of an authenticated account
    /// (`POST /api/v2/changePassword`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the old password is wrong.
    pub fn changePassword(self: AccountApi, allocator: std.mem.Allocator, body: ChangePasswordRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "changePassword", body);
    }

    /// Invites a new account (`POST /api/v2/invite`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails, the invitation already exists
    /// or the service requires an invite token that was not provided.
    pub fn invite(self: AccountApi, allocator: std.mem.Allocator, body: InviteRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "invite", body);
    }

    /// Logs in with email and password (`POST /api/v2/login`).
    ///
    /// Returns the account token, which can be used with `setToken`.
    ///
    /// # Errors
    ///
    /// Returns an error if the credentials are invalid.
    pub fn login(self: AccountApi, allocator: std.mem.Allocator, body: LoginRequest) ZrokError!std.json.Parsed([]const u8) {
        return self.client.send([]const u8, allocator, .POST, "login", body);
    }

    /// Regenerates the account token of an authenticated account
    /// (`POST /api/v2/regenerateAccountToken`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails or the account is unknown.
    pub fn regenerateAccountToken(self: AccountApi, allocator: std.mem.Allocator, body: RegenerateAccountTokenRequest) ZrokError!std.json.Parsed(RegenerateAccountTokenResponse) {
        return self.client.send(RegenerateAccountTokenResponse, allocator, .POST, "regenerateAccountToken", body);
    }

    /// Registers a new account from a registration token (`POST /api/v2/register`).
    ///
    /// # Errors
    ///
    /// Returns an error if the registration token is unknown or expired.
    pub fn register(self: AccountApi, allocator: std.mem.Allocator, body: RegisterRequest) ZrokError!std.json.Parsed(RegisterResponse) {
        return self.client.send(RegisterResponse, allocator, .POST, "register", body);
    }

    /// Resets the account password from a reset token
    /// (`POST /api/v2/resetPassword`).
    ///
    /// # Errors
    ///
    /// Returns an error if the reset token is unknown or expired.
    pub fn resetPassword(self: AccountApi, allocator: std.mem.Allocator, body: ResetPasswordRequest) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "resetPassword", body);
    }

    /// Requests a password reset email for an account
    /// (`POST /api/v2/resetPasswordRequest`).
    ///
    /// # Errors
    ///
    /// Returns an error if the request fails.
    pub fn resetPasswordRequest(self: AccountApi, allocator: std.mem.Allocator, email: []const u8) ZrokError!void {
        return self.client.sendEmpty(allocator, .POST, "resetPasswordRequest", ResetPasswordRequestRequest{
            .emailAddress = email,
        });
    }

    /// Verifies a registration token before registering (`POST /api/v2/verify`).
    ///
    /// Returns the email address the token was issued to.
    ///
    /// # Errors
    ///
    /// Returns an error if the registration token is unknown.
    pub fn verify(self: AccountApi, allocator: std.mem.Allocator, register_token: []const u8) ZrokError!std.json.Parsed(VerifyResponse) {
        return self.client.send(VerifyResponse, allocator, .POST, "verify", VerifyRequest{
            .registerToken = register_token,
        });
    }
};
