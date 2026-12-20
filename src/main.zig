const std = @import("std");
const Io = std.Io;

const NaNdb = @import("NaNdb");

const Str = []const u8;

fn strEq(a: Str, b: Str) bool {
    return std.mem.eql(u8, a, b);
}

fn printLn(comptime fmt: []const u8, args: anytype) void {
    std.debug.print(fmt ++ "\n", args);
}

fn failure(comptime fmt: []const u8, args: anytype) noreturn {
    std.debug.print(fmt ++ "\n", args);
    std.process.exit(1);
}

const Command = union(enum) {
    get: u32,
    set: struct { key: u32, value: Str },

    pub fn debug(self: Command) void {
        switch (self) {
            .get => |key| {
                printLn("get({d})", .{key});
            },
            .set => |data| {
                printLn("set({d}, {s})", data);
            },
        }
    }
};

pub fn main(init: std.process.Init) !void {
    // const arena = init.arena.allocator();

    var args = init.minimal.args.iterate();

    const program = args.next();
    std.debug.assert(program != null);

    const cmd = args.next() orelse {
        failure("No command specified.", .{});
    };

    const command = if (strEq(cmd, "get"))
        parseGet(&args)
    else if (strEq(cmd, "set"))
        parseSet(&args)
    else {
        failure("Unknown command: {s}", .{cmd});
    };

    command.debug();
}

fn parseKey(args: *std.process.Args.Iterator) u32 {
    const key = args.next() orelse {
        failure("Expected a key.", .{});
    };

    const keyInt = std.fmt.parseInt(u32, key, 10) catch {
        failure("Expected a u32 key.", .{});
    };

    return keyInt;
}

fn parseGet(args: *std.process.Args.Iterator) Command {
    return Command{ .get = parseKey(args) };
}

fn parseSet(args: *std.process.Args.Iterator) Command {
    const key = parseKey(args);

    const value = args.next() orelse {
        failure("Expected a value.", .{});
    };

    return Command{ .set = .{ .key = key, .value = value } };
}
