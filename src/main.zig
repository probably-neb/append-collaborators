const std = @import("std");
const lib = @import("lib");

pub fn main() !void {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    const arena = arena_state.allocator();
    var args = std.process.args();
    _ = args.next();

    var revisions: std.ArrayList([]const u8) = .empty;
    var authors: std.ArrayList([]const u8) = .empty;

    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--co-author") or std.mem.eql(u8, arg, "-a")) {
            break;
        }
        try revisions.append(arena, arg);
    }

    while (args.next()) |arg| {
        try authors.append(arena, arg);
    }

    for (revisions.items) |revision| {
        try lib.append_collaborators(arena, revision, authors.items);
    }
}
