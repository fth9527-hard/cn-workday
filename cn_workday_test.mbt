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
