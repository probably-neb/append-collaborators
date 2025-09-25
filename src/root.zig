//! By convention, root.zig is the root source file when making a library.
const std = @import("std");
const Allocator = std.mem.Allocator;

const str8 = []const u8;

/// Returns stdout
fn cmd(alloc: Allocator, argv: []const str8) !str8 {
    const child = try std.process.Child.run(.{
        .allocator = alloc,
        .argv = argv,
    });
    return child.stdout;
}

pub fn get_revision_description(alloc: Allocator, revision: str8) !str8 {
    return cmd(alloc, &.{ "jj", "show", revision, "--template", "description", "--no-patch" });
}

pub fn fmt_author_as_coauthor(writer: *std.Io.Writer, author: str8) !void {
    try writer.writeAll("Co-Authored-By: ");
    try writer.writeByte(std.ascii.toUpper(author[0]));
    try writer.writeAll(author[1..]);
    try writer.writeAll(" <");
    try writer.writeAll(author);
    try writer.writeAll("@zed.dev>");
}

pub fn append_collaborators(alloc: Allocator, revision: str8, authors: []const str8) !void {
    const description = try get_revision_description(alloc, revision);
    var buf: std.Io.Writer.Allocating = .init(alloc);
    try buf.writer.writeAll(description);
    for (authors) |author| {
        try buf.writer.writeByte('\n');
        try fmt_author_as_coauthor(&buf.writer, author);
    }
    _ = try cmd(alloc, &.{ "jj", "describe", revision, "--message", buf.written() });
}
