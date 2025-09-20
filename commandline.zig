const std = @import("std");
const d = @import("src/date.zig");
const unicode = @import("src/unicode.zig");

const print = std.debug.print;

const TIME_ZONE_OFFSET: i64 = 12 * 60 * 60; //12 hours ahead
const FILE_NAME = "/Users/adam/projects/japanese/data/srs_words.json";
const MAX_TEXT_LENGTH = 40;
const Word = struct {
    kana: [MAX_TEXT_LENGTH]u8 = [_]u8{0} ** MAX_TEXT_LENGTH,
    kanji: [MAX_TEXT_LENGTH]u8 = [_]u8{0} ** MAX_TEXT_LENGTH,
    strength: u16 = 0,
    reviews: u16 = 0,
    failures: u16 = 0,
    day: u16 = 0,
    month: u16 = 0,
    year: u16 = 0,
    new: bool = false,
    pub fn get_kana(self: *Word) []u8 {
        const len = std.mem.indexOf(u8, &self.kana, "\x00") orelse MAX_TEXT_LENGTH;
        return self.kana[0..len];
    }
    pub fn get_kanji(self: *Word) []u8 {
        const len = std.mem.indexOf(u8, &self.kanji, "\x00") orelse MAX_TEXT_LENGTH;
        return self.kanji[0..len];
    }
    fn print(self: *Word) void {
        std.debug.print(
            \\"kana": "{s}",
            \\"kanji": "{s}",
            \\"strength": {d},
            \\"reviews": {d},
            \\"failures": {d},
            \\"day": {d},
            \\"month": {d},
            \\"year": {d},
            \\"new": {},
            \\
        , .{ self.get_kana(), self.get_kanji(), self.strength, self.reviews, self.failures, self.day, self.month, self.year, self.new });
    }

    pub fn set_value_from_key(self: *Word, key: []const u8, value: []const u8) !void {
        if (std.mem.eql(u8, key, "kana")) {
            std.debug.assert(value.len <= MAX_TEXT_LENGTH);
            @memcpy(self.kana[0..(value.len)], value);
        } else if (std.mem.eql(u8, key, "strength")) {
            self.strength = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "kanji")) {
            std.debug.assert(value.len <= MAX_TEXT_LENGTH);
            @memcpy(self.kanji[0..(value.len)], value);
        } else if (std.mem.eql(u8, key, "reviews")) {
            self.reviews = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "failures")) {
            self.failures = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "day")) {
            self.day = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "month")) {
            self.month = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "year")) {
            self.year = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "new")) {
            self.new = std.mem.eql(u8, value, "true");
        }
    }
};

const Entry = struct {
    item: Word,
    next_entry: ?*Entry = null,
    pub fn create(allocator: std.mem.Allocator) !*Entry {
        var self: *Entry = try allocator.create(Entry);
        self.item = Word{};
        self.next_entry = null;
        return self;
    }
};

const List = struct {
    head: ?*Entry = null,
    tail: ?*Entry = null,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) List {
        return List{
            .allocator = allocator,
        };
    }

    pub fn append(self: *List) !*Entry {
        const entry = try Entry.create(self.allocator);
        if (self.tail) |t| { // list not empty
            t.next_entry = entry;
            self.tail = entry;
        } else {
            self.head = entry;
            self.tail = entry;
        }
        return entry;
    }
};

pub fn main() !void {
    var args = std.process.args();
    while (args.next()) |arg| {
        print("{s}\n", .{arg});
    }

    const current_time: i64 = std.time.timestamp() + TIME_ZONE_OFFSET;
    const current_date = try d.date_from_timestamp(current_time);
    const time: d.Time = d.time_from_timestamp(current_time);

    print("Current Date {d:02}/{d:02}/{d:04}\n", .{ current_date.day, current_date.month, current_date.year });
    print("Current Time: {d:02}:{d:02}:{d:02}\n", .{ time.hour, time.minute, time.second });

    const date1 = d.Date{ .day = 16, .month = 9, .year = 2025 };
    const date2 = d.Date{ .day = 15, .month = 9, .year = 2024 };
    const days_difference = d.date_to_timestamp(date1) - d.date_to_timestamp(date2);
    print("{d}\n", .{@divFloor(days_difference, d.SECONDS_IN_DAY)});

    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var list = List.init(allocator);
    // Read data file
    var file = try std.fs.cwd().openFile(FILE_NAME, .{});
    defer file.close();
    var buffer: [4096]u8 = undefined;
    var file_reader = file.reader(&buffer);
    while (true) {
        //word records all end with }
        const record = file_reader.interface.takeDelimiterInclusive('}') catch |err| {
            if (err == std.Io.Reader.DelimiterError.EndOfStream) {
                break;
            } else {
                return err;
            }
        };
        // DelimiterErrors are ReadFailed,EndOfStream,StreamTooLong,

        //create a new word from the data
        var lines = std.mem.tokenizeAny(u8, record, "\n");
        const entry = try list.append();
        var new_word: *Word = &entry.item;
        while (lines.next()) |line| {
            if (std.mem.indexOf(u8, line, ":")) |position| {
                var key = line[0..position];
                var value = line[position..];
                key = std.mem.trim(u8, key, " \"");
                value = std.mem.trim(u8, value, ":, ");
                value = std.mem.trim(u8, value, "\"");
                try new_word.set_value_from_key(key, value);
            }
        }
    }
    var list_loop = list.head;
    var word_count: u16 = 0;
    var kanji_map = std.AutoHashMap(u32, void).init(allocator);
    while (list_loop) |l| {
        // l.item.print();
        list_loop = l.next_entry;
        word_count += 1;
        var decoder = unicode.Decoder.new(&l.item.kanji);
        while (decoder.next()) |code| {
            if (unicode.is_kanji(code)) {
                try kanji_map.put(code, {});
            }
        }
    }
    print("Number if words: {}\n", .{word_count});
    print("Number if kanji: {}\n", .{kanji_map.count()});
    var kanji_iterator = kanji_map.keyIterator();
    while (kanji_iterator.next()) |key| {
        var buf = [_]u8{0} ** 4;
        print("{s}", .{unicode.encode(key.*, &buf)});
    }
}
