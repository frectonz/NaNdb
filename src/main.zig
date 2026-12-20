const std = @import("std");
const Io = std.Io;

const NaNdb = @import("NaNdb");

pub fn main() !void {
    std.debug.print("hello world\n", .{});
    std.debug.print("10 + 12 = {d}", .{NaNdb.add(10, 12)});
}
