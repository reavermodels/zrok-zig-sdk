//! Error handling for the zrok API client.

/// Error set returned by every SDK operation.
///
/// Transport, decoding and controller errors share one set, mirroring the
/// other zrok SDKs. When the controller rejects a request (`error.Api`), the
/// HTTP status, the reported error code and the message are kept in the
/// client's `lastApiError()` detail.
pub const ZrokError = error{
    /// The controller endpoint could not be parsed as a valid URL.
    InvalidEndpoint,
    /// The HTTP request failed at the transport level (DNS, connect, TLS, ...).
    Http,
    /// The response body did not match the expected schema.
    Decode,
    /// A typed response was expected, but the controller returned an empty body.
    EmptyResponse,
    /// The controller rejected the request with a non-success HTTP status.
    Api,
    OutOfMemory,
};

/// Details of a controller rejection, as kept by
/// [`ZrokClient.lastApiError`](ZrokClient).
pub const ApiError = struct {
    /// HTTP status code returned by the controller.
    status: u16 = 0,
    /// Machine-readable error code reported by the controller, when present.
    code: ?i64 = null,
    /// Human-readable error message reported by the controller.
    message: []const u8 = "",
};

/// Formats an error with the controller details when available, mirroring
/// the display of the other zrok SDKs.
pub fn describe(err: ZrokError) []const u8 {
    return switch (err) {
        error.InvalidEndpoint => "invalid controller endpoint",
        error.Http => "http request failed",
        error.Decode => "failed to decode response body",
        error.EmptyResponse => "unexpected empty response body",
        error.OutOfMemory => "out of memory",
        error.Api => "zrok api error",
    };
}

const std_unused = @import("std");
comptime {
    _ = std_unused;
}
