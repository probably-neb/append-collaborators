const std = @import("std");
const Allocator = std.mem.Allocator;

const str8 = []const u8;

const USAGE =
    \\Usage: append-collaborators [REVSETS]... [ -a | --co-author ] [AUTHORS]...
;

pub fn main() !void {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    const arena = arena_state.allocator();
    var args = std.process.args();
    _ = args.next();

    var revisions: std.ArrayList([]const u8) = .empty;
    var authors: std.ArrayList([]const u8) = .empty;

    while (args.next()) |arg| {
        if (arg.len == 0) {
            continue;
        }
        if (std.mem.eql(u8, arg, "--co-author") or std.mem.eql(u8, arg, "-a")) {
            break;
        }
        if (arg[0] == '-') {
            std.debug.print("Invalid argument: {s}\n{s}\n", .{ arg, USAGE });
            return;
        }
        try revisions.append(arena, arg);
    }

    while (args.next()) |arg| {
        if (arg.len == 0) {
            continue;
        }
        try authors.append(arena, arg);
    }

    if (revisions.items.len == 0) {
        std.debug.print("No revisions provided\n{s}\n", .{USAGE});
        return;
    }

    if (authors.items.len == 0) {
        std.debug.print("No authors provided\n{s}\n", .{USAGE});
        return;
    }

    var expanded_revisions = std.ArrayListUnmanaged(str8).empty;
    for (revisions.items) |revision| {
        expand_revisions(arena, &expanded_revisions, &.{revision}) catch |err| {
            std.debug.print("Failed to expand revision {s}: {t}\n", .{ revision, err });
        };
    }

    for (expanded_revisions.items) |revision| {
        append_collaborators(arena, revision, authors.items) catch |err| {
            std.debug.print("Failed to append collaborators to revision {s}: {t}\n", .{ revision, err });
        };
    }
}

fn append_collaborators(alloc: Allocator, revision: str8, authors: []const str8) !void {
    const description = try get_revision_description(alloc, revision);
    var buf: std.Io.Writer.Allocating = .init(alloc);
    try buf.writer.writeAll(description);
    for (authors) |author| {
        try buf.writer.writeByte('\n');
        try fmt_author_as_coauthor(&buf.writer, author);
    }
    _ = try cmd(alloc, &.{ "jj", "describe", revision, "--message", buf.written() });
}

/// Returns stdout
fn cmd(alloc: Allocator, argv: []const str8) !str8 {
    const child = try std.process.Child.run(.{
        .allocator = alloc,
        .argv = argv,
    });
    if (child.term != .Exited or child.term.Exited != 0) {
        std.debug.print("{s}\n", .{child.stderr});
        return error.CommandFailed;
    }
    return child.stdout;
}

fn expand_revisions(alloc: Allocator, expanded: *std.ArrayListUnmanaged(str8), revisions: []const str8) !void {
    for (revisions) |rev| {
        const commit_ids = try cmd(alloc, &.{ "jj", "log", "-r", rev, "--template", "concat(change_id.shortest(), \"\\n\")", "--no-graph" });
        var lines = std.mem.tokenizeScalar(u8, commit_ids, '\n');
        while (lines.next()) |line| {
            try expanded.append(alloc, line);
        }
    }
}

fn get_revision_description(alloc: Allocator, revision: str8) !str8 {
    return cmd(alloc, &.{ "jj", "show", revision, "--template", "description", "--no-patch" });
}

fn fmt_author_as_coauthor(writer: *std.Io.Writer, author: str8) !void {
    try writer.writeAll("Co-Authored-By: ");
    try writer.writeByte(std.ascii.toUpper(author[0]));
    try writer.writeAll(author[1..]);
    try writer.writeAll(" <");
    try writer.writeAll(author);
    try writer.writeAll("@zed.dev>");
}
