//! By convention, root.zig is the root source file when making a library.
const std = @import("std");
const Allocator = std.mem.Allocator;

const str8 = []const u8;

/// Returns stdout
fn cmd(alloc: Allocator, argv: []const str8) !str8 {
    const child = std.process.Child.run(.{
        .allocator = alloc,
        .argv = argv,
    });
    return child.stdout;
}
