///|
/// Minutes in one day. Points in time are minutes since 1970-01-01 00:00.
const DAY : Double = 1440.0

///|
/// Days from 1970-01-01 to the given date of the Gregorian calendar.
fn days_from_civil(year : Int32, month : Int32, day : Int32) -> Int32 {
  // Count years from March so that the leap day is the last day of a year.
  let y = if month <= 2 { year - 1 } else { year }
  let era = (if y >= 0 { y } else { y - 399 }) / 400
  let year_of_era = y - era * 400
  let day_of_year = (153 * ((month + 9) % 12) + 2) / 5 + day - 1
  let day_of_era = year_of_era * 365 +
    year_of_era / 4 -
    year_of_era / 100 +
    day_of_year
  era * 146097 + day_of_era - 719468
}

///|
/// Year, month (1 to 12) and day (1 to 31) of a day count since 1970-01-01.
fn civil_from_days(days : Int32) -> (Int32, Int32, Int32) {
  let z = days + 719468
  let era = (if z >= 0 { z } else { z - 146096 }) / 146097
  let day_of_era = z - era * 146097
  let year_of_era = (
      day_of_era - day_of_era / 1460 + day_of_era / 36524 - day_of_era / 146096
    ) /
    365
  let day_of_year = day_of_era -
    (365 * year_of_era + year_of_era / 4 - year_of_era / 100)
  let shifted_month = (5 * day_of_year + 2) / 153
  let day = day_of_year - (153 * shifted_month + 2) / 5 + 1
  let month = if shifted_month < 10 {
    shifted_month + 3
  } else {
    shifted_month - 9
  }
  let year = year_of_era + era * 400 + (if month <= 2 { 1 } else { 0 })
  (year, month, day)
}

///|
/// Split a point in time into its day count and the minutes into that day.
fn split_time(time : Double) -> (Int32, Double) {
  let days = (time / DAY).floor()
  (days.to_int(), time - days * DAY)
}

///|
/// Move a point in time by whole calendar months. A day that the target
/// month does not have becomes the last day of that month.
fn add_months(time : Double, months : Int32) -> Double {
  let (days, minutes) = split_time(time)
  let (year, month, day) = civil_from_days(days)
  let index = year * 12 + month - 1 + months
  let target_year = (if index >= 0 { index } else { index - 11 }) / 12
  let target_month = index - target_year * 12 + 1
  let first = days_from_civil(target_year, target_month, 1)
  let length = days_from_civil(
      target_year + target_month / 12,
      target_month % 12 + 1,
      1,
    ) -
    first
  (first + @cmp.minimum(day, length) - 1).to_double() * DAY + minutes
}

///|
/// Length of a task.
priv enum Span {
  Minutes(Double)
  /// Calendar months, used for the `M` and `y` units.
  Months(Int32)
}

///|
/// Point in time that lies `span` after `time`.
fn add_span(time : Double, span : Span) -> Double {
  match span {
    Minutes(minutes) => time + minutes
    Months(months) => add_months(time, months)
  }
}

///|
/// Read a duration such as `3d`, `2w`, `12h`, `30m`, `1.5d`, `2M` or `1y`.
/// Gives `None` when `text` is not a duration.
fn parse_span(text : String) -> Span? {
  let chars = text.to_array()
  let digits = chars
    .search_by(c => !(c.is_ascii_digit() || c == '.'))
    .unwrap_or(chars.length())
  guard digits > 0 else { return None }
  guard @mermaid.parse_double(text[:digits]) is Some(amount) else {
    return None
  }
  match text[digits:] {
    "ms" => Some(Minutes(amount / 60000.0))
    "s" => Some(Minutes(amount / 60.0))
    "m" => Some(Minutes(amount))
    "h" => Some(Minutes(amount * 60.0))
    "d" => Some(Minutes(amount * DAY))
    "w" => Some(Minutes(amount * 7.0 * DAY))
    "M" => Some(Months(amount.round().to_int()))
    "y" => Some(Months((amount * 12.0).round().to_int()))
    _ => None
  }
}

///|
/// Read `text` as a date in the day.js style `format`, for example
/// `YYYY-MM-DD` or `YYYY-MM-DD HH:mm`. The tokens `YYYY`, `YY`, `MM`, `DD`,
/// `HH`, `mm` and `ss` (and their one-letter forms) are numbers; every other
/// character must match exactly. Gives `None` when `text` does not fit.
fn parse_date(format : String, text : String) -> Double? {
  let pattern = format.to_array()
  let chars = text.to_array()
  // Year, month, day, hour, minute, second.
  let fields = [1970, 1, 1, 0, 0, 0]
  let mut at = 0
  let mut index = 0
  while index < pattern.length() {
    let token = pattern[index]
    let mut run = 1
    while index + run < pattern.length() && pattern[index + run] == token {
      run += 1
    }
    let field = "YMDHms".to_array().search(token)
    match field {
      Some(field) => {
        let limit = at + (if token == 'Y' { 4 } else { 2 })
        let start = at
        let mut number = 0
        while at < chars.length() && at < limit && chars[at].is_ascii_digit() {
          number = number * 10 + (chars[at].to_int() - '0')
          at += 1
        }
        guard at > start else { return None }
        fields[field] = if token == 'Y' && run == 2 {
          2000 + number
        } else {
          number
        }
        index += run
      }
      None => {
        guard at < chars.length() && chars[at] == token else { return None }
        at += 1
        index += 1
      }
    }
  }
  guard at == chars.length() else { return None }
  guard fields is [year, month, day, hour, minute, second] else { return None }
  guard month >= 1 && month <= 12 && day >= 1 && day <= 31 else { return None }
  guard hour <= 24 && minute < 60 && second < 60 else { return None }
  Some(
    days_from_civil(year, month, day).to_double() * DAY +
    (hour * 60 + minute).to_double() +
    second.to_double() / 60.0,
  )
}

///|
/// Two-digit text of a number below 100.
fn two_digits(value : Int32) -> String {
  if value < 10 {
    "0\{value}"
  } else {
    "\{value}"
  }
}

///|
const MONTH_NAMES : String = "JanFebMarAprMayJunJulAugSepOctNovDec"

///|
/// English three-letter name of month 1 to 12.
fn month_name(month : Int32) -> String {
  MONTH_NAMES[(month - 1) * 3:month * 3].to_owned()
}

///|
/// Tick positions and their labels for a time axis from `from` to `to`.
/// The step is chosen so that at most seven ticks are shown: clock times
/// are labeled `HH:mm`, midnights `Jan 15`, months `Jan 2024`, years `2024`.
fn time_ticks(from : Double, to : Double) -> Array[(Double, String)] {
  let length = to - from
  let steps = [
    1.0,
    5.0,
    15.0,
    30.0,
    60.0,
    120.0,
    180.0,
    360.0,
    720.0,
    DAY,
    2.0 * DAY,
    7.0 * DAY,
    14.0 * DAY,
  ]
  match steps.search_by(step => length / step <= 6.0) {
    Some(found) => clock_ticks(from, to, steps[found])
    None => {
      let month_steps = [1, 2, 3, 6, 12, 24, 60, 120, 600]
      let average_month = 30.44 * DAY
      let found = month_steps
        .search_by(step => length / (step.to_double() * average_month) <= 6.0)
        .unwrap_or(month_steps.length() - 1)
      month_ticks(from, to, month_steps[found])
    }
  }
}

///|
/// Ticks every `step` minutes. Steps of whole days start at the first
/// midnight; shorter steps fall on round clock times. In a chart longer
/// than a day, a tick at midnight shows the date.
fn clock_ticks(
  from : Double,
  to : Double,
  step : Double,
) -> Array[(Double, String)] {
  let grid = @cmp.minimum(step, DAY)
  let first = (from / grid - 1.0e-9).ceil() * grid
  let ticks : Array[(Double, String)] = []
  for time = first; time <= to + 1.0e-6; time = time + step {
    let (days, minutes) = split_time(time)
    let minute = minutes.round().to_int()
    // A chart of clock times only (`dateFormat HH:mm`) has no dates to show.
    let label = if minute == 0 && to - from > DAY {
      let (_, month, day) = civil_from_days(days)
      "\{month_name(month)} \{day}"
    } else {
      "\{two_digits(minute / 60)}:\{two_digits(minute % 60)}"
    }
    ticks.push((time, label))
  }
  ticks
}

///|
/// Ticks on the first day of every `step`-th month.
fn month_ticks(
  from : Double,
  to : Double,
  step : Int32,
) -> Array[(Double, String)] {
  let (year, month, _) = civil_from_days(split_time(from).0)
  let start = year * 12 + month - 1
  let ticks : Array[(Double, String)] = []
  for index = start - start % step; ; index = index + step {
    let tick_year = index / 12
    let tick_month = index % 12 + 1
    let time = days_from_civil(tick_year, tick_month, 1).to_double() * DAY
    if time > to {
      break
    }
    if time >= from {
      ticks.push(
        (
          time,
          if step >= 12 {
            "\{tick_year}"
          } else {
            "\{month_name(tick_month)} \{tick_year}"
          },
        ),
      )
    }
  }
  ticks
}
