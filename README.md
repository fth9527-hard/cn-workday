# cn-workday：中国法定节假日与调休工作日库（MoonBit）

用 MoonBit 回答一个每个中国开发者都绕不开的问题：**这一天到底上不上班？**

中国大陆的放假安排没有固定公式——春节连休 9 天要靠两个周末调休补班，
端午、中秋落在周三时只放 1 天。排班、考勤、结算日、交付期限等系统
每年都要重新硬编码一遍。本库把国务院办公厅公布的安排做成一个
零依赖、纯函数、可测试的 MoonBit 包。

## 数据覆盖

- **2026 年**：国务院办公厅《关于 2026 年部分节假日安排的通知》
  （国办发明电〔2025〕7号，2025-11-04）
- **2027 年**：国务院办公厅《关于 2027 年部分节假日安排的通知》
  （国办发明电〔2026〕10号，2026-11-05）

未覆盖年份的查询返回 `None`，**不用周末规则猜测**——调休安排猜错
比不知道更糟。每年新通知发布后，新增一年的数据表即可扩展。

> 仅适用于中国大陆。香港、澳门、台湾执行各自的公众假期表。

## 安装（mooncakes.io）

在你的 MoonBit 工程根目录执行：

```bash
moon add fth9527-hard/cn-workday
```

然后在要使用本库的包的 `moon.pkg` 中声明导入（别名可自定，
下文示例用 `@cn_workday`）：

```moonbit
import {
  "fth9527-hard/cn-workday" @cn_workday,
}
```

> 若 `moon add` 提示注册表中暂无此包，说明 mooncakes.io 发布尚未
> 完成；在此之前可按下一节从源码运行与测试。

## 快速开始（从源码）

```bash
git clone https://github.com/fth9527-hard/cn-workday
cd cn-workday
moon run cmd/main                    # 可运行示例（2027 年春节前后演示）
moon run cmd/main -- 2027-02-14      # 命令行查询某日分类与是否工作日
moon run cmd/main -- --help          # 查看查询用法
moon test                            # 运行测试
```

命令行查询可一次传多个日期（空格分隔），输出示例：

```text
$ moon run cmd/main -- 2027-02-14 2027-02-05
2027-02-14（周日）：调休上班日，是否工作日：是
2027-02-05（周五）：放假（春节），是否工作日：否
```

在代码中使用（以下示例已实际编译运行核对）：

```moonbit
match @cn_workday.parse_date("2027-02-14") { // 周日，但调休上班
  Some(d) => {
    println(@cn_workday.is_workday(d) == Some(true)) // true
    println(@cn_workday.classify(d) == Some(MakeupWorkday)) // true
    println(@cn_workday.holiday_name(d) == None) // true
  }
  None => ()
}

// 春节前最后一个工作日的下一个工作日（跳过 2/5–2/13 放假区间）：
match @cn_workday.parse_date("2027-02-04") {
  Some(d) =>
    match @cn_workday.next_workday(d) {
      Some(n) => println(@cn_workday.format_date(n)) // 2027-02-14
      None => ()
    }
  None => ()
}
```

## API

| 函数 | 说明 |
|---|---|
| `Date::new(Int, Int, Int) -> Date?` | 构造日期，年月日不合法时返回 `None` |
| `parse_date(String) -> Date?` | 解析 `"2027-02-14"`，格式或日期不合法时返回 `None` |
| `format_date(Date) -> String` | 格式化为 `"2027-02-14"` |
| `classify(Date) -> DayKind?` | `Workday` / `Weekend` / `Holiday(节日名)` / `MakeupWorkday` |
| `is_workday(Date) -> Bool?` | 是否工作日（含调休上班日） |
| `is_holiday(Date) -> Bool?` | 是否在放假区间内 |
| `holiday_name(Date) -> String?` | 节日名，如 `"春节"`；不在放假区间时为 `None` |
| `next_workday(Date) -> Date?` | 严格晚于该日的下一个工作日 |
| `add_workdays(Date, Int) -> Date?` | 跳过 n 个工作日（n 可为负，n=0 返回原日期） |
| `count_workdays(Date, Date) -> Int?` | 闭区间内工作日数；起始日晚于结束日时返回 `None` |
| `holidays_in_year(Int) -> Array[(String, Date, Date)]?` | 某年全部放假区间（节日名、起始日、结束日） |
| `makeup_workdays_in_year(Int) -> Array[Date]?` | 某年全部调休上班日 |
| `supported_years() -> Array[Int]` | 已覆盖年份：`[2026, 2027]` |
| `weekday(Date) -> Int` | 0=周日 … 6=周六 |
| `add_days(Date, Int) -> Date` | 日期加减天数（可为负） |
| `diff_days(Date, Date) -> Int` | 两日期相差天数（前者减后者） |

所有涉及节假日数据的函数，在年份未覆盖（或推算跨入未覆盖年份）
时返回 `None`。

## 设计取舍

- **零依赖、纯函数**：不读时钟、不访问网络、不依赖操作系统时区，
  wasm / wasm-gc / js / native 后端行为一致。
- **数据即代码**：放假区间与调休日以字面表写在源码中并注明通知出处，
  审查者可逐条对照官方文件核对。
- **诚实边界**：只做“通知已公布年份”的确定性查询，不预测未来安排，
  不构成法律或人事建议；临时调整以官方最新通知为准。

## 文档

- [使用指南](docs/usage.md)：排班、交付期限与考勤统计示例
- [数据来源](docs/data-sources.md)：官方通知文件号与核对方法
- [设计说明](docs/design.md)：Option 返回与零依赖取舍
- [验收说明](docs/acceptance.md)：功能清单、核对步骤与实测结果

## 许可证

MIT。节假日数据来自国务院办公厅公开通知。
