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

pub fn load(gpa: std.mem.Allocator, io: std.Io, db: *Db) !Str {
    const file = std.Io.Dir.cwd().readFileAlloc(io, "db.txt", gpa, .limited(1024)) catch |err|
        switch (err) {
            error.FileNotFound => return "",
            else => return err,
        };
    errdefer gpa.free(file);

    const data = std.mem.trim(u8, file, " \t\r\n");

    if (data.len == 0) {
        return file;
    }

    var lines = std.mem.splitScalar(u8, data, '\n');
    while (lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t\r\n");
        var segments = std.mem.splitSequence(u8, trimmed, ": ");

        const key = segments.next() orelse {
            printLn("Expected a key", .{});
            return error.MissingKey;
        };

        const keyInt = std.fmt.parseInt(u32, key, 10) catch |err| {
            printLn("Expected a u32 key", .{});
            return err;
        };

        const value = segments.next() orelse {
            printLn("Expected a value", .{});
            return error.MissingValue;
        };

        db.put(keyInt, value) catch |err| {
            printLn("Failed to add ({d}, {s})", .{ keyInt, value });
            return err;
        };
    }

    return file;
}

pub fn flush(io: std.Io, db: *Db) !void {
    const file = std.Io.Dir.cwd().createFile(io, "db.txt", .{}) catch |err| {
        printLn("Failed to create db.txt", .{});
        return err;
    };
    defer file.close(io);

    var buffer: [4096]u8 = undefined;
    var writer = file.writer(io, &buffer);
    const w = &writer.interface;

    var it = db.iterator();

    while (it.next()) |entry| {
        const key = entry.key_ptr.*;
        const value = entry.value_ptr.*;

        try w.print("{d:0>10}: {s}\n", .{ key, value });
    }

    try w.flush();
}

pub fn main(init: std.process.Init) u8 {
    var args = init.minimal.args.iterate();
    const cmd = parseCmd(&args) catch return 1;

    const gpa = init.gpa;
    const io = init.io;

    var db = Db.init(gpa);
    defer db.deinit();

    const file = load(gpa, io, &db) catch return 1;
    defer gpa.free(file);

    cmd.debug();
    cmd.execute(&db);

    flush(io, &db) catch return 1;

    return 0;
}

fn parseCmd(args: *std.process.Args.Iterator) !Command {
    const program = args.next();
    std.debug.assert(program != null);

    const cmd = args.next() orelse {
        printLn("No command specified.", .{});
        return error.NoCommand;
    };

    return if (strEq(cmd, "get"))
        try parseGet(args)
    else if (strEq(cmd, "set"))
        try parseSet(args)
    else if (strEq(cmd, "delete"))
        try parseDelete(args)
    else {
        printLn("Unknown command: {s}", .{cmd});
        return error.UnknownCommand;
    };
}

fn parseKey(args: *std.process.Args.Iterator) !u32 {
    const key = args.next() orelse {
        printLn("Expected a key.", .{});
        return error.MissingKey;
    };

    const keyInt = std.fmt.parseInt(u32, key, 10) catch |err| {
        printLn("Expected a u32 key.", .{});
        return err;
    };

    return keyInt;
}

fn parseGet(args: *std.process.Args.Iterator) !Command {
    return Command{ .get = try parseKey(args) };
}

fn parseDelete(args: *std.process.Args.Iterator) !Command {
    return Command{ .delete = try parseKey(args) };
}

fn parseSet(args: *std.process.Args.Iterator) !Command {
    const key = try parseKey(args);

    const value = args.next() orelse {
        printLn("Expected a value.", .{});
        return error.MissingValue;
    };

    return Command{ .set = .{ .key = key, .value = value } };
}
