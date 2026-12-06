# tests/ — 排印测试约定

tategaki 的排印测试是**能编译的 typst 文档**：断言写在 `context { … }` 里，断言失败就 `panic`，
编译就失败。没有独立的测试运行器 —— `tools/run-tests.sh` 就是运行器
（编译 → 读量测 → 出 pass/fail 表 → 写 `measure.json` / `last-run.json`，shell + typst，不用 python）。

```bash
tools/run-tests.sh                  # 全量
tools/run-tests.sh --only '_smoke*'  # 跑草稿
tools/run-tests.sh --sheet          # 顺带出样张拼图
```

## 目录里有什么

| 文件 | 作用 |
|---|---|
| `common.typ` | 公共断言与量测工具（`assert-*` / `vmeasure` / `em` / `page-geometry` / `text-context` / `measure-log`）。**它不是测试**，但每轮都会被编译一遍当库检查（类型 `lib`），坏了能马上看见。 |
| `<name>.typ` | 一个文件 = 一组断言，文件名就是测试名。产物是 `out/<name>.pdf`。 |
| `_*.typ` | 草稿 / 探针，**默认不跑**；`-Only '_smoke*'` 之类的显式选择才会跑。 |
| `out/` | 运行产物：`*.pdf`、`measure.json`、`last-run.json`、`log/<kind>-<name>.log`、`sheet-*.png`。可以整个删掉重跑。 |

## 约定一：断言 = panic = 编译失败

`common.typ` 里的断言全部走 `panic`：

| 函数 | 语义 |
|---|---|
| `assert-true(cond, msg:)` | 条件必须为真 |
| `assert-eq(a, b, msg:)` | 两个值相等（类型也要一样） |
| `assert-near(a, b, tol: 0.05pt, msg:)` | 两个**长度**在容差内相等 |
| `assert-near-pt(a, b, tol: 0.05, msg:)` | 两个以 pt 为单位的**数字**在容差内相等 —— `vmeasure` 的回传值用这个 |

所以「测试通过」= `typst compile` 退出码 0。运行器只看退出码；
`warning`（例如字体缺失）不算失败，会在表的备注里记 `warn xN`。

失败时 panic 消息里带上实际值（`assert-*` 会 `repr` 出来），例如：

```
tests/ja.typ:12:2: error: panicked with: tategaki test failed: 縦中横沿行長度: 10.0pt vs 12.0pt (tol 0.05)
```

## 约定二：竖排下的量测语义

竖排内容是在**转置坐标系**里布局的，页面层最后把整块顺时针转 90°：

| `measure(body)` 的字段 | 横排 | 竖排 |
|---|---|---|
| `width` | 宽 | **沿行长度**（页面上自上而下） |
| `height` | 高 | **行厚**（页面上自右向左的列宽） |
| `baseline` | 基线 | 沿行方向上的基线 |

`common.typ` 的工具：

- `vmeasure(body)` → `(沿行, 厚)`，两个都是**以 pt 为单位的数字**（已经过 `to-pt`）；横排时就是 `(宽, 高)`。
- `em()` → 当前字号（1em = 1zw），以 pt 为单位的数字。
- `page-geometry()` → `(width:, height:, margin:)`，页边距是 `repr` 字符串（`page.margin` 在 `context` 里是相对长度）。
- `text-context()` → `(lang:, region:, size:)`。
- `measure-log(name, value)` → 写一条不可见的 `metadata`（标签 `<tategaki-measure>`），供运行器读出。
  `value` 里**不要放长度**，先过 `to-pt`（`typst eval --format json` 只吃 JSON 友好的值）。

## 约定三：`context` 的用法

`vmeasure` / `em` / `page-geometry` / `text-context` 读的是 contextual 值（`measure`、`text.size`、`page.width`…），
它们**自己不再包 `context`**，必须在外层 `context { … }` 里直接调用 —— 嵌套的 `context` 不会被外层求值：

```typst
#context {
  let m = vmeasure[漢字]     // 对
  measure-log("two-char", m)
  assert-near-pt(m.at(0), 20, msg: "兩字沿行長度")
  assert-near-pt(m.at(1), 10, msg: "兩字行厚")
}
```

## 怎么加一个测试

1. 新建 `tests/<name>.typ`（**不要**用 `_` 开头，否则默认不跑）。
2. 照抄骨架，断言写在 `context` 里，量测用 `measure-log` 留痕：

```typst
// tests/foo.typ —— 一句话说清这个文件在验什么。
#import "../lib.typ": *
#import "common.typ": *

#set page(paper: "a5", margin: 2cm)
#set text(size: 10pt, lang: "ja")
#show: tate

#context {
  measure-log("page", page-geometry())
  measure-log("text", text-context())

  let m = vmeasure[漢字]
  measure-log("two-char", m)
  assert-near-pt(m.at(0), 2 * em(), msg: "兩字沿行長度")
  assert-near-pt(m.at(1), em(), msg: "兩字行厚")
}

// 文档可以留一点可见内容，方便打开 out/<name>.pdf 肉眼核对；留空也行。
= 標題

正文。
```

3. `tools/run-tests.sh --only <name>` 单跑。
4. 在 `docs/typesetting-tests.md` 的「测试文件 → 断言了什么」表里补一行。

## 怎么读 `out/measure.json`

形如 `{ "<文件>": [ { "name": …, "value": … }, … ] }`，键是相对仓库根的路径（`/` 分隔）。
每条就是一次 `measure-log(name, value)`；`value` 是 typst 值序列化成的 JSON
（`vmeasure` 的 `(沿行, 厚)` 是两个数字的数组）。

```powershell
# 某个文件量到了什么
(Get-Content tests/out/measure.json -Raw | ConvertFrom-Json).'tests/ja.typ' | Format-Table name, value

# 只看名字
(Get-Content tests/out/measure.json -Raw | ConvertFrom-Json).'tests/ja.typ'.name
```

```python
import json
data = json.load(open("tests/out/measure.json", encoding="utf-8"))
for entry in data.get("tests/ja.typ", []):
    print(entry["name"], entry["value"])
```

注意：

- 运行器**合并**而不是覆盖：`measure.json` 里其它文件的旧条目会保留，
  但源文件已经不存在的条目会被删掉；本轮跑过的文件整段替换。
  所以 `-Only ja` 不会把 tw / guji 的量测冲掉。
- 「本轮跑了哪些文件」看 `out/last-run.json` 的 `results[].file`。
- 完整命令、退出码、stderr 在 `out/log/<kind>-<name>.log`。

## 已经踩过的 typst 坑

- **这个 build 没有 `typst query` 子命令**。量测用
  `typst eval 'query(<tategaki-measure>).map(e => e.value)' --in <file> --format json`。
- **`--color never` 是全局参数**，要放在子命令之前（`typst --color never compile …`）。
- **代码里的 `1em` 是相对长度**，不能和绝对长度比较；当前字号用 `text.size`。
- **`length / length` 在这个 fork 里得到 float，不是 ratio**。`scale()` / `rotate()` 的倍数参数只收
  ratio / length，要写 `100% * k`（`ratio()` 在 typst 里没有构造函数）。
- **带命名参数时内容块只能作为最后一个位置参数**：`tcy([2026], fit: "extend")` 合法，
  `tcy[2026], fit: "extend"` 不是合法语法。
- **用 `here().position()` 量列位时要小心行首 / 换行的差别**（guji-full agent 实测）：
  段首的 `here().position().x` 等于该列右缘（行顶）；换行之后会带「行间 + 半个字」的偏移
  （实测 1.3em）。`tests/guji.typ` 因此用**段落分隔**而不是 `\` 来量列位。
- 编译 / eval 必须带 `--font-path <tategaki>/bench/fonts --font-path <vertical-typesetting>/fonts-local`，
  否则报 `warning: unknown font family`（只是 warning，不影响退出码）。
- `tests/tw.typ` 断言的是 **Noto Serif CJK TC** 的字形度量：把 `NotoSerifCJKtc-Regular.otf`
  （<https://github.com/notofonts/noto-cjk>，SIL OFL 1.1）放进 `fonts-local/`。缺这款字体时 typst 会
  回退到别的字体，宽度断言会以「标点沿行长度 27.42pt vs 30.0pt」这类形式失败。
