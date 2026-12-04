# 排印测试框架与报告

> 框架：`tools/run-tests.ps1`（运行器）+ `tools/contact-sheet.py`（样张拼图）。
> 测试约定（断言 = panic、竖排量测语义、怎么加测试、怎么读量测）见 [`tests/README.md`](../tests/README.md)。

## 1. 框架在做什么

| 步骤 | 输入 | 输出 | 判定 |
|---|---|---|---|
| 编译测试 | `tests/*.typ`（跳过 `_*.typ` 草稿；`common.typ` 是公共库，标成 `lib`） | `tests/out/<name>.pdf` | **退出码 0 = pass**。断言失败会 `panic` → 编译失败 = 测试失败 |
| 读量测 | 同一份源码：`typst eval 'query(<tategaki-measure>).map(e => e.value)' --in <file> --format json` | `tests/out/measure.json` | eval 退出码 0 且输出是合法 JSON |
| 渲染样张 | `examples/*.typ` | `examples/out/<name>-{p}.png`（`--ppi`，默认 200） | 退出码 0 = pass |
| 拼图（`-Sheet`） | `examples/out/` 与它的一级子目录（跳过 `_` 开头的目录） | `tests/out/sheet-<dir>.png` | `contact-sheet.py` 退出码 0 |
| 记录 | 本轮全部结果 | `tests/out/last-run.json`、`tests/out/log/<kind>-<name>.log` | 总是写 |

说明：

- 这个 typst build（`typst 0.15.1 (695ff9bb)`）**没有 `typst query` 子命令**，所以量测走 `typst eval`。
  eval 会把文档再编译一遍，所以测试文件的「耗时」= 编译 + 量测查询两次之和（`last-run.json` 里分开记）。
- `measure.json` 的形状固定为 `{ "<文件>": [ { "name": …, "value": … }, … ] }`，键是相对仓库根的路径。
  运行器**合并**旧文件：别的文件的条目保留，源文件已不存在的条目删掉，本轮跑过的文件整段替换。
  所以 `-Only ja` 不会把 tw / guji 的量测冲掉。
- `examples/out/` 里已有的历史文件一律不删；本轮写出的 PNG 靠 mtime 认，记在 `last-run.json` 的 `results[].outputs`。
- 单个文件失败（正在被别的 agent 改、编译不过、超时……）只记成一行 `fail`，**不中止整轮**。

## 2. 怎么跑

```powershell
# 全量：tests + examples，ppi 200
pwsh -NoProfile -File tools/run-tests.ps1

# 只跑一部分（通配符匹配「不含扩展名的名字 / 文件名 / 相对路径」，可逗号分隔）
pwsh -NoProfile -File tools/run-tests.ps1 -Only ja,tw
pwsh -NoProfile -File tools/run-tests.ps1 -Only '_smoke*'      # 草稿只有显式点名才跑
pwsh -NoProfile -File tools/run-tests.ps1 -Only 'tests/guji.typ'

# 顺带出样张拼图
pwsh -NoProfile -File tools/run-tests.ps1 -Sheet
```

| 参数 | 默认 | 含义 |
|---|---|---|
| `-Bin` | `..\bin\typst-vertical.exe` | 带竖排内核的 typst |
| `-Root` | 脚本的上一级 | tategaki 仓库根 |
| `-Ppi` | 200 | 样张 PNG 分辨率 |
| `-Only` | （无） | 通配符，只跑匹配的文件；给了就不再跳过 `_*.typ` |
| `-Sheet` | 关 | 跑完出样张拼图 |
| `-Cols` | 4 | 拼图列数 |
| `-SheetMax` | 60 | 每张拼图最多放几张（0 = 不限） |
| `-Python` | bundled python | 跑 `contact-sheet.py`（需要 Pillow） |
| `-TimeoutSec` | 600 | 单次 typst / python 调用超时 |
| `-SkipTests` / `-SkipExamples` | 关 | 只跑另一半 |
| `-NoDoc` | 关 | 不重写本文的「最近一次运行」 |

退出码：`0` = 全过；`1` = 有失败（表里红色的行）；`2` = 运行器自己跑不起来（找不到 typst、`-Only` 没匹配到文件等）。

## 3. 测试文件 → 断言了什么

| 文件 | 类型 | 断言了什么 | `measure-log` 名字 |
|---|---|---|---|
| `tests/common.typ` | `lib` | 无断言（公共断言 / 量测工具本身）。每轮编译一遍，只验证它自己能编译 | — |
| `tests/_smoke-common.typ` | 草稿（默认不跑，`-Only '_smoke*'`） | 公共工具自检：单字 `[字]` 沿行 10pt / 行厚 10pt；两字 `[漢字]` 沿行 20pt；侧排拉丁 `[ab]` 行厚 10pt；`tcy[38]` 沿行 10pt / 行厚 10pt；`side-note("漢字","かんじ")` 行厚 10pt（注音不撑厚行）。另外量了但没断言：`ja-warichu("これは割注です")` | `page` `text` `one-char` `two-char` `latin` `tcy` `ruby` `warichu` |
| `tests/core.typ` | 测试 | 公共层 `core.typ` 的原语（2026-12-04 22:09 的版本）：字号 10pt；`tcy[38]` / `tcy[2026]` 都是 1zw × 1zw，`tcy([2026], fit: "extend")` 沿行 1zw、厚 > 1zw；`ruby` 厚 = 1em + 0.5em、沿行 = 亲文字长；`side-note` 的 group / mono / jukugo / `offsets` 都不撑厚行；`tcy-rule` 的 `gap: 2.5pt` 前后各加 2.5pt；`inline-note` 厚 = 2 × 0.5em、沿行 = 6 字 × 0.5em，显式两行厚不变；`emphasis-mark` 不撑厚行；`punct-shift` 不改占位与行厚；`tate` 作用域内单字 10 × 10pt。横排对照只量不断言 | `tcy-2` `tcy-4` `tcy-extend` `ruby` `side-note` `side-note-mono` `side-note-jukugo` `side-note-group` `side-note-offsets` `tcy-rule` `tcy-rule-gap` `inline-note` `inline-note-2` `emphasis-mark` `punct-plain` `punct-shift` `tate` `horizontal` |
| `tests/kernel.typ` | 测试 | 内核能力回归（依赖竖排补丁，上游 typst 会在 `text(dir: ttb)` 处直接失败）：`underline` / `overline` / `strike`（含拉丁）都不改变行厚，`underline[漢字]` 沿行 = 2 字；`super` / `sub` 字号小于正文；显式 `baseline` 位移不撑厚行；竖排下 `columns(2, gutter: 10pt)` 可用，块量到 100pt × 60pt，带 `separator` 厚仍是 60pt | `deco-underline` `deco-overline` `deco-strike` `deco-underline-latin` `super` `sub` `shift` `columns` `columns-separator` |
| `tests/ja.typ` | 测试 | **待补（lead）** | |
| `tests/tw.typ` | 测试 | **待补（lead）** | |
| `tests/guji.typ` | 测试 | **待补（lead）** | |

填表方式：加一个测试文件就在这里补一行 —— 「断言了什么」写清楚每条 `assert-*` 在验哪个排印规则
（最好带上规范条款号，例如 JLReq 3.3.6 / CLReq 3.1.5），「`measure-log` 名字」照抄文件里 `measure-log(...)` 的第一个参数。
本节是手写的；下面「最近一次运行」是脚本生成的，两边不要互相覆盖。

## 4. 样张与拼图

- 样张：`examples/<name>.typ` → `examples/out/<name>-<p>.png`（200 ppi；`{p}` 是页号）。
  三个预设 agent 的样张另外放在 `examples/out/ja/`、`examples/out/tw/`、`examples/out/guji/`，
  那些目录里的历史文件运行器不碰。
- 拼图：`tools/contact-sheet.py <dir> -o <out.png> [--cols N] [--max N] [--thumb PX]`，
  把一个目录里的 PNG（默认跳过 `_` 开头的文件，按自然顺序排）拼成带文件名 + 原始像素尺寸的图。
  读不出来的图（正在被写 / 损坏）只跳过并在 JSON 里记 `skipped`，不让整张失败。
- `run-tests.ps1 -Sheet` 会给 `examples/out` 与它的每个一级子目录（跳过 `_` 开头）各出一张：
  `tests/out/sheet-examples-out.png`、`tests/out/sheet-examples-out-ja.png` ……
  注意拼图里是**目录里现有的全部 PNG**（含历史文件），不只本轮新写的。

## 5. 最近一次运行

<!-- last-run:start -->
<!-- 本节由 tools/run-tests.ps1 生成（数据来自 tests/out/last-run.json），请勿手改。 -->

- 时间：2026-12-04 22:52:16 +08:00（耗时 4.21 s）
- typst：`typst 0.15.1 (695ff9bb)` — `C:\Users\mei\dsh\.research\vertical-typesetting\bin\typst-vertical.exe`
- 范围：全部（跳过 `_*.typ` 草稿） · ppi 200 · -Sheet 否
- 结果：tests 6/6 · lib 1/1 · examples 4/4 · 拼图 0/0 · 量测 65 条 · **失败 0**

| 文件 | 类型 | 结果 | 耗时 (s) | 量测 | 备注 |
|---|---|---|---|---|---|
| `tests/common.typ` | lib | pass | 0.06 | 0 |  |
| `tests/core.typ` | test | pass | 0.31 | 18 | warn x1 |
| `tests/guji.typ` | test | pass | 0.44 | 10 | warn x10 |
| `tests/ja.typ` | test | pass | 0.42 | 15 |  |
| `tests/kernel.typ` | test | pass | 0.31 | 9 | warn x1 |
| `tests/note-break.typ` | test | pass | 0.38 | 0 | warn x4 |
| `tests/tw.typ` | test | pass | 0.39 | 13 | warn x1 |
| `examples/guji.typ` | example | pass | 0.21 | - | 6 png, warn x10 |
| `examples/ja.typ` | example | pass | 0.57 | - | 12 png, warn x2 |
| `examples/smoke.typ` | example | pass | 0.34 | - | 1 png, warn x2 |
| `examples/tw.typ` | example | pass | 0.38 | - | 9 png, warn x1 |

量测明细（`tests/out/measure.json` 里本轮的部分）：

| 文件 | name | value |
|---|---|---|
| `tests/core.typ` | `tcy-2` | `[10.0,10.0]` |
| `tests/core.typ` | `tcy-4` | `[10.0,10.0]` |
| `tests/core.typ` | `tcy-extend` | `[10.0,20.0]` |
| `tests/core.typ` | `ruby` | `[20.0,15.0]` |
| `tests/core.typ` | `side-note` | `[20.0,10.0]` |
| `tests/core.typ` | `side-note-mono` | `[20.0,10.0]` |
| `tests/core.typ` | `side-note-jukugo` | `[20.0,10.0]` |
| `tests/core.typ` | `side-note-group` | `[20.0,10.0]` |
| `tests/core.typ` | `side-note-offsets` | `[20.0,10.0]` |
| `tests/core.typ` | `tcy-rule` | `[40.0,10.0]` |
| `tests/core.typ` | `tcy-rule-gap` | `[45.0,10.0]` |
| `tests/core.typ` | `inline-note` | `[30.0,10.0]` |
| `tests/core.typ` | `inline-note-2` | `[25.0,10.0]` |
| `tests/core.typ` | `emphasis-mark` | `[20.0,10.0]` |
| `tests/core.typ` | `punct-plain` | `[20.0,10.0]` |
| `tests/core.typ` | `punct-shift` | `[20.0,10.0]` |
| `tests/core.typ` | `tate` | `[10.0,10.0]` |
| `tests/core.typ` | `horizontal` | `[10.0,10.0]` |
| `tests/guji.typ` | `geometry` | `{"w":163.20000000000002,"h":240.0,"pitch":21.6,"lead":9.600000000000001,"bw":18.0,"frame-w":193.8,"frame-h":243.0,"margin":{"top":219.9108661417323,"bottom":135.36472440944883,"inside":119.1637795275…` |
| `tests/guji.typ` | `frame` | `{"side":"left","xr":305.16377952755903,"xl":132.363779527559,"fx0":114.363779527559,"fx1":305.16377952755903,"fy0":219.9108661417323,"fy1":459.9108661417323,"text-right":300.363779527559,"text-left":…` |
| `tests/guji.typ` | `line0` | `{"x":282.3637795275591,"y":219.9108661417323}` |
| `tests/guji.typ` | `line1` | `{"x":260.7637795275591,"y":219.9108661417323}` |
| `tests/guji.typ` | `after-jiazhu` | `{"x":278.76377952755905,"y":219.9108661417323}` |
| `tests/guji.typ` | `inline` | `{"jz":[48.0,12.0],"jz2":[24.0,12.0],"jm":[0.0,12.0],"mp":[0.0,12.0],"pp":[0.0,12.0],"qd":[60.0,12.0],"xn":[24.0,12.0],"kr":[12.0,12.0],"ok":[12.0,12.0],"tw":[24.0,12.0],"qw":[36.0,12.0]}` |
| `tests/guji.typ` | `shapes` | `{"pj":[31.2,45.599999999999994],"s1":[56.69291338582677,56.69291338582677],"s2":[22.677165354330707,45.354330708661415],"s3":[45.354330708661415,68.03149606299213]}` |
| `tests/guji.typ` | `page` | `{"page":5,"side":"left","ml":137.16377952755903,"mr":119.16377952755904}` |
| `tests/guji.typ` | `after-breakable` | `{"x":239.1637795275591,"k":1.9999999999999978}` |
| `tests/guji.typ` | `inline-note-start` | `[48.0,12.0]` |
| `tests/ja.typ` | `em` | `10.0` |
| `tests/ja.typ` | `pitch` | `17.0` |
| `tests/ja.typ` | `tcy-38` | `[10.0,10.0]` |
| `tests/ja.typ` | `tcy-2026` | `[10.0,10.0]` |
| `tests/ja.typ` | `tcy-extend` | `[10.0,18.6]` |
| `tests/ja.typ` | `bouten` | `[20.0,10.0]` |
| `tests/ja.typ` | `kenten-ruby` | `[20.0,10.0]` |
| `tests/ja.typ` | `bochu` | `[0.0,10.0]` |
| `tests/ja.typ` | `figure` | `[30.0,61.0]` |
| `tests/ja.typ` | `tail-kuten` | `[100.0,10.0]` |
| `tests/ja.typ` | `tail-nakaguro` | `[100.0,10.0]` |
| `tests/ja.typ` | `head-toten` | `[100.0,10.0]` |
| `tests/ja.typ` | `num-kanji` | `"\"三\""` |
| `tests/ja.typ` | `num-kanji-12` | `"\"三、2\""` |
| `tests/ja.typ` | `num-roman` | `"\"iii\""` |
| `tests/kernel.typ` | `deco-underline` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-overline` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-strike` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-underline-latin` | `[11.950000000000001,10.0]` |
| `tests/kernel.typ` | `super` | `[6.0,6.0]` |
| `tests/kernel.typ` | `sub` | `[6.0,6.0]` |
| `tests/kernel.typ` | `shift` | `[10.0,10.0]` |
| `tests/kernel.typ` | `columns` | `[100.0,60.0]` |
| `tests/kernel.typ` | `columns-separator` | `[100.0,60.0]` |
| `tests/tw.typ` | `punct` | `{"em":10.0,"stop":["。","，","、","；","：","？","！","．"],"noto-centered":[-0.005,0.0],"noto-corner":[-0.281,-0.28049999999999997]}` |
| `tests/tw.typ` | `lines` | `{"wrap-xian":[30.0,25.0],"wrap-box":[30.0,40.0],"wrap-shu":[30.0,25.0]}` |
| `tests/tw.typ` | `bopomofo` | `{"group":[30.0,10.0],"mono":[20.0,10.0]}` |
| `tests/tw.typ` | `bopomofo-pos` | `{"base":[377.00787401574803,42.51968503937008],"n1":[382.00787401574803,45.01968503937008]}` |
| `tests/tw.typ` | `heading` | `{"h1":[200.0,40.0],"h2":[60.0,70.0],"h3":[200.0,55.0],"h4":[200.0,55.0]}` |
| `tests/tw.typ` | `latin-gap` | `{"g25":[22.5,10.0],"g50":[25.0,10.0],"gwrap":[10.0,25.0]}` |
| `tests/tw.typ` | `figure` | `{"fig":[20.0,40.0],"image":[18.501118568232673,40.0]}` |
| `tests/tw.typ` | `figure-side` | `{"fig-right":309.00787401574803,"cap-right":362.00787401574803,"fig-left":264.00787401574803,"cap-left":259.00787401574803}` |
| `tests/tw.typ` | `emphasis` | `{"zhuozhong":[20.0,10.0],"quandian":[20.0,10.0]}` |
| `tests/tw.typ` | `tcy` | `{"tcy38":[10.0,10.0],"with-gap":[45.0,10.0],"no-gap":[40.0,10.0],"latin":[20.0,10.0],"side":[13.319999999999999,10.0]}` |
| `tests/tw.typ` | `kinsoku` | `{"closing":[20.0,40.0],"period":[20.0,40.0]}` |
| `tests/tw.typ` | `spread-single` | `[10.0,25.0]` |
| `tests/tw.typ` | `spread-double` | `[10.0,26.25]` |
<!-- last-run:end -->
