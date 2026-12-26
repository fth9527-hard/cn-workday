///|
/// 可运行示例：`moon run cmd/main`
/// 演示 2027 年春节前后的工作日判断与推算。
fn describe(date : @cn_workday.Date) -> String {
  let kind = match @cn_workday.classify(date) {
    Some(Workday) => "普通工作日"
    Some(Weekend) => "周末"
    Some(Holiday(name)) => "放假（\{name}）"
    Some(MakeupWorkday) => "调休上班日"
    None => "未覆盖年份"
  }
  "\{@cn_workday.format_date(date)}：\{kind}"
}

///|
fn main {
  println("== 2027 年春节前后 ==")
  // 2027-02-04 周四上班，2/5–2/13 春节放假，2/14 周日调休上班
  for
    date in [
      @cn_workday.parse_date("2027-02-04"),
      @cn_workday.parse_date("2027-02-05"),
      @cn_workday.parse_date("2027-02-13"),
      @cn_workday.parse_date("2027-02-14"),
    ] {
    match date {
      Some(d) => println(describe(d))
      None => println("日期解析失败")
    }
  }
  match @cn_workday.parse_date("2027-02-04") {
    Some(d) =>
      match @cn_workday.next_workday(d) {
        Some(n) =>
          println(
            "2027-02-04 的下一个工作日是 \{@cn_workday.format_date(n)}",
          )
        None => println("下一个工作日不在已覆盖年份内")
      }
    None => ()
  }
  match
    (@cn_workday.parse_date("2027-02-01"), @cn_workday.parse_date("2027-02-28")) {
    (Some(a), Some(b)) =>
      match @cn_workday.count_workdays(a, b) {
        Some(n) =>
          println("2027 年 2 月共有 \{n} 个工作日（含调休）")
        None => println("统计失败")
      }
    _ => ()
  }
  println("")
  println("== 2027 年调休上班日 ==")
  match @cn_workday.makeup_workdays_in_year(2027) {
    Some(days) =>
      for d in days {
        println(@cn_workday.format_date(d))
      }
    None => println("无数据")
  }
}
