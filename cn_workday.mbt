/// cn-workday：中国大陆法定节假日与调休工作日查询库。
///
/// 数据来源（国务院办公厅节假日安排通知）：
/// - 2026 年：国办发明电〔2025〕7号，2025-11-04 发布
/// - 2027 年：国办发明电〔2026〕10号，2026-11-05 发布
///
/// 只覆盖通知已公布的年份。未覆盖年份的查询返回 `None`，
/// 而不是用周末规则猜测——调休安排没有固定公式，猜错比不知道更糟。

///|
/// 一个公历日期。构造时请用 `Date::new` 或 `parse_date` 做合法性校验。
#derive(Eq, Debug)
pub(all) struct Date {
  year : Int32
  month : Int32
  day : Int32
}

///|
/// 某一天在中国大陆的性质。
#derive(Eq, Debug)
pub(all) enum DayKind {
  /// 普通工作日（周一至周五，且不在放假区间内）
  Workday
  /// 普通周末（周六/周日，且不是调休上班日）
  Weekend
  /// 法定节假日放假区间内，载荷为节日名，如 "春节"
  Holiday(String)
  /// 调休上班日：周末被通知改为上班
  MakeupWorkday
}

///|
/// 已内置官方数据的年份。
pub fn supported_years() -> Array[Int32] {
  [2026, 2027]
}

///|
fn is_leap(year : Int32) -> Bool {
  year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

///|
fn days_in_month(year : Int32, month : Int32) -> Int32 {
  match month {
    1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
    4 | 6 | 9 | 11 => 30
    2 => if is_leap(year) { 29 } else { 28 }
    _ => 0
  }
}

///|
/// 构造日期；年月日不合法时返回 `None`。
pub fn Date::new(year : Int32, month : Int32, day : Int32) -> Date? {
  if year < 1 || month < 1 || month > 12 {
    return None
  }
  if day < 1 || day > days_in_month(year, month) {
    return None
  }
  Some({ year, month, day, })
}

///|
/// 解析 "2027-02-14" 形式的日期字符串；格式或日期不合法时返回 `None`。
pub fn parse_date(s : String) -> Date? {
  if s.length() != 10 || s[4] != '-' || s[7] != '-' {
    return None
  }
  fn digit(c : UInt16) -> Int32? {
    let v = c.to_int() - 48
    if v < 0 || v > 9 {
      None
    } else {
      Some(v)
    }
  }
  let nums : Array[Int32] = []
  for i in [0, 1, 2, 3, 5, 6, 8, 9] {
    match digit(s[i]) {
      Some(v) => nums.push(v)
      None => return None
    }
  }
  let year = nums[0] * 1000 + nums[1] * 100 + nums[2] * 10 + nums[3]
  let month = nums[4] * 10 + nums[5]
  let day = nums[6] * 10 + nums[7]
  Date::new(year, month, day)
}

///|
fn pad2(n : Int32) -> String {
  if n < 10 {
    "0\{n}"
  } else {
    "\{n}"
  }
}

///|
/// 格式化为 "2027-02-14"。
pub fn format_date(d : Date) -> String {
  "\{d.year}-\{pad2(d.month)}-\{pad2(d.day)}"
}

///|
/// 距离 1970-01-01 的天数（Howard Hinnant 的 days-from-civil 算法）。
fn days_from_civil(d : Date) -> Int32 {
  let y = if d.month <= 2 { d.year - 1 } else { d.year }
  let era = (if y >= 0 { y } else { y - 399 }) / 400
  let yoe = y - era * 400
  let mp = if d.month > 2 { d.month - 3 } else { d.month + 9 }
  let doy = (153 * mp + 2) / 5 + d.day - 1
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe - 719468
}

///|
fn civil_from_days(z0 : Int32) -> Date {
  let z = z0 + 719468
  let era = (if z >= 0 { z } else { z - 146096 }) / 146097
  let doe = z - era * 146097
  let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
  let y = yoe + era * 400
  let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
  let mp = (5 * doy + 2) / 153
  let day = doy - (153 * mp + 2) / 5 + 1
  let month = if mp < 10 { mp + 3 } else { mp - 9 }
  let year = if month <= 2 { y + 1 } else { y }
  { year, month, day, }
}

///|
/// 星期几：0 = 周日，1 = 周一，……，6 = 周六。
pub fn weekday(d : Date) -> Int32 {
  // 1970-01-01 是周四（4）。
  let w = (days_from_civil(d) + 4) % 7
  if w < 0 {
    w + 7
  } else {
    w
  }
}

///|
/// 日期加减天数（n 可为负）。
pub fn add_days(d : Date, n : Int32) -> Date {
  civil_from_days(days_from_civil(d) + n)
}

///|
/// 两个日期相差的天数：`diff_days(a, b)` = a - b。
pub fn diff_days(a : Date, b : Date) -> Int32 {
  days_from_civil(a) - days_from_civil(b)
}

///|
priv struct HolidayRange {
  name : String
  start : Date
  finish : Date
}

///|
fn d(year : Int32, month : Int32, day : Int32) -> Date {
  { year, month, day, }
}

///|
/// 某年的放假区间表；年份未覆盖时返回空数组。
fn holiday_ranges(year : Int32) -> Array[HolidayRange] {
  match year {
    2026 =>
      [
        { name: "元旦", start: d(2026, 1, 1), finish: d(2026, 1, 3), },
        { name: "春节", start: d(2026, 2, 15), finish: d(2026, 2, 23), },
        { name: "清明节", start: d(2026, 4, 4), finish: d(2026, 4, 6), },
        { name: "劳动节", start: d(2026, 5, 1), finish: d(2026, 5, 5), },
        { name: "端午节", start: d(2026, 6, 19), finish: d(2026, 6, 21), },
        { name: "中秋节", start: d(2026, 9, 25), finish: d(2026, 9, 27), },
        { name: "国庆节", start: d(2026, 10, 1), finish: d(2026, 10, 7), },
      ]
    2027 =>
      [
        { name: "元旦", start: d(2027, 1, 1), finish: d(2027, 1, 3), },
        { name: "春节", start: d(2027, 2, 5), finish: d(2027, 2, 13), },
        { name: "清明节", start: d(2027, 4, 3), finish: d(2027, 4, 5), },
        { name: "劳动节", start: d(2027, 5, 1), finish: d(2027, 5, 5), },
        { name: "端午节", start: d(2027, 6, 9), finish: d(2027, 6, 9), },
        { name: "中秋节", start: d(2027, 9, 15), finish: d(2027, 9, 15), },
        { name: "国庆节", start: d(2027, 10, 1), finish: d(2027, 10, 7), },
      ]
    _ => []
  }
}

///|
/// 某年的调休上班日表；年份未覆盖时返回空数组。
fn makeup_days(year : Int32) -> Array[Date] {
  match year {
    2026 =>
      [
        d(2026, 1, 4),
        d(2026, 2, 14),
        d(2026, 2, 28),
        d(2026, 5, 9),
        d(2026, 9, 20),
        d(2026, 10, 10),
      ]
    2027 =>
      [
        d(2027, 1, 31),
        d(2027, 2, 14),
        d(2027, 5, 8),
        d(2027, 9, 26),
        d(2027, 10, 9),
      ]
    _ => []
  }
}

///|
fn is_supported(d : Date) -> Bool {
  d.year == 2026 || d.year == 2027
}

///|
/// 判断某一天的性质。年份未覆盖（非 2026/2027）时返回 `None`。
pub fn classify(date : Date) -> DayKind? {
  if !is_supported(date) {
    return None
  }
  for r in holiday_ranges(date.year) {
    if diff_days(date, r.start) >= 0 && diff_days(date, r.finish) <= 0 {
      return Some(Holiday(r.name))
    }
  }
  for m in makeup_days(date.year) {
    if date == m {
      return Some(MakeupWorkday)
    }
  }
  let w = weekday(date)
  if w == 0 || w == 6 {
    Some(Weekend)
  } else {
    Some(Workday)
  }
}

///|
/// 是否为工作日（含调休上班日）。年份未覆盖时返回 `None`。
pub fn is_workday(date : Date) -> Bool? {
  match classify(date) {
    Some(Workday) | Some(MakeupWorkday) => Some(true)
    Some(_) => Some(false)
    None => None
  }
}

///|
/// 是否在法定节假日放假区间内。年份未覆盖时返回 `None`。
pub fn is_holiday(date : Date) -> Bool? {
  match classify(date) {
    Some(Holiday(_)) => Some(true)
    Some(_) => Some(false)
    None => None
  }
}

///|
/// 若在放假区间内，返回节日名；否则返回 `None`。
pub fn holiday_name(date : Date) -> String? {
  match classify(date) {
    Some(Holiday(name)) => Some(name)
    _ => None
  }
}

///|
/// 某年全部放假区间：(节日名, 起始日, 结束日)。年份未覆盖时返回 `None`。
pub fn holidays_in_year(year : Int32) -> Array[(String, Date, Date)]? {
  if year != 2026 && year != 2027 {
    return None
  }
  let out : Array[(String, Date, Date)] = []
  for r in holiday_ranges(year) {
    out.push((r.name, r.start, r.finish))
  }
  Some(out)
}

///|
/// 某年全部调休上班日。年份未覆盖时返回 `None`。
pub fn makeup_workdays_in_year(year : Int32) -> Array[Date]? {
  if year != 2026 && year != 2027 {
    return None
  }
  Some(makeup_days(year))
}

///|
/// 严格晚于 `date` 的下一个工作日。
/// 若跨入未覆盖年份（2028 年起）则返回 `None`。
pub fn next_workday(date : Date) -> Date? {
  let mut cur = add_days(date, 1)
  while true {
    match is_workday(cur) {
      Some(true) => return Some(cur)
      Some(false) => cur = add_days(cur, 1)
      None => return None
    }
  }
  None
}

///|
/// 从 `date` 出发跳过 n 个工作日（n 为正向后、为负向前、为 0 返回原日期）。
/// 途中跨入未覆盖年份时返回 `None`。
pub fn add_workdays(date : Date, n : Int32) -> Date? {
  if n == 0 {
    return Some(date)
  }
  let step = if n > 0 { 1 } else { -1 }
  let mut remaining = if n > 0 { n } else { -n }
  let mut cur = date
  while remaining > 0 {
    cur = add_days(cur, step)
    match is_workday(cur) {
      Some(true) => remaining = remaining - 1
      Some(false) => ()
      None => return None
    }
  }
  Some(cur)
}

///|
/// 闭区间 [start, end] 内的工作日数（含调休上班日）。
/// start 晚于 end、或区间跨入未覆盖年份时返回 `None`。
pub fn count_workdays(start : Date, end : Date) -> Int32? {
  if diff_days(end, start) < 0 {
    return None
  }
  let mut count = 0
  let mut cur = start
  while diff_days(end, cur) >= 0 {
    match is_workday(cur) {
      Some(true) => count = count + 1
      Some(false) => ()
      None => return None
    }
    cur = add_days(cur, 1)
  }
  Some(count)
}
