const std = @import("std");
const MASK_1: u8 = 0b1000_0000;
const MASK_2: u8 = 0b1100_0000;
const MASK_3: u8 = 0b1110_0000;
const MASK_4: u8 = 0b1111_0000;
const MASK_5: u8 = 0b1111_1000;

const CJK_UNIFIED_IDEOGRAPHS_START: u32 = 0x4E00;
const CJK_UNIFIED_IDEOGRAPHS_END: u32 = 0x9FF;

pub fn is_kanji(code: u32) bool {
    return (code >= CJK_UNIFIED_IDEOGRAPHS_START and code <= CJK_UNIFIED_IDEOGRAPHS_END);
}

// pub fn Encoder(code: u32, allocator: std.mem.Allocator) []u8 {
// }

const Decoder = struct {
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
}
