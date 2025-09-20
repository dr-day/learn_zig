// DATE
pub const Date = struct { year: u16, month: u8, day: u8 };
pub const Time = struct { hour: u8, minute: u8, second: u8 };
pub const SECONDS_IN_DAY: i64 = 60 * 60 * 24;

const DateError = error{
    before_epoch,
};

fn leap_year(year: u16) bool {
    return (((year % 4 == 0) and (year % 100 != 0)) or (year % 400 == 0));
}

fn prior_leap_years(year: u16) u16 {
    const prior_year = year - 1;
    return prior_year / 4 - prior_year / 100 + prior_year / 400;
}

pub fn date_to_timestamp(date: Date) i64 {
    var month_days = [12]i64{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
    if (leap_year(date.year)) month_days[1] = 29;

    var days: i64 = (date.year - 1970) * 365;
    // add any leap years that occured since the epoch
    days += prior_leap_years(date.year);
    days -= prior_leap_years(1970);

    var month_index: u8 = 0;
    while (month_index < date.month - 1) : (month_index += 1) {
        days += month_days[month_index];
    }
    days += date.day - 1;
    return days * SECONDS_IN_DAY;
}

fn days_in_year(year: u16) i64 {
    if (leap_year(year)) {
        return 366;
    } else {
        return 365;
    }
}

pub fn date_from_timestamp(timestamp: i64) DateError!Date {
    if (timestamp < 0) return DateError.before_epoch;
    const days_since_epoch = @divTrunc(timestamp, SECONDS_IN_DAY);

    var month_days = [12]i64{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };

    var year: u16 = 1970;
    var days_remaining = days_since_epoch + 1; //want 1/1/1970 to be day 1 not 0
    while (days_remaining > days_in_year(year)) {
        year += 1;
        days_remaining -= days_in_year(year);
    }
    var month_index: u8 = 0;
    if (leap_year(year)) {
        month_days[1] = 29;
    }
    while (days_remaining > month_days[month_index]) {
        days_remaining -= month_days[month_index];
        month_index += 1;
    }
    return Date{ .day = @intCast(days_remaining), .month = month_index + 1, .year = year };
}

pub fn time_from_timestamp(timestamp: i64) Time {
    var remaining_seconds: u64 = @intCast(@rem(timestamp, SECONDS_IN_DAY));
    const hour: u8 = @intCast(@divFloor(remaining_seconds, 60 * 60));
    remaining_seconds = @rem(remaining_seconds, 60 * 60);
    const minute: u8 = @intCast(@divFloor(remaining_seconds, 60));
    const second: u8 = @intCast(@divFloor(remaining_seconds, 60));
    return Time{ .hour = hour, .minute = minute, .second = second };
}
