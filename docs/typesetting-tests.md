# 排印测试框架与报告

> 框架：`tools/run-tests.sh`（运行器，bash）+ `tools/sheet.typ`（样张拼图模板，typst）。
> 整个仓库的可执行工具只有 shell 与 typst（`bench/` 的对标脚本除外，见 §6）。
> 测试约定（断言 = panic、竖排量测语义、怎么加测试、怎么读量测）见 [`tests/README.md`](../tests/README.md)。

## 1. 框架在做什么

| 步骤 | 输入 | 输出 | 判定 |
|---|---|---|---|
| 编译测试 | `tests/*.typ`（跳过 `_*.typ` 草稿；`common.typ` 是公共库，标成 `lib`） | `tests/out/<name>.pdf` | **退出码 0 = pass**。断言失败会 `panic` → 编译失败 = 测试失败 |
| 读量测 | 同一份源码：`typst eval 'query(<tategaki-measure>).map(e => e.value)' --in <file> --format json` | `tests/out/measure.json` | eval 退出码 0 且输出是合法 JSON |
| 渲染样张 | `examples/*.typ` 与 `examples/*/*.typ` | `examples/out/<name>-{p}.png`（子目录写到 `examples/out/<dir>/`；`--ppi` 默认 200） | 退出码 0 = pass |
| 拼图（`--sheet`） | `examples/out/` 与它的一级子目录（跳过 `_` 开头的目录） | `tests/out/sheet-<dir>.png` | 拼图源码由运行器生成（`tools/sheet.typ` 模板 + 文件清单），再用 typst 编译 |
| 记录 | 本轮全部结果 | `tests/out/last-run.json`、`tests/out/log/<kind>-<name>.log` | 总是写 |

说明：

- 这个 typst build（`typst 0.15.1 (695ff9bb)`）**没有 `typst query` 子命令**，所以量测走 `typst eval`。
  eval 会把文档再编译一遍，所以测试文件的「耗时」= 编译 + 量测查询两次之和。
- `measure.json` 的形状固定为 `{ "<文件>": [ { "name": …, "value": … }, … ] }`，键是相对仓库根的路径。
  运行器**合并**旧文件：别的文件的条目保留，源文件已不存在的条目删掉，本轮跑过的文件整段替换。
  所以 `--only ja` 不会把 tw / guji 的量测冲掉。
- `examples/out/` 里已有的历史文件一律不删。
- 单个文件失败（正在被别的 agent 改、编译不过、超时……）只记成一行 `fail`，**不中止整轮**。
- 拼图不再依赖 python / Pillow：运行器把文件清单拼成一份 `.typ`（`#let cols` / `#let files` +
  `tools/sheet.typ`），交给 typst 编译成 PNG。

## 2. 怎么跑（WSL / Linux / macOS / Git Bash）

```bash
# 全量：tests + examples，ppi 200
tools/run-tests.sh

# 只跑一部分（通配符匹配「不含扩展名的名字 / 文件名 / 相对路径」，可逗号分隔）
tools/run-tests.sh --only ja,tw
tools/run-tests.sh --only '_smoke*'      # 草稿只有显式点名才跑
tools/run-tests.sh --only 'tests/guji.typ'

# 顺带出样张拼图
tools/run-tests.sh --sheet

# 指定带竖排内核的 typst（默认用 ../bin/typst-vertical.exe，其次 PATH 里的 typst-vertical / typst）
BIN=/path/to/typst tools/run-tests.sh
```

| 参数 | 默认 | 含义 |
|---|---|---|
| `--bin` / `$BIN` | `../bin/typst-vertical.exe` → `typst-vertical` → `typst` | 带竖排内核的 typst |
| `--root` | 脚本的上一级 | tategaki 仓库根 |
| `--ppi` | 200 | 样张 PNG 分辨率 |
| `--only` | （无） | 通配符，只跑匹配的文件；给了就不再跳过 `_*.typ` |
| `--sheet` | 关 | 跑完出样张拼图 |
| `--cols` | 4 | 拼图列数 |
| `--sheet-max` | 60 | 每张拼图最多放几张（0 = 不限） |
| `--timeout` | 600 | 单次 typst 调用超时（秒） |
| `--skip-tests` / `--skip-examples` | 关 | 只跑另一半 |
| `--no-doc` | 关 | 不重写本文的「最近一次运行」 |

退出码：`0` = 全过；`1` = 有失败；`2` = 运行器自己跑不起来（找不到 typst 等）。

## 3. 测试文件 → 断言了什么

| 文件 | 类型 | 断言了什么 | `measure-log` 名字 |
|---|---|---|---|
| `tests/common.typ` | `lib` | 无断言（公共断言 / 量测工具本身）。每轮编译一遍，只验证它自己能编译 | — |
| `tests/core.typ` | 测试 | 公共层 `core.typ` 的原语：字号 10pt；`tcy[38]` / `tcy[2026]` 都是 1zw × 1zw，`tcy([2026], fit: "extend")` 沿行 1zw、厚 > 1zw；`ruby` 厚 = 1em + 0.5em；`side-note` 的 group / mono / jukugo / `offsets` 都不撑厚行；`tcy-rule` 的 `gap` 前后各加 2.5pt；`inline-note` 厚 = 2 × 0.5em、沿行 = 6 字 × 0.5em；括弧 `bracket-box: true` 占 2 格、默认文本括弧被内核压成合计 1 格；`emphasis-mark` 不撑厚行；`punct-shift` 占位与行厚不变、标点不会被挤到下一列；`tate` 作用域内单字 10 × 10pt | `tcy-2` `tcy-4` `tcy-extend` `ruby` `side-note` `side-note-mono` `side-note-jukugo` `side-note-group` `side-note-offsets` `tcy-rule` `tcy-rule-gap` `inline-note` `inline-note-2` `inline-note-bracket-box` `inline-note-bracket-text` `emphasis-mark` `punct-plain` `punct-shift` `tate` `horizontal` |
| `tests/kernel.typ` | 测试 | 内核能力回归（依赖竖排补丁）：`underline` / `overline` / `strike`（含拉丁）都不改变行厚；`super` / `sub` 字号小于正文；显式 `baseline` 位移不撑厚行；竖排下 `columns(2, gutter: 10pt)` 可用，带 `separator` 厚不变 | `deco-*` `super` `sub` `shift` `columns` `columns-separator` |
| `tests/ja.typ` | 测试 | 日文预设：縦中横、傍点 7 型、行取り、行間注、添字、`ja-ruby-text`（青空文库式）、`ja-figure` 正立盒、JIS X 4051 行末句点、汉数字页码格式 | `em` `pitch` `tcy-*` `bouten` `kenten-ruby` `bochu` `figure` `tail-*` `head-toten` `num-*` |
| `tests/tw.typ` | 测试 | 港台预设：27 个标点的朝向与位置表（行中不压缩、行首行末各压半格）、`tw-punct-shift` 只挪字形不改占位、专名号 / 私名号跨列、注音（group / mono / 调号 offsets）、标题占行、中西文间距、縦中横、正立图表 | `punct` `lines` `bopomofo*` `heading` `latin-gap` `figure*` `emphasis` `tcy` `kinsoku` `spread-*` |
| `tests/guji.typ` | 测试 | 古籍预设：几何模型与页边距自洽、界行格心 = 列心、版框内缘对齐、`margin: auto` 时首列右缘、夹注 / 眉批 / 旁批 / 句读 / 着重圈 / 訓点 / 侧线 / 校勘符号都不撑厚行、行内盒厚度 = 1em、汉数字、印式尺寸、抬頭、牌记、`guji-abs`、印泥色、版心按奇偶页镜像、可断夹注跨列后仍在行送网格上 | `geometry` `frame` `line0/1` `after-jiazhu` `inline` `shapes` `page` `after-breakable` `inline-note-start` |
| `tests/note-break.typ` | 测试 | 可断夹注的跨列拆段（core `inline-note(breakable: true)`）：放不下时第一段排在本行末尾、第二段从下一列列首起 | — |

填表方式：加一个测试文件就在这里补一行 —— 「断言了什么」写清楚每条 `assert-*` 在验哪个排印规则
（最好带上规范条款号，例如 JLReq 3.3.6 / CLReq 3.1.5），「`measure-log` 名字」照抄文件里 `measure-log(...)` 的第一个参数。

## 4. 样张与拼图

- 样张：`examples/<name>.typ` → `examples/out/<name>-<p>.png`（200 ppi；`{p}` 是页号）；
  子目录里的样张写到同名子目录：`examples/guji-samples/daxue-zhangju.typ` →
  `examples/out/guji-samples/daxue-zhangju-<p>.png`。
- 拼图：运行器把目录里的 PNG（按 `sort -V` 自然序，跳过 `_` 开头的文件，最多 `--sheet-max` 张）
  列进一份生成的 `.typ`，再按 `tools/sheet.typ` 的模板编译成 `tests/out/sheet-<dir>.png`：
  每格是缩略图 + 文件名。跳过 `_` 开头的**目录**。
- `run-tests.sh --sheet` 会给 `examples/out` 与它的每个一级子目录各出一张。

## 6. `bench/` 里的对标脚本

`bench/` 的对标工具（LaTeX 基线的字形 / 几何实测、typst 侧的比对）仍然是 **python**
（PyMuPDF 抽 PDF 字形）：`bench/latex/tools/*.py`、`bench/typst/{compare,details,figures,stat_pages}.py`，
用法见 [`bench/README.md`](../bench/README.md)。它们不进 `tools/run-tests.sh` 的构建/测试路径，
只在做对标时手动跑。编译耗时用 shell：`bench/typst/timing-typst.sh`。

## 5. 最近一次运行

<!-- last-run:start -->
<!-- 本节由 tools/run-tests.sh 生成（数据来自 tests/out/last-run.json），请勿手改。 -->

- 时间：2026-12-05 02:53:36 +0800（耗时 10 s）
- typst：`typst 0.15.1 (695ff9bb)` — `/mnt/c/Users/mei/dsh/.research/vertical-typesetting/bin/typst-vertical.exe`
- 范围：全部（跳过 `_*.typ` 草稿） · ppi 200 · 拼图 否
- 结果：tests 7/7 · lib 1/1 · examples 7/7 · 拼图 0/0 · 量测 73 条 · **失败 0**

| 文件 | 类型 | 结果 | 耗时 (s) | 量测 | 备注 |
|---|---|---|---|---|---|
| `tests/common.typ` | lib | pass | 0.08 | 0 |  |
| `tests/core.typ` | test | pass | 0.35 | 20 | warn x1 |
| `tests/guji.typ` | test | pass | 0.49 | 10 | warn x10 |
| `tests/ja.typ` | test | pass | 0.37 | 15 |  |
| `tests/kernel.typ` | test | pass | 0.29 | 9 | warn x1 |
| `tests/note-break.typ` | test | pass | 0.39 | 0 | warn x4 |
| `tests/tw.typ` | test | pass | 0.35 | 13 | warn x1 |
| `tests/zh.typ` | test | pass | 0.29 | 6 |  |
| `examples/guji.typ` | example | pass | 0.48 | - | 6 png, warn x10 |
| `examples/ja.typ` | example | pass | 0.54 | - | 12 png, warn x2 |
| `examples/smoke.typ` | example | pass | 0.39 | - | 1 png, warn x2 |
| `examples/tw.typ` | example | pass | 0.44 | - | 9 png, warn x1 |
| `examples/zh.typ` | example | pass | 0.43 | - | 1 png, warn x3 |
| `examples/guji-samples/daxue-zhangju.typ` | example | pass | 0.92 | - | 25 png, warn x10 |
| `examples/guji-samples/lunyu-p11-full.typ` | example | pass | 0.40 | - | 1 png |

量测明细（`tests/out/measure.json`）：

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
| `tests/core.typ` | `inline-note-bracket-box` | `[40.0,10.0]` |
| `tests/core.typ` | `inline-note-bracket-text` | `[30.0,10.0]` |
| `tests/core.typ` | `emphasis-mark` | `[20.0,10.0]` |
| `tests/core.typ` | `punct-plain` | `[20.0,10.0]` |
| `tests/core.typ` | `punct-shift` | `[20.0,10.0]` |
| `tests/core.typ` | `tate` | `[10.0,10.0]` |
{"name":"horizontal","value":[10.0,10.0]}]warning: unknown font family: noto serif cjk jp  ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\tests\core.typ:8:40  │8 │ #set text(size: 10pt, lang: "ja", font: ("Harano Aji Mincho", "Noto Serif CJK JP"))  │                                         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^| `tests/guji.typ` | `geometry` | `{"w":163.20000000000002,"h":240.0,"pitch":21.6,"lead":9.600000000000001,"bw":18.0,"frame-w":193.8,"frame-h":243.0,"margin":{"top":219.9108661417323,"bottom":135.36472440944883,"inside":119.16377952755904,"outside":137.16377952755903}}` |
| `tests/guji.typ` | `frame` | `{"side":"left","xr":305.16377952755903,"xl":132.363779527559,"fx0":114.363779527559,"fx1":305.16377952755903,"fy0":219.9108661417323,"fy1":459.9108661417323,"text-right":300.363779527559,"text-left":137.16377952755903}` |
| `tests/guji.typ` | `line0` | `{"x":282.3637795275591,"y":219.9108661417323}` |
| `tests/guji.typ` | `line1` | `{"x":260.7637795275591,"y":219.9108661417323}` |
| `tests/guji.typ` | `after-jiazhu` | `{"x":278.76377952755905,"y":219.9108661417323}` |
| `tests/guji.typ` | `inline` | `{"jz":[48.0,12.0],"jz2":[24.0,12.0],"jm":[0.0,12.0],"mp":[0.0,12.0],"pp":[0.0,12.0],"qd":[60.0,12.0],"xn":[24.0,12.0],"kr":[12.0,12.0],"ok":[12.0,12.0],"tw":[24.0,12.0],"qw":[36.0,12.0]}` |
| `tests/guji.typ` | `shapes` | `{"pj":[31.2,45.599999999999994],"s1":[56.69291338582677,56.69291338582677],"s2":[22.677165354330707,45.354330708661415],"s3":[45.354330708661415,68.03149606299213]}` |
| `tests/guji.typ` | `page` | `{"page":5,"side":"left","ml":137.16377952755903,"mr":119.16377952755904}` |
| `tests/guji.typ` | `after-breakable` | `{"x":239.1637795275591,"k":1.9999999999999978}` |
{"name":"inline-note-start","value":[48.0,12.0]}]warning: unknown font family: 全字庫正楷體     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: tw-kai-98_1     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: 楷体     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: simkai     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: 华文楷体     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: kaiti sc     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: source han serif tc     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: noto serif tc     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: 宋体     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^warning: unknown font family: noto serif cjk sc     ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\presets\guji.typ:2222:10     │2222 │     font: font,     │           ^^^^| `tests/ja.typ` | `em` | `10.0` |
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
| `tests/ja.typ` | `num-roman` | `"\"iii\""` || `tests/kernel.typ` | `deco-underline` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-overline` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-strike` | `[20.0,10.0]` |
| `tests/kernel.typ` | `deco-underline-latin` | `[11.950000000000001,10.0]` |
| `tests/kernel.typ` | `super` | `[6.0,6.0]` |
| `tests/kernel.typ` | `sub` | `[6.0,6.0]` |
| `tests/kernel.typ` | `shift` | `[10.0,10.0]` |
| `tests/kernel.typ` | `columns` | `[100.0,60.0]` |
{"name":"columns-separator","value":[100.0,60.0]}]warning: unknown font family: noto serif cjk jp  ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\tests\kernel.typ:7:40  │7 │ #set text(size: 10pt, lang: "ja", font: ("Harano Aji Mincho", "Noto Serif CJK JP"))  │                                         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^]warning: unknown font family: noto serif cjk jp    ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\core.typ:168:17    │168 │   set text(font: p.fonts, lang: p.lang, region: p.region, size: size, dir: ttb)    │                  ^^^^^^^warning: unknown font family: hiragino mincho pron    ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\core.typ:168:17    │168 │   set text(font: p.fonts, lang: p.lang, region: p.region, size: size, dir: ttb)    │                  ^^^^^^^warning: document did not converge within five attempts = hint: see 1 additional warning for more details = hint: see https://typst.app/help/convergence for helpwarning: metadata position did not stabilize    ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\core.typ:502:10    │502 │   let p = me.location().position()    │           ^^^^^^^^^^^^^^^^^^^^^^^^    ·599 │         [#metadata(()) <tategaki-note>]    │           ------------ metadata was created here    │    = hint: the following positions were observed:      - run 1: none      - run 2: none      - run 3: none      - run 4: page 1 at (249pt, 355pt)      - run 5: page 1 at (249pt, 360pt)      - final: page 1 at (249pt, 370pt)| `tests/tw.typ` | `punct` | `{"em":10.0,"stop":["。","，","、","；","：","？","！","．"],"noto-centered":[-0.005,0.0],"noto-corner":[-0.281,-0.28049999999999997]}` |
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
{"name":"spread-double","value":[10.0,26.25]}]warning: unknown font family: noto serif tc    ┌─ \\?\C:\Users\mei\dsh\.research\vertical-typesetting\tategaki\core.typ:168:17    │168 │   set text(font: p.fonts, lang: p.lang, region: p.region, size: size, dir: ttb)    │                  ^^^^^^^| `tests/zh.typ` | `zh-note-4` | `[1.0,1.0]` |
| `tests/zh.typ` | `zh-note-6` | `[1.5,1.0]` |
| `tests/zh.typ` | `zh-heading` | `[5.3999999999999995,1.0]` |
| `tests/zh.typ` | `zh-indent-2` | `[2.0,0]` |
| `tests/zh.typ` | `zh-zhi` | `[6.5,2.56]` |
| `tests/zh.typ` | `zh-note-xu-cells` | `[6.5,1.0]` |<!-- last-run:end -->
