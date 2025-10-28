const std = @import("std");

pub const Token = union(enum) {
    Number: struct { value: i32 },
    Add,
};

pub fn lex(str: []const u8, allocator: std.mem.Allocator) !std.ArrayList(Token) {
    var tokens = try std.ArrayList(Token).initCapacity(allocator, 0);
    var idx: usize = 0;

    while (idx < str.len) {
        const c = str[idx];
        if (c == ' ') {
            idx += 1;
            continue;
        } else if (c == '+') {
            idx += 1;
            try tokens.append(allocator, .Add);
            continue;
        } else if (try num(str, &idx)) |tok| {
            try tokens.append(allocator, tok);
        }
    }

    return tokens;
}

fn num(str: []const u8, idx: *usize) !?Token {
    const start = idx.*;
    while (idx.* < str.len) {
        const c = str[idx.*];
        if (std.ascii.isDigit(c)) {
            idx.* += 1;
        } else {
            break;
        }
    }

    if (start == idx.*) {
        return null;
    }

    return .{ .Number = .{ .value = try std.fmt.parseInt(i32, str[start..idx.*], 10) } };
}
