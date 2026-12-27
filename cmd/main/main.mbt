///|
/// 可运行示例与命令行日期查询。
///
/// - 无参数：`moon run cmd/main`，演示 2027 年春节前后的
///   工作日判断与推算。
/// - 带日期参数：`moon run cmd/main -- 2027-02-14`，输出该日的
///   分类与是否工作日；可一次查询多个日期，空格分隔。
/// - `moon run cmd/main -- --help`：显示用法。

///|
fn weekday_name(date : @cn_workday.Date) -> String {
  match @cn_workday.weekday(date) {
    0 => "周日"
    1 => "周一"
    2 => "周二"
    3 => "周三"
    4 => "周四"
    5 => "周五"
    _ => "周六"
  }
}

///|
fn describe(date : @cn_workday.Date) -> String {
  let kind = match @cn_workday.classify(date) {
    Some(Workday) => "普通工作日"
    Some(Weekend) => "周末"
    Some(Holiday(name)) => "放假（\{name}）"
    Some(MakeupWorkday) => "调休上班日"
    None => "未覆盖年份（仅支持 2026–2027）"
  }
  let workday = match @cn_workday.is_workday(date) {
    Some(true) => "是"
    Some(false) => "否"
    None => "未知"
  }
  "\{@cn_workday.format_date(date)}（\{weekday_name(date)}）：\{kind}，是否工作日：\{workday}"
}

///|
fn print_usage() -> Unit {
  println("用法：moon run cmd/main -- <YYYY-MM-DD> [更多日期...]")
  println("示例：moon run cmd/main -- 2027-02-14")
  println("无参数运行时输出 2027 年春节前后的演示。")
}

///|
/// 查询命令行给出的每个日期；全部成功返回 true，
/// 任一日期格式或日期本身不合法时返回 false。
fn query_dates(args : Array[String]) -> Bool {
  let mut ok = true
  for arg in args {
    match @cn_workday.parse_date(arg) {
      Some(date) => println(describe(date))
      None => {
        println(
          "无法解析日期：\{arg}（应为 YYYY-MM-DD，如 2027-02-14）",
        )
        ok = false
      }
    }
  }
  ok
}

///|
fn run_demo() -> Unit {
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

///|
fn main {
  // @env.args() 的首项是程序名，其余为用户参数。
  let args = @env.args()
  let user_args : Array[String] = []
  for i = 1; i < args.length(); i = i + 1 {
    user_args.push(args[i])
  }
  if user_args.length() == 0 {
    run_demo()
  } else if user_args.length() == 1 &&
    (user_args[0] == "--help" || user_args[0] == "-h") {
    print_usage()
  } else if !query_dates(user_args) {
    print_usage()
    @env.exit(1)
  }
}
