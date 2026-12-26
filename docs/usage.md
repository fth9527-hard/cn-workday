# 使用指南

## 判断某天是否上班

```moonbit
match @cn-workday.parse_date("2027-02-14") {
  Some(d) => println(@cn-workday.is_workday(d)) // Some(true)，周日调休上班
  None => println("日期格式应为 YYYY-MM-DD")
}
```

## 计算交付期限（加 N 个工作日）

```moonbit
match @cn-workday.parse_date("2027-02-04") {
  Some(d) => println(@cn-workday.add_workdays(d, 5))
  None => ()
}
```

## 统计区间工作日（考勤/请假）

```moonbit
let start = @cn-workday.Date::new(2027, 2, 1)
let end = @cn-workday.Date::new(2027, 2, 28)
match (start, end) {
  (Some(s), Some(e)) => println(@cn-workday.count_workdays(s, e)) // Some(15)
  _ => ()
}
```

返回 `None` 表示该年份不在数据覆盖范围内（当前覆盖 2026、2027），
请提示用户更新数据，不要自行按周末推算。
