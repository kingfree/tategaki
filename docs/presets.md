# 预设与公共层

`tategaki` 分两层：`core.typ` 是与语言无关的原语，`presets/*.typ` 只放各语言的默认值与规则。
`lib.typ` 把两者一起导出。

## 公共层 `core.typ`

| 函数 | 作用 |
|---|---|
| `papers` / `presets` | 纸张表（毫米）与区域预设（语言 / 地区 / 字体链） |
| `tate(body)` | 只把作用域切成竖排 |
| `upright(body)` / `upright-image(path, ...)` | 把内容 / 图片在页面上正立（抵消页面层的 90° 旋转） |
| `side-line(body, side:, stroke:, offset:)` | 行间线：`"left"` = `overline`（专名号 / 书名号 / 傍线在左），`"right"` = `underline`（傍线 / 着重线在右）；可跨列断开 |
| `book-mark(body, stroke:, gap:, amp:, period:)` | 书名号甲式（左侧波浪线）：逐字簇一个盒子，可跨列断开、同列内相位连续。波浪线放在**零宽**行内盒里（`place` 在 `box` 里仍占行内空间，直接 `box({ place(…); c })` 会让盒子变成 2em 宽、波浪线错位一格） |
| `marginal-v(geom, content:, odd:, even:, side:, edge:, binding:, size:, indent:, only:)` | 竖排页边内容（书眉 / 柱 / 页码），画在**页面前景**里。只用 `place`、不包 100% 高的 `block`（前景里两个 100% 高的块会让整个前景溢出、两个块都不渲染） |
| `book(...)` | 竖排书籍模板：右綴じ、奇偶页镜像页边距、字詰め / 行数、行送、横排页眉与页码 |
| `tcy(body, fit:)` | 縦中横（2–3 位数字横排塞进一格）；`fit: "shrink"`（默认）盒子恒为 1zw × 1zw，`"extend"` 不缩放、厚度取自然宽度 |
| `tcy-rule(enable:, digits:, min-digits:, pattern:, gap:, body)` | 自动縦中横的 show rule；`gap` 在盒子前后各加一段弱空格（行首行末自动消失），用于 CLReq 2.1.3 的中西文间距 |
| `ruby(base, reading, size:)` | 简单注音（占行内位置） |
| `side-note(base, reading, kind:, size:, side:, spread:, align:, offsets:)` | 旁注引擎：注音层 `place` 到盒外，不撑厚行；长度不等时按 2:1 调整字间；`offsets` 给每个注音项一个 `(dx, dy)` 偏移（注音调号定位用） |
| `inline-note(body, size:, bracket:, bracket-scale:, gap:)` | 行内双行小注（割注 / 夹注） |
| `inline-note-line(body, size:, fill:, bracket:, bracket-scale:)` | 单行小注（一行割注 / 点校本夹注）：小字沿本列继续排、不占额外列宽。**文本流实现**（`text(size:)`）：内核把非空行的厚度钉在段落字号上，所以列距不变、小字在列内居中，注文里的标点重新参与禁则与挤压。`body` 可以是 `str`、纯文字 content，或**带行内标记的 content**（书名号 / 专名号 / 着重号整块按注字号排） |
| `title-inline(body, size:, fill:)` | 标题字：字号大于正文但**列距不变**（逐字 1em 厚盒，字形向行间对称溢出）；返回行内内容，后面的正文 / 注可以接着排在同一列 |
| `emphasis-mark(body, mark:, size:, side:)` | 着重号 / 圏点 |
| `marginal(content:, odd:, even:, side:, binding:, indent:, gap:, v:, size:, only:)` | 柱 / 页码等页边内容，按奇偶页对齐小口或订口 |
| `punct-shift(shifts, body)` | 按字符把标点 `move` 到指定位置（值是 `(dx, dy)`，单位 em，转置空间）。`move` 是块级元素，行内用要包进显式宽度的 `box`，代价是被包住的标点不再参与内核的标点挤压 |
| `kinsoku-no-start` / `kinsoku-no-end` / `split-2` / `layer` / `regex-quote` | 内部辅助 |

两个容易踩的点：

- `punct-shift` 用 `move`，**不改变占位宽度**；实测被包住的标点**仍会参与**内核的 CLReq 标点挤压
  （「あ。」「あ。。」「「あ」」加不加它量到的宽度完全相同），所以它只挪字形、不影响断行与行内对齐。
  位移值的单位是 em 的**数字**（`(0.5, 0)`，不是 `(0.5em, 0em)`）。
- 页眉 / 页脚会继承正文的所有 show rule。要让它们不受 `tcy-rule` 影响，在页边内容外面包一层
  `context { tcy-off.update(true); marginal(...) }`。

## 日文 `presets/ja.typ`（JLReq）

完整说明（每个函数的参数、默认值、规范条文号、已知局限）见 [`docs/preset-ja.md`](preset-ja.md)。
这里是速查表：

| 函数 | 说明 | 依据 |
|---|---|---|
| `ja-book(...)` | 日文书籍模板：右綴じ、奇数页在左、柱在天头小口、ノンブル在地侧小口、行送 1.7zw、2 位数字自动縦中横；`numbering: "一"` 支持汉数字页码 | JLReq 2.2.3 / 2.6.1 / 2.6.2 / 2.6.3 / 3.2.5 |
| `ja-ruby-mono` / `ja-ruby-jukugo` / `ja-ruby-group` | モノルビ / 熟語ルビ（≥3 字退化为グループルビ）/ グループルビ（2:1 调整字间）；注音在右、1/2 字号 | JLReq 3.3.3–3.3.7 |
| `ja-ruby-text(body, auto-base:, kind:)` | 青空文庫式注音标记 `｜親文字《ルビ》` 的 show rule；自动按亲文字数分注音、决定 mono / jukugo / group | 青空文庫の慣行 |
| `ja-warichu` / `ja-warichu-pair` | 割注（自动拆两行 / 显式两行）；两行小字、行间 0、括弧为注文字号的 2 倍 | JLReq 3.4.2 |
| `ja-kenten` / `ja-bouten(body, kind:)` | 圏点：`ja-bouten` 有 7 种（ゴマ / 白ゴマ / 丸 / 白丸 / 二重丸 / 蛇の目 / ばつ）+ `mark:` 覆盖；在右、1/2 字号 | JLReq 3.3.9 / JIS X 4051 |
| `ja-bousen(body, side:)` | 傍線：右（`underline`）/ 左（`overline`），内核绘制、可跨列断开、不撑厚行 | JLReq 3.3.9 注 |
| `ja-kenten-ruby(base, reading, ...)` | 圏点＋ルビ并用（圏点在ルビ外侧） | jlreq-d §5.6.2 |
| `ja-heading(level:, lines:, ...)` | 行取り見出し：占 `N × 行送 − 行间`，不改变后面行的位置；`lines: auto` 按级别取 `(3, 2, 2)` | JLReq 4.1.6 / 2.5.2 / 4.1.3 |
| `ja-bochu(body, align:, base:)` | 行間注：小字排在正文列右侧的行间，不撑厚行 | JLReq 4.2.1 注 / 2.5.2 |
| `ja-super` / `ja-sub` | 添字：上付き在亲文字**右**、下付き在**左**，字号 0.7，不撑厚行 | JLReq 3.7.1 / 2.5.1 |
| `ja-upright` / `ja-image` / `ja-figure` | 页面正立内容 / 正立图片 / 図版（图题在图下或右，占位取行送整数倍） | JLReq 4.3.3 |
| `ja-tcy-latin(body, fit:)` | 西文略语（`PC` / `AI`）的縦中横 | JLReq 3.2.5 |

样张：`examples/ja.typ`（12 页）；排印断言：`tests/ja.typ`。

## 港台繁体 `presets/tw.typ`（CLReq / 教育部标点手册）

| 函数 | 说明 | 默认值与依据 |
|---|---|---|
| `tw-book(...)` | 繁体书籍模板 | `lang: "zh", region: "TW"`（内核据此选 CNS 标点风格）；行距下限 1.5zw（单面 1/2em；双面装传 1.625）；右装订、奇数页在左；书眉在书口侧、页码在下方书口侧；2–3 位数字縦中横 |
| `tw-punct-shift(font:)` | 标点居中校正 | 校正表 `tw-punct-shifts`：`noto`（Noto Serif CJK TC，实测已接近居中，只需极小位移）与 `pmingliu`（PMingLiU / MingLiU，点号在字面右上，需要较大位移） |
| `tw-zhuozhong(body)` | 着重号 | 在字**右**、1/2 字号（CLReq 双面装：线左点右） |
| `tw-xian(body)` | 专名号 / 甲式书名号 | 行间线在字**左** |
| `tw-bopomofo(base, reading)` | 注音符号 | 在右、1/2 字号 |

校正表的换算：实测「墨迹中心相对字面框中心的偏移 `cx(右+) / cy(下+)`」（单位 em），
转置空间里的位移是 `(dx, dy) = (-cy, cx)`。实测数据与脚本在

样张：`examples/tw.typ`（标点、引号、专名号、着重号、注音、2–3 位数字、英文）。

## 中华书局式 `presets/zh.typ`（新編諸子集成）

完整说明见 [`docs/preset-zh.md`](preset-zh.md)。速查：

| 函数 | 说明 |
|---|---|
| `zh-book(...)` | 140×203mm、11pt/1.56、44 字 × 17 列；书眉/页码是页面前景里的竖排小字 |
| `zh-heading` | 章题 1.35em，列距不变、行内返回（注可紧跟） |
| `zh-note` / `zh-note-xu` | 双行小字夹注 / 按格切段的跨列续注 |
| `zh-indent` / `zh-zhi` | 列内缩进 / 章旨（换列 + 低 2 格） |

## 古籍 `presets/guji.typ`（线装书版式）

完整说明（每个函数的签名 / 参数 / 默认值 / 依据、几何模型、出处、局限）见
[`docs/preset-guji.md`](preset-guji.md)。这里是分组速查：

| 组 | 函数 |
|---|---|
| 模板与几何 | `guji-book(...)`、`guji-geometry(...)`、`guji-frame-now(...)`、`guji-page-bg(...)`、`guji-banxin(...)`、`guji-yuwei(...)`、`guji-vtext(...)` |
| 版框 / 版心各型 | `guji-book(frame: "double" | "single" | "left-right" | none, banxin: true | false | "baikou" | "xiheikou" | "daheikou", jiehang: auto | "wu" | "zhu" | none, yuwei: "double" | "single" | none, xiangbi:, shuer:)` |
| 行内构件 | `guji-cell`、`guji-jiazhu(right, ..rest)`、`guji-jiazhu-xu(...)`（跨列续注）、`guji-judou`、`guji-quandian`、`guji-meipi`、`guji-pangpi`、`guji-xian`、`guji-image` |
| 校勘 | `guji-jiaochou-tuowen` / `-yanwen` / `-daowen` / `-wuzi` / `-charu`、`guji-jiaochou(where: "lanwai" | "juanmo" | "jiazhu")`、`guji-que` |
| 抬頭 / 訓点 | `guji-taitou(kind: "line" | "space" | "shift" | "single" | "double" | "triple")`、`guji-kaeri`、`guji-okuri`、`guji-kunten` |
| 书耳 / 牌记 / 题签 / 印章 | `guji-shuer`、`guji-shuer-face`、`guji-shuer-at`、`guji-paiji`、`guji-tiqian`、`guji-seal`、`guji-seal-at`、`guji-seal-presets`、`guji-seal-inks` |
| 工具与常量 | `guji-hansu`、`guji-abs`、`guji-split-n`、`guji-resolve-zhu`、`guji-ink`、`guji-fonts` / `-kai` / `-song` / `-fangsong`、`guji-punct-shifts` / `guji-punct-shift` |

几何模型：正文区宽 = `列数 × 行送 − 行间`，高 = `每列字数 × 字号`；界行按行送从版心右缘向左推，
与内核实际排出的列位逐列对齐。**页边距要传 `auto`**（或与 `guji-geometry` 算出的值一致），
否则版框与正文会错位。

样张：`examples/guji.typ`（6 页）；《論語集註》第 11 页左半叶的试排在
`examples/guji-samples/lunyu-p11-full.typ`；真实古籍影像的试排见 `docs/guji-samples.md`。

## 竖排行内盒的两条规则（踩过坑）

1. 行内盒的 `baseline` **只影响行厚（A / D），不影响位置**——竖排下盒子一律居中在列轴上。
2. **不要**用 `box(baseline: 50%, …)` 包 auto 高度的内容：盒高会变成内容厚度，行被撑厚，
   其后所有列相对界行错位。要么 `baseline: horizon`（`core` 的 `inline-note` / `emphasis-mark`
   都是这样），要么固定 `height: 1em` + `baseline: 50%` + `place`（厚内容用 `place` 定位）。

## 已知局限

- `side-note` 不做「注音压到邻字上」的判断，也不支持熟語ルビ在亲文字之间断行。
- `inline-note`（割注 / 夹注）默认是不可断的行内盒；`breakable: true` 时按 JLReq 3.4.3
  跨列 / 跨页断行：把注按列切成若干**不可断的段**，每段用 `split-2` / `split-units`
  **对半拆成两小列**：前一半进**右**小列、后一半进**左**小列（所以读起来是「每列先右后左」，
  不是右-左-右-左交错）；段与段之间**不加粘连**，由**行分割器**断行——第一段按「到列尾的
  剩余长度」切（紧跟前一个字、排满本列），之后的段按整列行长切，跨页由流式布局自然处理。
  剩余宽度用位置推算（竖排下沿行方向 = 页面纵向：本列剩余 = 版心下缘 − 当前位置）：
  实测不能用 `layout()` 量（`size.width` 偏短，且多段放进同一个 `layout()` 会被内核排到
  后面的正文之后、还会丢字）。
- 各预设的字体链都只是候选，缺字时由 typst 按覆盖率回退；台湾式「点号居中」需要字体本身
  提供相应字形，否则用 `punct-shift` 校正。
- 竖排下 `underline` / `overline` / `strike` 已可用（内核支持）：`underline` 在列的**右**侧、
  `overline` 在列的**左**侧、`strike` 穿过列轴，可跨列断开；`evade`（避开字形墨迹）在竖排下不生效。
  专名号 / 私名号 / 甲式书名号因此可以直接用 `overline`（`side-line`）实现。
  `side-line` 的 `offset` 是「离 em 盒边缘的距离」（underline 相对列右缘、overline 相对列左缘），
  strike 的 `offset` 相对列轴、朝页面左。
