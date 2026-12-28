const std = @import("std");

/// Build script of `zrok-zig`: a library module, runnable examples and a
/// test suite that runs against an in-process mock of the controller.
pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("zrok", .{
        .root_source_file = b.path("src/lib.zig"),
        .target = target,
        .optimize = optimize,
    });

    // ------------------------------------------------------------------
    // tests: unit tests plus the mock-controller integration suite
    // ------------------------------------------------------------------
    const test_mod = b.createModule(.{
        .root_source_file = b.path("tests/tests.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "zrok", .module = mod },
        },
    });
    const unit_tests = b.addTest(.{ .root_module = test_mod });
    const run_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run tests");
    test_step.dependOn(&run_tests.step);

    // ------------------------------------------------------------------
    // examples, mirroring the runnable examples of the other zrok SDKs
    // ------------------------------------------------------------------
    const examples = [_][]const u8{
        "configuration",
        "overview",
        "environment",
        "share_lifecycle",
    };
    const examples_step = b.step("examples", "Build the examples");
    for (examples) |name| {
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("examples/{s}.zig", .{name})),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "zrok", .module = mod },
                },
            }),
        });
        const install = b.addInstallArtifact(exe, .{});
        examples_step.dependOn(&install.step);
    }
}
