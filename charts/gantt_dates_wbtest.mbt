///|
test "day count of a date starts at zero on 1970-01-01" {
  inspect(
    days_from_civil(1970, 1, 1),
    content=(
      #|0
    ),
  )
  inspect(
    days_from_civil(1969, 12, 31),
    content=(
      #|-1
    ),
  )
  inspect(
    days_from_civil(2000, 3, 1),
    content=(
      #|11017
    ),
  )
  inspect(
    days_from_civil(2024, 2, 29),
    content=(
      #|19782
    ),
  )
  inspect(
    days_from_civil(2024, 3, 1) - days_from_civil(2024, 2, 28),
    content=(
      #|2
    ),
  )
  inspect(
    days_from_civil(2100, 3, 1) - days_from_civil(2100, 2, 28),
    content=(
      #|1
    ),
  )
}

///|
test "date of a day count is the reverse of the day count of a date" {
  debug_inspect(
    civil_from_days(0),
    content=(
      #|(1970, 1, 1)
    ),
  )
  debug_inspect(
    civil_from_days(-1),
    content=(
      #|(1969, 12, 31)
    ),
  )
  debug_inspect(
    civil_from_days(19782),
    content=(
      #|(2024, 2, 29)
    ),
  )
  debug_inspect(
    civil_from_days(days_from_civil(2024, 12, 31) + 1),
    content=(
      #|(2025, 1, 1)
    ),
  )
  for days = -800000; days < 800000; days = days + 997 {
    let (year, month, day) = civil_from_days(days)
    assert_eq(days_from_civil(year, month, day), days)
  }
}

///|
test "date text is read by the tokens of the date format" {
  debug_inspect(
    parse_date("YYYY-MM-DD", "1970-01-02"),
    content=(
      #|Some(1440)
    ),
  )
  debug_inspect(
    parse_date("YYYY-MM-DD HH:mm", "1970-01-01 01:30"),
    content=(
      #|Some(90)
    ),
  )
  debug_inspect(
    parse_date("DD.MM.YY", "02.01.70"),
    content=(
      #|Some(52597440)
    ),
  )
  debug_inspect(
    parse_date("HH:mm", "17:49"),
    content=(
      #|Some(1069)
    ),
  )
  debug_inspect(
    parse_date("YYYY-MM-DD", "1970-13-01"),
    content=(
      #|None
    ),
  )
  debug_inspect(
    parse_date("YYYY-MM-DD", "1970-01-02 extra"),
    content=(
      #|None
    ),
  )
  debug_inspect(
    parse_date("YYYY-MM-DD", "3d"),
    content=(
      #|None
    ),
  )
}

///|
test "month steps keep the day and stop at the end of a shorter month" {
  let date = (time : Double) => civil_from_days(split_time(time).0)
  let from = (year : Int32, month : Int32, day : Int32) => {
    days_from_civil(year, month, day).to_double() * DAY
  }
  debug_inspect(
    date(add_months(from(2024, 1, 31), 1)),
    content=(
      #|(2024, 2, 29)
    ),
  )
  debug_inspect(
    date(add_months(from(2023, 1, 31), 1)),
    content=(
      #|(2023, 2, 28)
    ),
  )
  debug_inspect(
    date(add_months(from(2024, 11, 15), 3)),
    content=(
      #|(2025, 2, 15)
    ),
  )
  debug_inspect(
    date(add_months(from(2024, 3, 15), -3)),
    content=(
      #|(2023, 12, 15)
    ),
  )
  debug_inspect(
    date(add_span(from(2024, 2, 29), Months(12))),
    content=(
      #|(2025, 2, 28)
    ),
  )
}

///|
test "duration text is read as minutes or calendar months" {
  let minutes = (text : String) => {
    match parse_span(text) {
      Some(Minutes(minutes)) => "\{minutes} min"
      Some(Months(months)) => "\{months} months"
      None => "none"
    }
  }
  inspect(
    ["30m", "12h", "3d", "2w", "1.5d", "90s", "2M", "1y", "d", "3x", "3"]
    .map(minutes)
    .join(", "),
    content=(
      #|30 min, 720 min, 4320 min, 20160 min, 2160 min, 1.5 min, 2 months, 12 months, none, none, none
    ),
  )
}
