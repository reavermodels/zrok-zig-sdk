//! Root of the SDK test suite.
//!
//! Pulls in the unit tests embedded in the sources plus the integration
//! suite that runs against the in-process mock controller.

test {
    _ = @import("sdk_test.zig");
    _ = @import("mock.zig");
}
