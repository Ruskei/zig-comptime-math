// Expression = Term (("+") Term)
// Term       = Exponent ( ("*" | "/") Exponent )*
// Exponent   = Factor ( ("**") Factor )
// Factor     = Primary | "-" Factor
// Primary    = Number / Identifier / "(" Expression ")"
const std = @import("std");

const Expr = union(enum) {
    int: comptime_int,
    identifier: []const u8,
    neg: *const Expr,
    add: struct {
        left: *const Expr,
        right: *const Expr,
    },
    mul: struct {
        left: *const Expr,
        right: *const Expr,
    },
    pow: struct {
        left: *const Expr,
        right: *const Expr,
    },

    fn eval(self: *const Expr, context: anytype) i32 {
        return switch (self.*) {
            .int => |v| v,
            .identifier => |f| @field(context, f),
            .neg => |v| -v.eval(context),
            .add => |bin| bin.left.eval(context) + bin.right.eval(context),
            .mul => |bin| bin.left.eval(context) * bin.right.eval(context),
            .pow => |bin| std.math.pow(i32, bin.left.eval(context), bin.right.eval(context)),
        };
    }
};

const TokenType = enum { Identifier, Number, Add, Star, StarStar, Minus, EOF };

const Token = union(TokenType) {
    Identifier: []const u8,
    Number: i32,
    Add,
    Star,
    StarStar,
    Minus,
    EOF,
};

pub fn parse(comptime str: []const u8) !type {
    comptime var tokens = [1]Token{undefined} ** (str.len + 1); // we can have at most as many tokens as there are characters in the string, + EOF
    {
        var tok_idx: usize = 0;
        var idx: usize = 0;
        while (idx < str.len) {
            const c = str[idx];
            if (c == ' ') {
                idx += 1;
                continue;
            } else if (c == '+') {
                idx += 1;
                tokens[tok_idx] = .Add;
                tok_idx += 1;
                continue;
            } else if (c == '*') {
                idx += 1;
                if (str[idx] == '*') {
                    idx += 1;
                    tokens[tok_idx] = .StarStar;
                } else {
                    tokens[tok_idx] = .Star;
                }
                tok_idx += 1;
                continue;
            } else if (c == '-') {
                idx += 1;
                tokens[tok_idx] = .Minus;
                tok_idx += 1;
                continue;
            } else if (try num(str, &idx)) |tok| {
                tokens[tok_idx] = tok;
                tok_idx += 1;
            } else if (identifier(str, &idx)) |tok| {
                tokens[tok_idx] = tok;
                tok_idx += 1;
            }
        }

        tokens[tok_idx] = .EOF;
    }

    var ti: usize = 0;
    const e: *const Expr = expr(&tokens, &ti);

    return struct {
        pub fn eval(context: anytype) i32 {
            return e.eval(context);
        }
    };
}

fn expr(comptime tokens: []const Token, idx: *usize) *const Expr {
    var running = term(tokens, idx);
    while (match(tokens, idx.*, 1, .Add)) {
        idx.* += 2;
        const right = term(tokens, idx);
        running = &Expr{ .add = .{ .left = running, .right = right } };
    }

    return running;
}

fn term(comptime tokens: []const Token, idx: *usize) *const Expr {
    var running = exponent(tokens, idx);
    while (match(tokens, idx.*, 1, .Star)) {
        idx.* += 2;
        const right = exponent(tokens, idx);
        running = &Expr{ .mul = .{ .left = running, .right = right } };
    }

    return running;
}

fn exponent(comptime tokens: []const Token, idx: *usize) *const Expr {
    var running = factor(tokens, idx);
    while (match(tokens, idx.*, 1, .StarStar)) {
        idx.* += 2;
        const right = factor(tokens, idx);
        running = &Expr{ .pow = .{ .left = running, .right = right } };
    }

    return running;
}

fn factor(comptime tokens: []const Token, idx: *usize) *const Expr {
    if (std.meta.activeTag(tokens[idx.*]) == .Minus) {
        idx.* += 1;
        return &Expr{ .neg = factor(tokens, idx) };
    }

    return primary(tokens, idx);
}

fn primary(comptime tokens: []const Token, idx: *usize) *const Expr {
    return switch (tokens[idx.*]) {
        .Number => |i| &Expr{ .int = i },
        .Identifier => |s| &Expr{ .identifier = s },
        else => expr(tokens, idx),
    };
}

fn match(comptime tokens: []const Token, idx: usize, offset: usize, t: TokenType) bool {
    if (idx + offset >= tokens.len) return false;
    const tok = tokens[idx + offset];
    return switch (tok) {
        .EOF => false,
        else => std.meta.activeTag(tok) == t,
    };
}

fn num(comptime str: []const u8, idx: *usize) !?Token {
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

    return .{ .Number = try std.fmt.parseInt(i32, str[start..idx.*], 10) };
}

fn identifier(comptime str: []const u8, idx: *usize) ?Token {
    const start = idx.*;
    while (idx.* < str.len) {
        const c = str[idx.*];
        if ((idx.* == start and std.ascii.isAlphabetic(c)) or
            (idx.* != start and std.ascii.isAlphanumeric(c)))
        {
            idx.* += 1;
        } else {
            break;
        }
    }

    if (start == idx.*) {
        return null;
    }

    return .{ .Identifier = str[start..idx.*] };
}
