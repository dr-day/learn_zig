const std = @import("std");
const d = @import("src/date.zig");

const print = std.debug.print;

const TIME_ZONE_OFFSET: i64 = 12 * 60 * 60; //12 hours ahead
const FILE_NAME = "/Users/adam/projects/japanese/data/srs_words.json";

const Word = struct {
    kana: []const u8,
    kanji: []const u8,
    strength: u16,
    reviews: u16,
    failures: u16,
    day: u16,
    month: u16,
    year: u16,
    new: bool = false,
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
        , .{ self.kana, self.kanji, self.strength, self.reviews, self.failures, self.day, self.month, self.year, self.new });
    }

    pub fn set_value_from_key(self: *Word, key: []const u8, value: []const u8) !void {
        if (std.mem.eql(u8, key, "kana")) {
            self.kana = value;
        } else if (std.mem.eql(u8, key, "strength")) {
            self.strength = try std.fmt.parseInt(u16, value, 10);
        } else if (std.mem.eql(u8, key, "kanji")) {
            self.kanji = value;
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
    while (list_loop) |l| {
        l.item.print();
        list_loop = l.next_entry;
    }
}
