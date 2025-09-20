const std = @import("std");
const MASK_1: u8 = 0b1000_0000;
const MASK_2: u8 = 0b1100_0000;
const MASK_3: u8 = 0b1110_0000;
const MASK_4: u8 = 0b1111_0000;
const MASK_5: u8 = 0b1111_1000;

const CJK_UNIFIED_IDEOGRAPHS_START: u32 = 0x4E00;
const CJK_UNIFIED_IDEOGRAPHS_END: u32 = 0x9FFF;
const MAX_UNICODE_VALUE = 0x10FFFF;

pub fn is_kanji(code: u32) bool {
    return (code >= CJK_UNIFIED_IDEOGRAPHS_START and code <= CJK_UNIFIED_IDEOGRAPHS_END);
}

pub fn encode(code: u32, buf: *[4]u8) []u8 {
    std.debug.assert(code <= MAX_UNICODE_VALUE);
    if (code < MASK_1) {
        buf[0] = @intCast(code);
        return buf[0..1];
    } else if (code < 0b111_1111_1111) {
        buf[1] = @intCast((code & ~MASK_2) | MASK_1);
        buf[0] = @intCast(MASK_1 & (code >> 6));
        return buf[0..2];
    } else if (code < 0b1111_1111_1111_1111) {
        buf[2] = @intCast((code & ~MASK_2) | MASK_1);
        buf[1] = @intCast(((code >> 6) & ~MASK_2) | MASK_1);
        buf[0] = @intCast(MASK_3 | (code >> 12));
        return buf[0..3];
    } else {
        buf[3] = @intCast((code & ~MASK_2) | MASK_1);
        buf[2] = @intCast(((code >> 6) & ~MASK_2) | MASK_1);
        buf[1] = @intCast(((code >> 12) & ~MASK_2) | MASK_1);
        buf[0] = @intCast(MASK_4 | (code >> 18));
        return buf[0..4];
    }
}

pub const Decoder = struct {
    index: u16,
    string: []const u8,
    pub fn new(string: []const u8) Decoder {
        return Decoder{ .index = 0, .string = string };
    }

    // should really check index can be advanced and raise error if not.
    pub fn next(self: *Decoder) ?u32 {
        if (self.index >= self.string.len) {
            return null;
        }

        const c1: u32 = self.string[self.index];
        if (c1 & MASK_1 == 0) {
            self.index += 1;
            return c1;
        } else if (c1 & MASK_3 == MASK_2) { // 2 byte sequence
            const c2: u32 = self.string[self.index + 1];
            self.index += 2;
            return ((c2 & ~MASK_3) << 6) + (c2 & ~MASK_2);
        } else if (c1 & MASK_4 == MASK_3) { //3 byte sequence
            const c2: u32 = self.string[self.index + 1];
            const c3: u32 = self.string[self.index + 2];
            self.index += 3;
            return ((c1 & ~MASK_4) << 12) + ((c2 & ~MASK_2) << 6) + (c3 & ~MASK_2);
        } else if (c1 & MASK_5 == MASK_4) { //4 byte sequence
            const c2: u32 = self.string[self.index + 1];
            const c3: u32 = self.string[self.index + 2];
            const c4: u32 = self.string[self.index + 3];
            self.index += 4;
            return ((c1 & ~MASK_5) << 18) + ((c2 & ~MASK_2) << 12) + ((c3 & ~MASK_2) << 6) + (c4 & ~MASK_2);
        } else {
            return null; //add error
        }
    }
};

test "decoder" {
    const unicode_str = "ᄀめa時🚀";
    var decoder = Decoder.new(unicode_str);
    const expected = [_]u32{ 0x1100, 0x3081, 0x61, 0x6642, 0x1f680 };
    var results = [_]u32{0} ** 5;

    var i: u8 = 0;
    while (i < 5) : (i += 1) {
        results[i] = decoder.next().?;
    }
    try std.testing.expectEqual(expected, results);
}
pub fn main() void {
    const ascii: []const u8 = "abczABCZ";
    const kanji = "特色";
    const other = "ᄀめa時🚀";
    var decoder = Decoder.new(ascii);

    while (decoder.next()) |code| {
        std.debug.print("{d},", .{code});
    }
    decoder = Decoder.new(kanji);

    while (decoder.next()) |code| {
        std.debug.print("{x},", .{code});
    }
    decoder = Decoder.new(other);

    while (decoder.next()) |code| {
        std.debug.print("{x},", .{code});
    }

    // const expected = [_]u32{ 0x1100, 0x3081, 0x61, 0x6642, 0x1f680 };
    var buf = [4]u8{ 'a', 'b', 'c', 'd' };
    std.debug.print("{s}\n", .{encode(0x63, &buf)});
    std.debug.print("{s}\n", .{encode(0x6642, &buf)});
    std.debug.print("{s}\n", .{encode(0x1f680, &buf)});
    std.debug.print("{b}\n", .{encode(0x1100, &buf)[2]});
}
