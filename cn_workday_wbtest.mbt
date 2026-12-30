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

///|
test "boundary: single-day holidays (2027 Dragon Boat / Mid-Autumn)" {
  // 2027 端午 6/9（周三）、中秋 9/15（周三）均为单日假，前后均为工作日
  assert_eq(classify(d(2027, 6, 8)), Some(Workday))
  assert_eq(classify(d(2027, 6, 9)), Some(Holiday("端午节")))
  assert_eq(classify(d(2027, 6, 10)), Some(Workday))
  assert_eq(next_workday(d(2027, 6, 8)), Some(d(2027, 6, 10)))
  assert_eq(add_workdays(d(2027, 6, 10), -1), Some(d(2027, 6, 8)))
  assert_eq(count_workdays(d(2027, 6, 8), d(2027, 6, 10)), Some(2))
  assert_eq(count_workdays(d(2027, 6, 9), d(2027, 6, 9)), Some(0))
  assert_eq(classify(d(2027, 9, 14)), Some(Workday))
  assert_eq(classify(d(2027, 9, 15)), Some(Holiday("中秋节")))
  assert_eq(classify(d(2027, 9, 16)), Some(Workday))
  assert_eq(next_workday(d(2027, 9, 14)), Some(d(2027, 9, 16)))
  assert_eq(count_workdays(d(2027, 9, 14), d(2027, 9, 16)), Some(2))
}

///|
test "boundary: year-end crossing and supported-range edges" {
  // 2026-12-31（周四）上班，2027 元旦 1/1–1/3 放假，1/4（周一）上班
  assert_eq(classify(d(2026, 12, 31)), Some(Workday))
  assert_eq(add_workdays(d(2026, 12, 31), 1), Some(d(2027, 1, 4)))
  assert_eq(add_workdays(d(2027, 1, 4), -1), Some(d(2026, 12, 31)))
  assert_eq(count_workdays(d(2026, 12, 31), d(2027, 1, 4)), Some(2))
  // 覆盖范围末端：2027-12-31（周五）是最后一个可判定工作日
  assert_eq(next_workday(d(2027, 12, 30)), Some(d(2027, 12, 31)))
  assert_true(add_workdays(d(2027, 12, 31), 1) is None)
  assert_true(count_workdays(d(2027, 12, 31), d(2028, 1, 3)) is None)
  // 覆盖范围始端：2026-01-04 调休上班，再往前跨入 2025 返回 None
  assert_eq(add_workdays(d(2026, 1, 5), -1), Some(d(2026, 1, 4)))
  assert_true(add_workdays(d(2026, 1, 5), -2) is None)
  assert_true(count_workdays(d(2025, 12, 31), d(2026, 1, 4)) is None)
}

///|
test "boundary: makeup days and holidays overlapping weekends" {
  // 全部调休上班日都落在周六/周日，但分类为 MakeupWorkday 而非 Weekend
  for year in [2026, 2027] {
    match makeup_workdays_in_year(year) {
      Some(ms) =>
        for m in ms {
          let w = weekday(m)
          assert_true(w == 0 || w == 6)
          assert_eq(classify(m), Some(MakeupWorkday))
          assert_eq(is_workday(m), Some(true))
          assert_eq(is_holiday(m), Some(false))
        }
      None => fail("year should be supported")
    }
  }
  // 放假区间内的周末分类为 Holiday 而非 Weekend
  assert_eq(classify(d(2026, 1, 3)), Some(Holiday("元旦"))) // 周六
  assert_eq(classify(d(2027, 1, 2)), Some(Holiday("元旦"))) // 周六
  assert_eq(classify(d(2027, 1, 3)), Some(Holiday("元旦"))) // 周日
  assert_eq(classify(d(2026, 10, 3)), Some(Holiday("国庆节"))) // 周六
  assert_eq(classify(d(2026, 10, 4)), Some(Holiday("国庆节"))) // 周日
  assert_eq(is_workday(d(2026, 10, 3)), Some(false))
}

///|
test "boundary: count_workdays reversed / single-day / all-holiday" {
  // 反向区间一律 None（含跨年反向）
  assert_true(count_workdays(d(2027, 1, 4), d(2026, 12, 31)) is None)
  assert_true(count_workdays(d(2027, 6, 10), d(2027, 6, 8)) is None)
  // 单日区间：工作日 1、周末 0、放假日 0
  assert_eq(count_workdays(d(2026, 12, 28), d(2026, 12, 28)), Some(1))
  assert_eq(count_workdays(d(2026, 12, 26), d(2026, 12, 26)), Some(0))
  // 整段都在放假区间内：2027 春节 2/5–2/13 共 9 天，工作日 0
  assert_eq(count_workdays(d(2027, 2, 5), d(2027, 2, 13)), Some(0))
  // add_workdays 为 0 时原样返回，即使当天放假
  assert_eq(add_workdays(d(2027, 6, 9), 0), Some(d(2027, 6, 9)))
}

///|
test "boundary: invalid dates and parse edge cases" {
  assert_true(Date::new(2026, 2, 29) is None) // 2026 非闰年
  assert_true(Date::new(2026, 4, 31) is None) // 4 月只有 30 天
  assert_true(Date::new(2026, 1, 0) is None)
  assert_true(Date::new(2026, 0, 1) is None)
  assert_true(Date::new(0, 1, 1) is None)
  assert_true(parse_date("") is None)
  assert_true(parse_date("2027-02-14 ") is None) // 多余空格
  assert_true(parse_date("2027-00-10") is None)
  assert_true(parse_date("2027-02-30") is None)
  // format / parse 往返一致（含单数字月日补零）
  assert_eq(parse_date(format_date(d(2026, 1, 4))), Some(d(2026, 1, 4)))
  assert_eq(format_date(d(2026, 12, 31)), "2026-12-31")
}

///|
test "exhaustive 2026-2027: every day classifies consistently" {
  let mut cur = d(2026, 1, 1)
  let last = d(2027, 12, 31)
  let mut workdays = 0
  while diff_days(last, cur) >= 0 {
    // 覆盖年份内每一天都必须有分类，且三个查询接口互相一致
    match classify(cur) {
      Some(kind) => {
        let expect_work = kind == Workday || kind == MakeupWorkday
        assert_eq(is_workday(cur), Some(expect_work))
        let expect_holiday = match kind {
          Holiday(_) => true
          _ => false
        }
        assert_eq(is_holiday(cur), Some(expect_holiday))
        assert_eq(holiday_name(cur) is Some(_), expect_holiday)
        if expect_work {
          workdays = workdays + 1
        }
      }
      None => fail("supported day must classify: \{format_date(cur)}")
    }
    // parse/format 往返、星期连续性
    assert_eq(parse_date(format_date(cur)), Some(cur))
    assert_eq(weekday(add_days(cur, 1)), (weekday(cur) + 1) % 7)
    cur = add_days(cur, 1)
  }
  // 与 count_workdays 的全区间计数一致
  assert_eq(count_workdays(d(2026, 1, 1), last), Some(workdays))
}

///|
test "add_workdays is invertible and lands on workdays" {
  // 在两年内多个起点上验证：向前跳 n 个工作日再跳回，回到起点；
  // 落点必为工作日；count 与 add 互为逆运算
  for
    start in [
      d(2026, 1, 5),
      d(2026, 2, 13),
      d(2026, 9, 30),
      d(2027, 2, 4),
      d(2027, 6, 8),
      d(2027, 10, 8),
    ] {
    assert_eq(is_workday(start), Some(true))
    for n in [1, 5, 20, 60] {
      match add_workdays(start, n) {
        Some(target) => {
          assert_eq(is_workday(target), Some(true))
          assert_eq(add_workdays(target, -n), Some(start))
          // (start, target] 内恰有 n 个工作日
          assert_eq(count_workdays(add_days(start, 1), target), Some(n))
        }
        None => fail("add_workdays within coverage must succeed")
      }
    }
  }
}

///|
test "holiday and makeup tables are self-consistent" {
  for year in supported_years() {
    match (holidays_in_year(year), makeup_workdays_in_year(year)) {
      (Some(ranges), Some(makeups)) => {
        assert_eq(ranges.length(), 7)
        for (name, start, finish) in ranges {
          assert_true(diff_days(finish, start) >= 0)
          assert_eq(holiday_name(start), Some(name))
          assert_eq(holiday_name(finish), Some(name))
        }
        for m in makeups {
          // 调休上班日必须落在周末，且确实是工作日
          let w = weekday(m)
          assert_true(w == 0 || w == 6)
          assert_eq(classify(m), Some(MakeupWorkday))
        }
      }
      _ => fail("supported year must expose its tables")
    }
  }
}
