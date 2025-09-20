const std = @import("std");

pub fn main() void {
    var foo: [4]u8 = [4]u8{ 1, 2, 3, 4 };
    var foo_slice: []u8 = foo[0..];
    var foo_ptr: [*]u8 = &foo;
    var foo_ptr2 = &foo;

    var foo_slice_from_ptr: []u8 = foo_ptr[0..4];
    const s1: *const [5:0]u8 = "Hello";
    var s2: []const u8 = " world";

    const s3 = [_]u8{ 'a', 'b', 'c' };

    const s4 = &s2;

    const s5: [*]const u8 = &s3;

    foo_slice = foo[1..];
    foo_slice_from_ptr = foo_ptr[0..4];
    std.debug.print("{d}", .{s5[1]});
}
