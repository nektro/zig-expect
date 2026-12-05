const std = @import("std");
const nio = @import("nio");

pub fn expect(actual: anytype) Expect(@TypeOf(actual)) {
    return .{ .actual = actual };
}

pub fn Expect(T: type) type {
    return struct {
        actual: T,
        negate: bool = false,

        const info = @typeInfo(T);

        pub fn toEqual(self: *const @This(), expected: T) !void {
            try std.testing.expectEqual(expected, self.actual);
        }

        pub fn toEqualSlice(self: *const @This(), expected: []const std.meta.Elem(T)) !void {
            if (info == .optional) {
                try std.testing.expectEqualSlices(std.meta.Elem(T), expected, self.actual.?);
                return;
            }
            try std.testing.expectEqualSlices(std.meta.Elem(T), expected, self.actual);
        }

        pub fn toEqualString(self: *const @This(), expected: []const u8) !void {
            if (info == .optional) {
                try std.testing.expectEqualStrings(expected, self.actual.?);
                return;
            }
            if (info == .array) {
                try std.testing.expectEqualStrings(expected, &self.actual);
                return;
            }
            try std.testing.expectEqualStrings(expected, self.actual);
        }

        pub fn toEqualStringTransformed(self: *const @This(), expected: []const u8, original: []const u8) !void {
            const diff_index = std.mem.findDiff(u8, self.actual, expected) orelse return;
            if (@inComptime()) {
                @compileError(std.fmt.comptimePrint("\nexpected:\n{s}\nfound:\n{s}\ndifference starts at index {d}", .{ expected, self.actual, diff_index }));
            }
            std.testing.failPrint("\n====== from this input: =========\n", .{});
            std.testing.failPrintWithVisibleNewlines(original);
            std.testing.failPrint("\n====== expected this output: =========\n", .{});
            std.testing.failPrintWithVisibleNewlines(expected);
            std.testing.failPrint("\n======== instead found this: =========\n", .{});
            std.testing.failPrintWithVisibleNewlines(self.actual);
            std.testing.failPrint("\n======================================\n", .{});
            return error.TestExpectedEqual;
        }

        pub fn not(self: *const @This()) Expect(T) {
            return .{
                .actual = self.actual,
                .negate = !self.negate,
            };
        }

        pub fn toBeNull(self: *const @This()) !void {
            if (info == .optional) {
                if (!self.negate) try std.testing.expectEqual(@as(T, null), self.actual);
                if (self.negate) try std.testing.expect(self.actual != null);
                return;
            }
            if (!self.negate) try std.testing.expectEqual(@as(?T, null), self.actual);
            if (self.negate) try std.testing.expect(self.actual != null);
        }

        pub fn toEqualStringSlice(self: *const @This(), expected: []const []const u8) !void {
            if (info == .optional) {
                for (expected, 0..) |e, i| try std.testing.expectEqualStrings(e, self.actual.?[i]);
                return;
            }
            for (expected, 0..) |e, i| try std.testing.expectEqualStrings(e, self.actual[i]);
        }

        pub fn toEqualFmt(self: *const @This(), comptime fmt: []const u8, args: anytype) !void {
            const allocator = std.testing.allocator;
            const expected = try nio.fmt.allocPrint(allocator, fmt, args);
            defer allocator.free(expected);
            return toEqualString(self, expected);
        }

        pub fn toEqualNFmt(self: *const @This(), comptime fmt: []const u8, args: anytype) !void {
            const allocator = std.testing.allocator;
            const expected = try nio.fmt.allocPrint(allocator, fmt, args);
            defer allocator.free(expected);
            return toEqualString(self, expected);
        }
    };
}
