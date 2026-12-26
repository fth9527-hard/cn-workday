///|
test "date validation and parsing" {
  assert_true(Date::new(2027, 2, 14) is Some(_))
  assert_true(Date::new(2027, 2, 29) is None) // 2027 非闰年
  assert_true(Date::new(2028, 2, 29) is Some(_)) // 2028 闰年
  assert_true(Date::new(2027, 13, 1) is None)
  assert_true(parse_date("2027-02-14") == Date::new(2027, 2, 14))
  assert_true(parse_date("2027/02/14") is None)
  assert_true(parse_date("2027-2-14") is None)
  assert_true(parse_date("abcd-ef-gh") is None)
  assert_eq(format_date(d(2027, 2, 5)), "2027-02-05")
}

///|
test "weekday and date arithmetic" {
  // 2026-01-01 周四，2027-02-14 周日（春节调休上班日）
  assert_eq(weekday(d(2026, 1, 1)), 4)
  assert_eq(weekday(d(2027, 2, 14)), 0)
  assert_eq(add_days(d(2026, 12, 31), 1), d(2027, 1, 1))
  assert_eq(add_days(d(2027, 3, 1), -1), d(2027, 2, 28))
  assert_eq(diff_days(d(2027, 1, 1), d(2026, 1, 1)), 365)
}

///|
test "classify 2026" {
  assert_eq(classify(d(2026, 1, 1)), Some(Holiday("元旦")))
  assert_eq(classify(d(2026, 1, 4)), Some(MakeupWorkday)) // 周日上班
  assert_eq(classify(d(2026, 2, 16)), Some(Holiday("春节"))) // 除夕
  assert_eq(classify(d(2026, 2, 24)), Some(Workday))
  assert_eq(classify(d(2026, 10, 10)), Some(MakeupWorkday)) // 周六上班
  assert_eq(classify(d(2026, 12, 26)), Some(Weekend)) // 周六
  assert_eq(classify(d(2026, 12, 28)), Some(Workday)) // 周一
}

///|
test "classify 2027" {
  assert_eq(classify(d(2027, 2, 5)), Some(Holiday("春节"))) // 除夕
  assert_eq(classify(d(2027, 2, 13)), Some(Holiday("春节"))) // 正月初八
  assert_eq(classify(d(2027, 2, 14)), Some(MakeupWorkday))
  assert_eq(classify(d(2027, 6, 9)), Some(Holiday("端午节"))) // 周三单日假
  assert_eq(classify(d(2027, 6, 10)), Some(Workday))
  assert_eq(classify(d(2027, 9, 15)), Some(Holiday("中秋节")))
  assert_eq(classify(d(2027, 9, 26)), Some(MakeupWorkday))
}

///|
test "unsupported years return None instead of guessing" {
  assert_true(classify(d(2025, 1, 1)) is None)
  assert_true(is_workday(d(2028, 1, 3)) is None)
  assert_true(holidays_in_year(2028) is None)
  assert_true(makeup_workdays_in_year(2025) is None)
}

///|
test "is_workday / is_holiday / holiday_name" {
  assert_eq(is_workday(d(2027, 2, 14)), Some(true))
  assert_eq(is_workday(d(2027, 2, 6)), Some(false))
  assert_eq(is_holiday(d(2026, 10, 1)), Some(true))
  assert_eq(is_holiday(d(2026, 10, 10)), Some(false))
  assert_eq(holiday_name(d(2026, 9, 25)), Some("中秋节"))
  assert_true(holiday_name(d(2026, 9, 28)) is None)
}

///|
test "next_workday and add_workdays across Spring Festival" {
  // 2027 春节 2/5–2/13 放假，2/14（周日）调休上班
  assert_eq(next_workday(d(2027, 2, 4)), Some(d(2027, 2, 14)))
  assert_eq(add_workdays(d(2027, 2, 4), 1), Some(d(2027, 2, 14)))
  assert_eq(add_workdays(d(2027, 2, 14), -1), Some(d(2027, 2, 4)))
  assert_eq(add_workdays(d(2027, 2, 4), 0), Some(d(2027, 2, 4)))
  // 跨年：2026-12-31 周四，2027 元旦 1/1–1/3 放假，1/4 周一上班
  assert_eq(next_workday(d(2026, 12, 31)), Some(d(2027, 1, 4)))
  // 跨入未覆盖年份返回 None
  assert_true(next_workday(d(2027, 12, 31)) is None)
}

///|
test "count_workdays" {
  // 2027-02-01（周一）至 02-28：工作日 = 2/1–2/4 共 4 天 + 2/14 调休 1 天
  // + 2/15–2/19、2/22–2/26 共 10 天 = 15 天
  assert_eq(count_workdays(d(2027, 2, 1), d(2027, 2, 28)), Some(15))
  assert_eq(count_workdays(d(2027, 2, 14), d(2027, 2, 14)), Some(1))
  assert_true(count_workdays(d(2027, 2, 28), d(2027, 2, 1)) is None)
}

///|
test "year tables" {
  assert_eq(supported_years(), [2026, 2027])
  match holidays_in_year(2027) {
    Some(hs) => assert_eq(hs.length(), 7)
    None => assert_true(false)
  }
  match makeup_workdays_in_year(2026) {
    Some(ms) => assert_eq(ms.length(), 6)
    None => assert_true(false)
  }
  match makeup_workdays_in_year(2027) {
    Some(ms) => assert_eq(ms.length(), 5)
    None => assert_true(false)
  }
}
