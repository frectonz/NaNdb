const std = @import("std");
const Io = std.Io;

const NaNdb = @import("NaNdb");

const Str = []const u8;
const Db = std.AutoHashMap(u32, Str);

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
    delete: u32,

    pub fn debug(self: Command) void {
        switch (self) {
            .get => |key| {
                printLn("get({d})", .{key});
            },
            .set => |data| {
                printLn("set({d}, {s})", data);
            },
            .delete => |key| {
                printLn("delete({d})", .{key});
            },
        }
    }

    pub fn execute(self: Command, db: *Db) void {
        switch (self) {
            .get => |key| {
                if (db.get(key)) |value| {
                    printLn("{s}", .{value});
                } else {
                    printLn("No value found at `{d}`", .{key});
                }
            },
            .set => |data| {
                db.put(data.key, data.value) catch {
                    printLn("Failed to set `{d}`", .{data.key});
                };
            },
            .delete => |key| {
                if (db.remove(key)) {
                    printLn("Removed `{d}`", .{key});
                } else {
                    printLn("Failed to remove `{d}`", .{key});
                }
            },
        }
    }
};

pub fn main(init: std.process.Init) !void {
    var args = init.minimal.args.iterate();
    const cmd = parseCmd(&args);

    const gpa = init.gpa;
    var db = Db.init(gpa);
    defer db.deinit();

    cmd.debug();
    cmd.execute(&db);
}

fn parseCmd(args: *std.process.Args.Iterator) Command {
    const program = args.next();
    std.debug.assert(program != null);

    const cmd = args.next() orelse {
        failure("No command specified.", .{});
    };

    return if (strEq(cmd, "get"))
        parseGet(args)
    else if (strEq(cmd, "set"))
        parseSet(args)
    else if (strEq(cmd, "delete"))
        parseDelete(args)
    else {
        failure("Unknown command: {s}", .{cmd});
    };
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

fn parseDelete(args: *std.process.Args.Iterator) Command {
    return Command{ .delete = parseKey(args) };
}

fn parseSet(args: *std.process.Args.Iterator) Command {
    const key = parseKey(args);

    const value = args.next() orelse {
        failure("Expected a value.", .{});
    };

    return Command{ .set = .{ .key = key, .value = value } };
}
