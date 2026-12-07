# 古籍预设 `presets/guji.typ`（线装书版式）

在 `tategaki` 的竖排内核之上，用**纯用户态**原语复刻线装书版式：版框、界行、版心、
书耳、牌记、题签、夹注、句读、圈点、眉批、旁批、校勘符号与校语、抬頭、訓点、印章、
侧线、书影。

- 样张：`examples/guji.typ`（6 页，覆盖全部功能与版框 / 版心 / 界行各型）
- 真实古籍试排：`examples/guji-samples/lunyu-p11-full.typ`（《論語集註》国家图书馆影像第 11 页左半叶）
- 排印测试：`tests/guji.typ`（断言失败 = 编译失败）
- 进度与实测记录：`docs/wip/guji-full.md`

## 几何模型

内核在**转置坐标系**里排版（`measure` 的 width = 沿行方向 = 页面上向下，height = 行厚 =
页面上的列宽），页面层最后把整个区域顺时针转 90°。所以：

| 页面上的量 | 公式 |
|---|---|
| 正文区宽（流式区域） | `列数 × 行送 − (行送 − 字号)` = `列数 × 行送 − 行间` |
| 正文区高 | `每列字数 × 字号` |
| 第 `k` 条界行线的 x | `正文区右缘 + 行间/2 − k × 行送` |
| 第 `k` 列字面框 | `[正文区右缘 − k × 行送 − 字号, 正文区右缘 − k × 行送]` |
| 版框内缘 | 左右 = 列格 ± 版心宽（版心在书口侧），上下 = 正文区上下 |

界行格（相邻两条界行线之间）的中心 = 列心，所以**界行与实际列位逐列对齐**。
`tests/guji.typ` 逐列断言这一点，并用 `here().position()` 核对内核实际排出的列位。

**页边距必须传 `margin: auto`**（或与 `guji-geometry` 算出的值一致），否则版框与正文会错位。

### 行内盒的写法（内核实测）

竖排文字行的厚度 = 1em 且 **A = D = 0.5em**（`measure("字")` 在 KaiTi / Noto TC / Harano /
SimSun / PMingLiU 上都是 `h = 12pt, baseline = 6pt`）；内核把行内盒的厚度方向**居中在行的
基线上**，`baseline` 只影响行厚（A / D），不影响盒子的位置。所以本预设里所有行内构件
都写成：

```typst
box(width:, height: 1em, baseline: 50%, place(top + left, dx:, dy:, …))
```

即 `guji-cell`——盒子与字面框完全重合、不撑厚行；比 1em 厚的内容（夹注的两小列、旁批…）
用 `place` 定位。

**不要用 `box(baseline: 50%, …)` 包 auto 高度的内容**（例如 `stack(dir: ttb, …)` 排的两小列）：
盒高变成内容的厚度，A = D = 高度/2，行会被撑厚半格——旧的 `guji-jiazhu` 就是这样把整行
撑厚 0.5em、后面的列整体偏离界行（已重写）。`stack` 本身没问题：`core.typ` 的
`inline-note` 用 `baseline: horizon` + `set par(leading: 0pt)`，实测不撑厚行。

`place(top + left, dx, dy, …)` 的原点 = 盒子的沿行起点（页面上方）与页面右缘的交点；
`dx > 0` 向页面**下**（行尾），`dy > 0` 向页面**左**（`dy < 0` 出台到右侧行间）。

## 版框 / 版心 / 界行各型

| `guji-book` 参数 | 取值 | 效果 |
|---|---|---|
| `frame` | `"double"`（默认） | 四周双边，外粗内细 |
| | `"single"` | 单边（几何里 `frame-gap` 自动取 0，版框贴着正文区） |
| | `"left-right"` | 左右双边：上下单线、左右双线 |
| | `none` | 不画版框 |
| `banxin` | `true`（默认） | 画版心，象鼻按 `xiangbi` / `xiangbi-width` |
| | `false` / `none` | 不画版心 |
| | `"baikou"` | 白口（无象鼻） |
| | `"xiheikou"` | 细黑口（象鼻宽 0.22 版心宽） |
| | `"daheikou"` | 大黑口（象鼻宽 0.7 版心宽） |
| `yuwei` | `"double"`（默认） | 双鱼尾 |
| | `"single"` / `"upper"` | 单鱼尾（只有上鱼尾） |
| | `none` | 无鱼尾 |
| `banxin-layout` | `"single"`（默认） | 版心中段一列到底：书名居上，卷次、篇名接在后面，页码贴下缘 |
| | `"upper"` | 书名移到上鱼尾之上的空白段（白口专用；黑口时退回 `"single"`） |
| | `"lower"` | 两个鱼尾之间放书名，下鱼尾以下放卷次、篇名、页码（要 `yuwei: "double"` 且白口；否则退回 `"single"`） |
| | `"split"` | 鱼尾以下对半：上半书名，下半卷次、篇名、页码（`banxin-band-ratio` 分段比例，默认 0.5） |
| | `"columns"` | 并排两小列：右小列书名，左小列卷次、篇名、页码（版心宽要自己加宽，如 `banxin-width: 3`） |
| `jiehang` | `auto`（默认） | 用 `rules` / `rule-color` |
| | `"wu"` | 乌丝栏（墨线界行） |
| | `"zhu"` | 朱丝栏（朱线界行） |
| | `none` | 无界行 |

版心题名 / 卷次 / 篇名 / 页码：书名、卷次（章节）、篇名用 `title` / `volume`（或 `juan:` 数字，
自动写成「卷 + 汉数字」）/ `pianming`，页码用 `page-numbering`（默认汉字数字 `"一"`）。汉数字由
`guji-hansu` 生成（10–19 省略十位的「一」，中间只缺一位时省略零）。卷次与篇名可以**按页自动取**：
`volume: auto` 用当前卷题（`=` 级标题）全文，`juan: auto` 只取标题里的「卷N」（取不到就用全文），
`pianming: auto` 取当前篇题（`==` 级标题）；这三项画在**页面前景**（背景在正文之前排版，读不到本页
的标题），定位与背景共用 `guji-banxin-plan`，不会错开。

## 函数表

### 模板与几何

| 函数 | 签名与默认值 | 依据 |
|---|---|---|
| `guji-book` | `guji-book(paper: "a5", font-size: 12pt, chars-per-line: 20, lines: 8, line-pitch: 1.8, font: guji-fonts, lang: "zh", region: "TW", punctuation: "none", judou-color: auto, frame: "double", frame-stroke: 1pt, frame-inner-stroke: 0.4pt, frame-gap: 1.5pt, frame-pad: 0pt, rules: true, rule-stroke: 0.4pt, rule-color: black, jiehang: auto, banxin: true, banxin-side: "auto", banxin-width: 1.5, banxin-layout: "single", banxin-band-ratio: 0.5, title: none, volume: none, pianming: none, juan: none, page-numbering: "一", page-offset: 0, xiangbi: true, xiangbi-width: 0.3, yuwei: "double", yuwei-height: 0.9em, upper-ratio: 0.26, middle-ratio: 0.58, title-size: 0.8em, small-size: 0.55em, shuer: none, shuer-side: "auto", shuer-size: 0.5em, margin: auto, ink: black, zhu: guji-zhu-default, paper-color: white, body)` | 版框 / 界行 / 版心各型见上表；`punctuation`: `"none"` 白文、`"modern"` 保留现代标点、`"judou"` 转成句读号；`zhu` 是批注 / 圈点 / 句读 / 校勘 / 侧线的默认朱色（朱墨套印）；`page-offset` 只改**版心显示的页码**（显示值 = 页码 − page-offset，≤0 不显示）——**不要**用 `counter(page).update()` 调页码：计数器一动，奇偶页的版心侧 / 订口侧就翻，版框和正文会错位（实测正文压到版心上） |
| `guji-geometry` | `guji-geometry(size: 12pt, chars-per-line: 20, lines: 8, line-pitch: 1.8, banxin-width: 1.5, frame-pad: 0pt, frame-gap: 1.5pt, page: (148mm, 210mm), banxin: true, banxin-side: "auto")` → `(pw, ph, size, pitch, lead, w, h, bw, pad, gap, frame-w, frame-h, banxin, banxin-side, margin)` | 天头约占余幅六成（`top = rest-v × 0.62`），版框水平居中、书口侧让出版心 |
| `guji-frame-now` | `guji-frame-now(g, margin: auto, banxin: auto, banxin-side: auto)` → `(odd, ml, mr, side, n, xr, xl, bw, fx0, fx1, fy0, fy1, text-right, text-left, text-top, text-bottom)`；**只能在 `context` 里调用** | 右綴じ：奇数页订口在右、书口在左，版心在书口侧 |
| `guji-page-bg` | `guji-page-bg(g, margin: none, frame: "double", …)` | 画在页面背景（横排坐标系，原点 = 页面左上角） |
| `guji-banxin` | `guji-banxin(x: 0pt, y: 0pt, w: 1em, h: 10em, title: none, volume: none, pianming: none, page-number: none, layout: "single", band-ratio: 0.5, xiangbi: true, xiangbi-width: 0.3, yuwei: "double", yuwei-height: 0.9em, upper-ratio: 0.26, middle-ratio: 0.58, title-size: 0.8em, small-size: 0.55em, unit: 1em, parts: none)` | 版心上比 0.26 / 中比 0.58（刻本常见比例）；`parts` 给名称数组时只画这些部件（背景画静态的、前景画随页变化的） |
| `guji-banxin-plan` | 同 `guji-banxin` 的参数（无 `parts`）→ `(名称, dx, dy, 内容)` 数组 | 版心各部件的定位，背景与前景共用；`layout` 见上表 |
| `guji-heading-at` | `guji-heading-at(level)` → 标题文字（没有则 `""`） | 只认同一层级（`1` 卷题 / `2` 篇题）；在页面前景里能读到本页标题，所以版心的卷次 / 篇名按页取当前值 |
| `guji-yuwei` | `guji-yuwei(w, h, notch: "bottom", depth: 0.5, span: 0.62)` | 鱼尾缺口 |
| `guji-vtext` | `guji-vtext(body, size: 1em, fill: black)` | 背景 / 前景里画竖排文字（顺时针转 90°） |

### 行内构件

| 函数 | 签名与默认值 | 依据 |
|---|---|---|
| `guji-cell` | `guji-cell(width: 0pt, dx: 0pt, dy: 0pt, body)` | 行内盒底座（1em 厚、`baseline: 50%`） |
| `guji-heading` | `guji-heading(body, size: 1.3em, indent: 0, fill: auto)` | 卷端题名 / 章节标题，**行内**（不换列、列距不变）：逐字装进 1em 厚的盒子，字形只向两侧行间各溢出 (size−1em)/2。直接写 `text(size: 1.3em, …)` 时字形是左齐溢出、全挤到右边压进版心（实测字面框比 1em 宽 0.3em）。行内返回，所以「标题后紧跟的夹注」可以直接接在标题下面同一列 |
| `guji-jiazhu` | `guji-jiazhu(right, ..rest)`；`size: 0.5em`、`fill: black`、`bracket: true`（`true` / `false` / `none` / `"open"` / `"close"` / `(open:, close:)`）、`breakable: false` | 夹注：两小列齐头并排、括弧 2 倍注文字号；传统双行夹注**不带括号**（严耕望《治史经验谈》：括号是后来排印加的）。`breakable: true` 时转调 `core.typ` 的 `inline-note(..., row-align: "start", breakable: true)`：注按格切成若干不可断的格、格间不加粘连，由行分割器断行——放得下的格紧跟前字排在本列，放不下的排满本列再换列（不切段、不另起一列） |
| `guji-jiazhu-xu` | `guji-jiazhu-xu(body, rows: auto, cells: auto, first-cells: auto, size: 0.5em, bracket: true, fill: black)` | 跨列续注：把长注切成**内部平衡**的双行小注块（右小列 = 前一半、左小列 = 后一半）。读法是「右列自上而下、再左列」，所以段必须内部平衡，不能让内核在行间断。**`cells` / `first-cells` 是按格子切**：`first-cells` = 本列剩余几格（第一段），`cells` = 之后每段几格（一般 = 每列格数）；排满一列就自然落到下一列列首，段间**不插 `linebreak`**（插了会在排满的列后多空一列）。旧接口 `rows`（每段 `rows` 行 = `2×rows` 字 = `rows/2` 格）保留，但不知道本列剩余格数，只能强制换列、会留白 |
| `guji-judou-mark` | `guji-judou-mark(kind: "circle", size: 0.32em, color: auto, stroke: 0.045em)` | 句读号：落在上一字右下（沿行上 0.15em、右格线内 0.20em），零宽 |
| `guji-judou` | `guji-judou(body, color: auto, size: 0.32em, drop: true)` | 句读模式（可当 show 规则）：句＝小圈、读＝小点。`guji-book(punctuation: "judou")` 会把它同时装到**夹注**里（夹注在 `context` 里排，外层 show 规则够不到，所以 `guji-jiazhu` 读 `guji-punct-mode` / `guji-punct-judou` 自己再转一次） |
| `guji-quandian` | `guji-quandian(body, kind: "ju", color: auto, size: 0.32em, stroke: 0.045em)`；`kind`: `"ju"` 句圈 ○ / `"dou"` 读点 、 / `"zhu"` 朱笔圈点（强制朱色）/ `"zhuozhong"` 着重圈 ◎（逐字排在字右侧行间） | 元明刻本「句读符号…均加于正文右侧」；清人归有光朱、黄、黑、青四色圈点 |
| `guji-meipi` | `guji-meipi(body, size: 0.5em, color: auto, frame-top: auto, gap: 0.2em)` | 眉批：天头小字，与所在正文列对齐，零宽 |
| `guji-pangpi` | `guji-pangpi(body, size: 0.5em, color: auto, side: "right", shift: 0pt)` | 旁批：行间小字，与所批文字对齐，不撑厚行；「旁批位于正文行间，有旁批的评点本一般会取消栏线」 |
| `guji-xian` | `guji-xian(body, side: "right", double: false, color: auto, stroke: 0.5pt, gap: auto)` | 侧线（书名号 / 私名号）：走 `core.typ` 的 `side-line`（内核 `underline` / `overline`，可跨列断开）。1919 年国语统一筹备会：私名号「于名字的左边加一条直线。向来我们都用在右边」 |
| `guji-image` | `guji-image(path, width: auto, height: auto, fit: "cover", alt: none, block: false)` | 书影 / 版画：页面上正立（`core.typ` 的 `upright`）；`width` / `height` 是页面上的横 / 纵 |

### 校勘

| 函数 | 签名与默认值 | 依据 |
|---|---|---|
| `guji-jiaochou-tuowen` | `guji-jiaochou-tuowen(n: 1, size: 1em, stroke: 0.5pt, color: auto)` | 脱文（阙文）□，一格一个；出土文献释文凡例「□ 表示未能释出的字，一字一□」 |
| `guji-jiaochou-yanwen` | `guji-jiaochou-yanwen(body, color: auto, dots: 3, size: 0.09em)` | 衍文：字旁三点；《爱日斋丛抄》「於误字旁注三点」 |
| `guji-jiaochou-daowen` | `guji-jiaochou-daowen(body, color: auto, size: 0.45em)` | 倒文：两字间书「乙」；《爱日斋丛抄》「倒者，於两字间书『乙』字」 |
| `guji-jiaochou-wuzi` | `guji-jiaochou-wuzi(body, color: auto, stroke: 0.045em, grow: 0.12em)` | 误字：圈；馆中校书「或衍字，以雌黄圈」 |
| `guji-jiaochou-charu` | `guji-jiaochou-charu(body, color: auto, size: 0.5em, mark: "∧")` | 插入：∧ + 插入的小字（右侧行间）；「少者，於字侧添入」 |
| `guji-jiaochou` | `guji-jiaochou(body, where: "lanwai", pos: "tiantou", size: 0.5em, color: auto, heading: none, new-column: true, bracket: false)` | 校语三种位置：`"lanwai"` 栏外（`pos`: `"tiantou"` 天头 / `"dijiao"` 地脚 / `"bianlan"` 边栏）、`"juanmo"` 卷末（可带标题）、`"jiazhu"` 夹注 |
| `guji-que` | `guji-que(n: 1, size: 1em, stroke: 0.5pt, color: black)` | 阙文（缺字）：正文里的 □ 格，墨色 |

### 抬頭 / 訓点

| 函数 | 签名与默认值 | 依据 |
|---|---|---|
| `guji-taitou` | `guji-taitou(kind: "line", n: 1)`；`kind`: `"line"` 平抬（另起一行顶格）/ `"space"` 空格（行内空 n 格）/ `"shift"` 挪抬（行内上移 n 格）/ `"single"` `"double"` `"triple"` 单抬双抬三抬（另起一行并提高 1/2/3 格） | 教育部《重編國語辭典修訂本》「挪抬：原行空一格再写」；《國語辭典》「平抬：换行顶格再写」；道光二十九年《科场条例》三抬 / 双抬 / 单抬字样 |
| `guji-kaeri` | `guji-kaeri(base, mark: "レ", size: 0.5em, color: black, gap: 0.05em)` | 返り点：字**左下**（「返り点は、それぞれ返読する漢字の左下に、小さくつける」）；`一二三` 横画正立、`レ` 侧排 |
| `guji-okuri` | `guji-okuri(base, kana, size: 0.5em, color: black, gap: 0.05em)` | 送り仮名：字**右下**（「漢文訓読において、漢字の右下に小さく付したカタカナ」） |
| `guji-kunten` | `guji-kunten(base, kana: none, mark: none, size: 0.5em, color: black, gap: 0.05em)` | 同时加返り点（左下）与送り仮名（右下） |
| `guji-kaeri-mark` | `guji-kaeri-mark(mark, size: 0.5em, color: black)` | 返り点字面的方向处理 |

訓读文的句读点（、。）用内核的竖排位置（字面框右上），`punctuation: "modern"` 保留即可。

### 书耳 / 牌记 / 题签 / 印章

| 函数 | 签名与默认值 | 依据 |
|---|---|---|
| `guji-shuer` | `guji-shuer(body, side: "auto", size: 0.5em, stroke: 0.4pt, pad: 0.15em, fill: black)` | 书耳：版框上角（天头、**版心对侧**）的小方框。术语在线「古籍版框外边左上方或右上方的小方格」；《中国书籍装帧艺术史》「在版框左右两边栏外上角…单页码为书名，双页码为篇名」；周越然《版本与书籍》「附于下半叶（版外）左首上角」。画在页面前景（背景在正文之前排版，读不到正文里登记的状态） |
| `guji-shuer-face` / `guji-shuer-at` | `guji-shuer-face(body, size: 6pt, stroke: 0.4pt, pad: 1.5pt, fill: black, width: auto)`；`guji-shuer-at(f, g, body, side: "right", …)` | 书耳的盒子与定位（绝对长度） |
| `guji-paiji` | `guji-paiji(body, width: auto, height: auto, cols: 1, size: 1em, line-pitch: 1.6, stroke: 0.5pt, double: false, pad: 0.3em, fill: black)` | 牌记：带墨框的刻书牌记，块级（独占一列）。故宫博物院「四周围以墨框者称为牌记…多为长方形…一般置于封面页的后半页，也有置于序末、目录末、某卷末或书末的」。`width` / `height` 是牌记在页面上的横 / 纵 |
| `guji-tiqian` | `guji-tiqian(body, size: 1.6em, width: auto, stroke: 0.6pt, double: true, pad: 0.3em, fill: black, at: "top-left", inset: (x: 14mm, y: 12mm))` | 题签：封面左上角的狭长签条。中华书局「书衣左上角，往往粘贴着一枚狭长的签条」；「离天头和前口各约8～12mm」 |
| `guji-seal` | `guji-seal(content, kind: auto, size: auto, cols: auto, rows: auto, preset: none, color: "zhusha", text-color: auto, inline: false)` | 方印 / 长方印：朱文（红框红字）/ 白文（红底白字），印文**右起直行**；`size` 是长边。格子区在印面内四边各留 0.12 格（字面墨迹不会顶到印面边被裁掉） |
| `guji-seal-at` | `guji-seal-at(content, kind: auto, size: auto, cols: auto, rows: auto, preset: none, color: "zhusha", text-color: auto, page: auto, x: 0pt, y: 0pt, dx: 0pt, dy: 0pt)` | 在页面任意位置钤印（画在页面前景，不占正文位置）。`page` 可以写 `"last"`（全书最后一页，前景里用 `counter(page).final()` 解析），也可以写还没排到的页码：登记走 `metadata` + `query`，与文档顺序无关 |
| `guji-seal-presets` | `name` 姓名印（朱文、2.0cm、2 列）/ `zi` 字号印（朱文、1.6cm、1 列）/ `cang` 藏书印（白文、2.4cm、2 列） | 藏书印实测 2.1×2.1 / 2.6×1.3 / 2.9×1.8 cm（书格）；「朱文印一般边长 1.5 厘米左右，白文印 2.5 厘米左右」（《篆刻学》） |
| `guji-seal-inks` | `zhusha` 朱砂 `#C8102E` / `zhuhong` 朱红 / `yinni` 印泥 / `nijin` 泥金 / `qing` 青 / `mo` 墨 | 印泥色 |

### 字体与工具

| 函数 / 常量 | 说明 |
|---|---|
| `guji-fonts` | 楷体优先的候选链（TW-Kai → KaiTi → STKaiti → Noto Serif CJK TC → PMingLiU → SimSun …） |
| `guji-fonts-kai` / `guji-fonts-song` / `guji-fonts-fangsong` | 楷体 / 宋体明体 / 仿宋的候选链 |
| `guji-hansu(n, formal: false)` | 汉数字（0–9999） |
| `guji-abs(l)` | 把长度换成绝对长度（相对部分按当前字号解析）；**只能在 `context` 里调用** |
| `guji-as-str(c)` | content → str（单个 text 元素）；逐字处理的函数用它 |
| `guji-as-str(c)` / `guji-atoms(c)` / `guji-atoms-join(atoms, a: 0, b: none)` | content → str；content → 「字组」数组（`text` 按 cluster 拆、零宽附件并进前一组）；字组切片拼回 content。夹注切块用它们，带句读圈的 content 也能切 |
| `guji-split-n(s, cols: 2)` | 把字符串拆成 `cols` 列 |
| `guji-resolve-zhu(c)` | `auto` 时读 `guji-book` 写入的朱色；**只能在 `context` 里调用** |
| `guji-ink(c)` | 印泥色键名 → 颜色 |
| `guji-mark-gap` | 行间标记到字面框的间距（0.08em） |
| `guji-zhu-default` | 朱色默认值 `#C8102E` |
| `guji-judou(body, color: auto, size: 0.32em, drop: true)` | 现代标点 → 句读号（`。？！` 句圈、`，、；：` 读点，零宽、贴在上一字右下；`drop: true` 丢弃成对标点）。`guji-book(punctuation: "judou")` 装的就是它 |
| `<guji-seal>` / `<guji-furniture>` | `guji-seal-at` / `guji-shuer` / `guji-tiqian` 写下的登记标签（`metadata`），页面前景用 `query` 取回来画。**不是 state**：state 只能读到文档顺序上更早的更新，页面前景的位置由分页决定，正文里中途 / 卷末登记的印会读不到 |
| `guji-frame-top` / `guji-frame-bottom` / `guji-paper` / `guji-zhu` / `guji-geom` | 状态（`guji-book` 写入，各函数读取） |

## 依据（出处）

- 版框 / 界行 / 版心 / 鱼尾 / 象鼻 / 黑口白口 / 书耳：
  [北京大学《古籍版式》](https://gwh.pku.edu.cn/info/1159/1203.htm)；
  蔺德生、赵萍《古今图书收藏指南》「古籍图书知识——版本术语」
  （[PDF](https://bianke.cnki.net/lixiaoyanad/lixiaoyansiku/kj/%b9%c5%bc%ae%cd%bc%ca%e9%b0%e6%b1%be%ca%f5%d3%ef.pdf)）；
  [泉州市图书馆《古籍版式与结构》](http://www.qzlib.com.cn/fw/lfjc/escwxhb/tqxx/202501/W020250111615533116558.pdf)；
  余嘉锡《书册制度补考·朱丝栏界行》（界行「或织，或画，或朱，或墨」）。
- 书耳：术语在线（图书馆·情报与文献学名词）；《中国书籍装帧艺术史》；周越然《版本与书籍》。
- 牌记：[故宫博物院](https://www.dpm.org.cn/lemmas/244389.html)。
- 题签：[中华书局《鱼尾、象鼻、天头、地脚……这些线装书术语都是指什么？》](http://zhbc.com.cn/zhsj/wap/news/info.html?newsid=297ec13d99cca7880199cd1809ec001d)。
- 校勘符号：《爱日斋丛抄》；陶安あんど《嶽麓秦簡《僞獄等狀四種》釋文注釋》凡例。
- 圈点：[《书籍中使用句读符号当然是一件极有意义的事》](http://183.214.211.146:28081/web/downFile.aspx?id=20079)。
- 旁批 / 眉批 / 夹批：[华东师大《论小说评点的「物质文化」》](https://xbzs.ecnu.edu.cn/EN/article/downloadArticleFile.do?attachType=PDF&id=13255)。
- 抬頭：教育部《重編國語辭典修訂本》；《國語辭典》；维基百科「抬頭」（道光二十九年《科场条例》）。
- 訓点：[J-STAGE《唐詩作品の本文フルテキスト…》](https://www.jstage.jst.go.jp/article/jsik/32/1/32_2022_002/_pdf/-char/ja)；
  [researchmap 论文（返り点位置）](https://researchmap.jp/kk8083/published_papers/2287349/attachment_file.pdf)；
  Wikipedia「送りがな」。
- 印章：[书格《图书馆藏书印尺寸测量举例》](https://www.shuge.org/meet/topic/165334/)；《篆刻学》。
- 夹注：严耕望《治史经验谈》。
- 侧线 / 私名号：1919 年国语统一筹备会《请颁行新式标点符号议案（修正案）》。

## 已知局限

- **夹注是不可断的行内盒**：一列排不下时整体移到下一列，行末留白。要跨列续排用
  `guji-jiazhu-xu(cells:, first-cells:)`：**调用方要按版面格子算「本列还剩几格」**（一段占
  `c` 格 = 两小列各 `2c` 字 = `4c` 个原子），第一段用掉剩余格数、之后每段一整列，排满即换列。
  不知道剩余格数时（例如正文是内核算的行断）也可以传旧接口 `rows:`，代价是段间强制换列、
  列尾留白（`rows × 0.5` 格）。
  夹注的长度不是整数格（两小列各 n 字时长度 = `2 + ⌈n/2⌉ × 0.5` 格），夹注之后的正文会
  跟着偏移——这是刻本夹注的真实样子。
- **页面的列距与字号无关**（实测 1.3em 标题、0.85em 章旨都不改变列位）：竖排的列厚由
  `行送` 决定，大 / 小字号只影响字面框、不撑行。真正会把列撑歪的是**行内盒**：
  盒子的厚度直接进列厚（`box(height: 2em)` 会让那一列变 2em 厚），所以标题 / 注文一律
  逐字装进「厚 = 正文字号」的盒子（`title-inline` / `inline-note-line` / `guji-heading`）。
- **`guji-jiazhu(breakable: true)` 的实现与一个坑**：
  - 断行：注按格切成若干**不可断的格**，格与格之间**不加任何粘连**（不插 `linebreak()`、
    不插 `h()`），断在哪一格由**行分割器**决定——放得下的格紧跟前字排在本列，放不下的
    排满本列再换列，跨页由流式布局自然处理。实现**不用 `layout()`**（块级元素，竖排下
    「块」就是新的一列），所以注前面只要没有显式分段，就不会自己另起一列。
    跨列后仍在行送网格上的断言见 `tests/guji.typ` 第 9 节。
  - 括弧：`core.typ` 的 `inline-note` 默认把括弧当普通文本排，会被内核按「行首 / 行末约物」
    压成各半格（`inline-note(("一二三四", "甲乙丙"), row-align: "start")` 量得 3 格）；
    `bracket-box: true` 把括弧放进固定宽度的盒子，量得 4 格，与 `guji-jiazhu` 的不可断版本一致
    ——本预设的 `breakable: true` 分支传的就是 `bracket-box: true`。
- **标点位置由内核校正**：缺 `vert` 的字体里，内核按字形墨迹把点号挪到 em 盒右上角（`lang: zh` +
  `region: TW` 时居中），并保留禁则与挤压；宏包不再做 `box + move` 位移。
- **行间标记会压到界行线**：行间宽度 = `行送 − 字号`（默认 0.8em），界行线在行间正中，
  标记贴着字面框放，占的是「字与界行线之间」的半格（默认 0.4em）。訓点（0.5em）、旁批、
  插入小字比半格宽，会压到界行线上——刻本里「有旁批的评点本一般会取消栏线」，
  这类页面请用 `jiehang: none` 或加大 `line-pitch`。
- **书耳 / 题签 / 印章画在页面前景**，会盖住天头里的眉批——两者要错开。
- **旁批写在第 0 列右侧会压到版框线上**（第 0 列右侧只有半个行间）。
- `guji-taitou(kind: "shift")` 按「行内上移」实现，只用在行首或前面字数少于 `n` 的地方，
  否则会压到前面的字。按《重編國語辭典修訂本》，挪抬是「原行空一格再写」，与 `"space"` 同义。
- 字体链只是候选：全字庫正楷體（TW-Kai）在这台机器上没有，实际落到 KaiTi / STKaiti /
  Noto Serif CJK TC；缺字由 typst 按覆盖率回退，需要手动标记时用 `guji-que`。
- 竖排装饰线由内核绘制：`underline` 在列右、`overline` 在列左、`strike` 穿列轴，都能跨列断开，
  `evade: true` 时会避开字形墨迹；侧线（`guji-xian`）走的就是内核的 `underline` / `overline`。
- `examples/guji-samples/daxue-zhangju.typ` 的**正文标点是编辑加的**（据通行标点本），
  四庫本正文是白文；夹注里只有源里本来就有的句读圈。

## typst 的坑（都实测过，写预设时踩了三次）

| 坑 | 现象 | 写法 |
|---|---|---|
| `show` / `set` 规则只作用于**同一个块内**后续的内容 | 装在 `if` / `for` 块里、块内又没有后续内容时，规则**完全不生效**（`guji-book` 的三个标点模式、`marginal(size:)`、`ja-book(font:)` 都栽在这里） | 把 `body` 放进各自的块里（`if c { show …; body } else { body }`），或者用**一条**正则 + 配方里分派 |
| `move` / `scale` / `rotate` / `skew` 是**块级**元素 | 写在行内会把后面的内容挤到下一列（实测 `あ。` 变成两列） | 包进 `box(width: measure(it).width, …)`，代价见上 |
| `array.join()` 对空数组返回 `none` | 空切片 `.join()` 之后报 `type none has no method …` | 先判 `len() == 0` 返回 `[]`（`guji-atoms-join` 就是这么写的） |
| 代码块会把所有 content 语句 **join** 起来 | 不是「只保留最后一个表达式的值」（那个说法是错的） | 直接写多个 content 语句即可；要显式拼也可以 `.join()` |
| `rect` 的默认 `inset` **不是 0**（实测约 0.4em） | 用 `place(top + left, dx: pad, …)` 在 `rect` 里定位的内容会被整体推向右下——印文的四边留白从 34px 变成 54px / 15px（「印文不居中」） | 印面、牌记这类「绝对定位内容」的框一律写 `inset: 0pt` |
| `content.fields()` 的形状 | 标记文本是 `text`、序列是 `children`、带样式的 `text(…)` 是 `child` + `styles` | 逐字处理时按这三种分别处理（`guji-atoms`） |
| 逐字处理的 content 里可能带行内标记 | `guji-as-str` 返回 `none`，整条注退化成不可断 | 用 `guji-atoms` 按「字组」切，零宽附件并进前一组 |
