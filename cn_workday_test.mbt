///|
test "public API: @cn-workday.classify makeup workday" {
  let day = @cn-workday.parse_date("2027-02-14")
  assert_true(day is Some(_))
  match day {
    Some(d) => {
      assert_eq(@cn-workday.classify(d), Some(@cn-workday.MakeupWorkday))
      assert_eq(@cn-workday.is_workday(d), Some(true))
    }
    None => fail("parse failed")
  }
}

///|
test "public API: unsupported year" {
  match @cn-workday.Date::new(2028, 1, 3) {
    Some(d) => assert_true(@cn-workday.is_workday(d) is None)
    None => fail("date invalid")
  }
}

///|
test "public API: boundary cases via parse_date" {
  // 单日假：2027-06-09 端午（周三），前后均为工作日
  match @cn-workday.parse_date("2027-06-09") {
    Some(d) => {
      assert_eq(@cn-workday.classify(d), Some(@cn-workday.Holiday("端午节")))
      assert_eq(@cn-workday.is_workday(d), Some(false))
      assert_eq(@cn-workday.holiday_name(d), Some("端午节"))
    }
    None => fail("parse failed")
  }
  // count_workdays 反向区间返回 None；跨年正向区间含调休/元旦边界
  match (
    @cn-workday.parse_date("2027-01-04"),
    @cn-workday.parse_date("2026-12-31"),
  ) {
    (Some(a), Some(b)) => {
      assert_true(@cn-workday.count_workdays(a, b) is None)
      assert_eq(@cn-workday.count_workdays(b, a), Some(2))
      assert_eq(@cn-workday.next_workday(b), Some(a))
    }
    _ => fail("parse failed")
  }
}
