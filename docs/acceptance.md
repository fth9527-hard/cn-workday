# 验收说明

本文档供 MoonBit 12 月线上开源黑客松验收时快速核对本项目：
项目是什么、如何运行与测试、数据从哪来、已知边界是什么。
核对日期：2026-12-30。

## 项目概要

- 名称：cn-workday（中国法定节假日与调休工作日库）
- 仓库：https://github.com/fth9527-hard/cn-workday
- 包名：`fth9527-hard/cn-workday`，版本 0.1.0，MIT 许可证
- 形态：零依赖纯 MoonBit 库 + 可运行示例 `cmd/main`
- 数据覆盖：中国大陆 2026、2027 年法定节假日放假区间与调休上班日

解决的问题：中国大陆放假安排没有固定公式（春节连休靠周末调休
补班、单日假等），排班、考勤、结算日、交付期限等系统每年都要
重新硬编码。本库把国务院办公厅公布的安排做成纯函数、可测试的
MoonBit 包，回答「这一天到底上不上班」。

## 功能清单

- 日期基础：`Date::new`、`parse_date`、`format_date`、`weekday`、
  `add_days`、`diff_days`
- 分类查询：`classify`（普通工作日 / 周末 / 放假 / 调休上班日）、
  `is_workday`、`is_holiday`、`holiday_name`
- 工作日推算：`next_workday`、`add_workdays`（n 可为负）、
  `count_workdays`（闭区间）
- 年度查询：`holidays_in_year`、`makeup_workdays_in_year`、
  `supported_years`
- 命令行查询：`moon run cmd/main -- 2027-02-14` 输出该日分类与
  是否工作日，支持一次查询多个日期与 `--help`；无参数时输出
  2027 年春节前后的演示

完整 API 签名见 README「API」一节，使用示例见 `docs/usage.md`。

## 数据来源

- 2026 年：国务院办公厅《关于 2026 年部分节假日安排的通知》
  （国办发明电〔2025〕7号，2025-11-04）
- 2027 年：国务院办公厅《关于 2027 年部分节假日安排的通知》
  （国办发明电〔2026〕10号，2026-11-05）

放假区间与调休上班日分别录入、互不推导，逐条对照官方通知核对；
方法详见 `docs/data-sources.md`。未覆盖年份的查询返回 `None`，
不用周末规则猜测。

## 如何核对（验收步骤）

在仓库根目录执行：

```bash
moon check                    # 类型检查
moon test                     # 运行全部测试
moon run cmd/main             # 示例演示（2027 年春节前后）
moon run cmd/main -- 2027-02-14 2027-02-05   # 命令行日期查询
```

命令行查询的预期输出（2026-12-30 实测一致）：

```text
2027-02-14（周日）：调休上班日，是否工作日：是
2027-02-05（周五）：放假（春节），是否工作日：否
```

## 测试结果（2026-12-30 实测）

工具链：moon 0.1.20261218。

| 检查 | 结果 |
|---|---|
| `moon check`（wasm / wasm-gc / js / native） | 全部通过 |
| `moon test --target wasm` | 20/20 通过 |
| `moon test --target wasm-gc` | 20/20 通过 |
| `moon test --target js` | 20/20 通过 |
| `moon test --target native` | 20/20 通过 |

测试覆盖：日期分类、调休上班日、跨春节与跨年推算、2027 单日假
（端午/中秋）、年末跨界与覆盖范围首尾、调休日与放假区间和周末
重叠、`count_workdays` 反向/单日/全放假区间、非法日期与解析
边界、未覆盖年份返回 `None`，以及 2026–2027 全年逐日穷举
一致性、`add_workdays` 可逆性与放假/调休表自洽性。README 中的命令行输出与代码示例
均已实际编译运行核对，输出与文档一致。

## 已知边界与未完成项

- 数据仅覆盖 2026、2027 年，且仅适用于中国大陆；香港、澳门、
  台湾执行各自的公众假期表。临时调整以官方最新通知为准，
  本库不构成法律或人事建议。
- mooncakes.io 正式发布尚未完成：发布打包已准备好
  （`.moonignore` 排除内部材料），但 `moon publish` 需要包作者
  本人注册/登录 mooncakes 账号后执行。在此之前可从源码运行，
  README 已注明。
- CI 未添加：当前 GitHub App 无 workflows 权限，无法推送
  `.github/workflows` 文件；测试已在本地四后端全部跑通，
  后续可由仓库所有者手动添加 CI。
- 开发使用 AI 编程工具辅助，技术选型与质量由作者本人负责。

## 开发记录

开发计划与逐项完成情况见仓库 Issue #1
「选题与开发计划：cn-workday 中国节假日与调休工作日库」，
版本变更见 `CHANGELOG.md`，设计取舍见 `docs/design.md`。
