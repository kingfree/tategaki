//! 中华书局式繁体竖排预设（「新編諸子集成」那种版面）。
//!
//! 目标版面取自《四書章句集注》（中华书局，新編諸子集成）扫描本逐页量出来的比例：
//!
//! - 大 32 开 140 × 203 mm，右綴じ；
//! - 正文 11pt、行送 1.56、每列 44 字 × 17 列（版心约 105 × 171 mm）；
//! - **双行小字夹注**（注 0.5em，两小列、右列读到底再读左列），无括号；
//! - 章旨（「右經一章……」）**另起一列、低 2 格**、与經文同字号；
//! - 章题（「大學章句」）1.35em，紧跟的注与正文接在同一列；
//! - 无版框、无界行；书眉在**天头小口**（竖排，偶数页书名 / 奇数页篇名），
//!   页码在**地脚小口**（汉字数字，竖排）；
//! - 标点用大陆直排位置（点号在字面右上），所以 `book(preset: "cn")`。
//!
//! 与 `guji` 预设的分工：guji 是「刻本」（版框、界行、版心、朱笔句读、乌丝栏），
//! zh 是「排印本」（干净版面、现代标点、书眉页码在版心外）。两者的双行夹注是同一套
//! 行内盒实现（这里直接转调 `guji-jiazhu` / `guji-jiazhu-xu`，避免两处维护）。
//!
//! ```typst
//! #import "@preview/tategaki:0.3.4": zh-book, zh-heading, zh-note, zh-zhi
//! #show: zh-book.with(title: [四書章句集注], header-odd: [大學章句])
//! #zh-heading[大學章句]#zh-note[大，舊音泰，今讀如字。]子程子曰……
//! ```
#import "../core.typ": book, book-mark, layout-geom, number-fmt, page-fore, side-line, title-inline, inline-note-line
#import "../marks.typ": as-note, circle-rule, heading-rule, quote-block, shuming-rule, xian-mark
#import "../source.typ": source-marks
#import "guji.typ": guji-jiazhu, guji-jiazhu-xu

// 
umbering 是 typst 内建函数，但 zh-book 的参数也叫 
umbering（字符串）会把它遮住，
// 别名 `number-fmt` 统一由 `core.typ` 提供，预设不再各存一份。
// `number-fmt` 由 `core.typ` 提供。

/// 汉字**位值**页码：47 → 「四七」、201 → 「二〇一」、8 → 「八」。
///
/// 中华书局本（以及台大本）正文与目录的页码都是位值写法，不是「四十七」。
///
/// 转调内核的汉字位值数字样式（计数符号 `〇`）：逐位映射由内核负责，这里只做薄包装。
#let cn-pos(n) = numbering("〇", n)

/// zh-book 的版心几何，供目录两栏等**页面前景**排版用。
///
/// 直接转调 `core.layout-geom`（唯一的几何来源）。返回
/// `(pw, ph, m, size, lead, pitch, line-length, block-extent, chars-per-line, lines)`。
#let zh-geometry(
  paper: "d32",
  font-size: 11pt,
  chars-per-line: 44,
  lines: 17,
  line-pitch: 1.56,
  margin: auto,
) = layout-geom(
  paper: paper,
  font-size: font-size,
  chars-per-line: chars-per-line,
  lines: lines,
  line-pitch: line-pitch,
  margin: margin,
)

// ───────────────────────── 字体 ─────────────────────────

/// 中华书局式用**繁体宋体**（不是楷体）：Noto Serif CJK TC 优先，其次系统里的繁体明体。
#let zh-fonts = (
  "Noto Serif CJK TC",
  "Source Han Serif TC",
  "Songti TC",
  "PMingLiU",
  "MingLiU",
  "SimSun",
)

// ───────────────────────── 行内构件 ─────────────────────────

/// 章题：字号放大但**列距不变**（逐字 1em 厚盒、字形向行间对称溢出），行内返回，
/// 所以「章题后紧跟的注 / 正文」能接在同一列——中华书局本就是这样：
/// 「大學章句」下面紧接着小字「大，舊音泰，今讀如字。」，再下面才是經文。
///
/// 中华书局本里**篇题 / 序题是加粗的**（「大學章句」「大學章句序」「中庸章句」……），
/// 而章旨（「右傳之三章。」）与章题（「釋止於至善。」）与正文同重、不加粗。所以
/// `weight` 默认 `"bold"`，要同重时传 `weight: auto`。
#let zh-heading(body, size: 1.35em, fill: auto, weight: "bold") = title-inline(
  body,
  size: size,
  fill: fill,
  weight: weight,
)

/// 注（双行小字夹注）：0.5em、两小列、无括号。整条注是一块不可断的行内盒，
/// 一列排不下会整块移到下一列；需要跨列续排用 `zh-note-xu`。
///
/// - `body`：注文（`str` 或带行内标记的 content）。
/// - `size`：注文字号（相对正文），默认 0.5em。
#let zh-note(body, size: 0.5em, fill: black) = guji-jiazhu(body, size: size, fill: fill, bracket: false)

/// 跨列续注：按**格子**切段（`first-cells` = 本列还剩几格，`cells` = 之后每段几格）。
/// 段长由调用方按版面算（中华书局本是严格字格版面，正文每字 1 格、注每段 `4×格子` 个原子），
/// 排满一列自然落到下一列列首。参数同 `guji-jiazhu-xu`。
#let zh-note-xu(
  body,
  cells: auto,
  first-cells: auto,
  rows: auto,
  size: 0.5em,
  fill: black,
) = guji-jiazhu-xu(
  body,
  cells: cells,
  first-cells: first-cells,
  rows: rows,
  size: size,
  fill: fill,
  bracket: false,
)

/// 单行小注（中华书局本 / 台大本的集注版式）：小字沿本列继续排，不占额外列宽。
///
/// 参考本实测（中华书局 p21、p25；台大 p31、p60）：集注是**单行小注**——注文自成
/// 一列（列距与正文相同），字号约 0.73–0.76em，**不缩进**、不加括号，和经文在同一个
/// 列流里续排；标点占整格。所以这里用 `inline-note-line`（文本流，保留禁则与标点挤压），
/// 而不是 `zh-note` / `zh-note-xu` 的双行夹注（那是刻本体例，见 `guji` 预设）。
///
/// - `body`：注文。
/// - `size`：注文字号（相对正文），默认 0.75em。
/// - `fill`：颜色，默认继承。
#let zh-note-line(body, size: 0.75em, fill: auto) = inline-note-line(body, size: size, fill: fill)

// ───────────────────────── 行间线：书名号 / 专名号 ─────────────────────────
//
// 中华书局点校本在**校勘记**里引书名时用甲式书名号（波浪线，例：中庸 p19「論語無能字」
// 的「論語」左侧一条波浪线），正文与集注散文里不标；台大本完全不用书名号。两本都
// **不用专名号**。所以这两个函数是「需要时手动标注」的能力，默认不装任何自动规则。

/// 书名号甲式（波浪线 `﹏`）：直排时画在文字**左侧**，逐字簇一个盒子、可跨列断开。
/// 详见 `core.typ` 的 `book-mark`。
#let zh-shuming(body, stroke: 0.5pt, gap: 0.12em, amp: 0.04em, period: 0.5em) = book-mark(
  body,
  stroke: stroke,
  gap: gap,
  amp: amp,
  period: period,
)

/// 专名号（直线）：直排时画在文字**左侧**（CLReq 5.6.1）。
#let zh-xian(body, stroke: 0.5pt, gap: 0.12em) = side-line(
  body,
  side: "left",
  stroke: stroke,
  offset: gap,
)

/// 列内缩进：`n` 格空白。**必须用零高盒子**——行首的 `h()` 会被行分割器吃掉。
#let zh-indent(n) = box(width: n * 1em, height: 0pt)

/// 源文档标记（见 `source-marks`）。
///
/// - `note-size`：集注字号（单行小注）。
/// - `quote-cells`：`#yin` 引文单元整段低几格。
/// - `xian-color` / `xian-side` / `xian-stroke`：专名号的颜色 / 侧别 / 线型。
/// - `colors`：五类标记的设色（见 `siku-colors`），`none` 保持单色。
#let zh-marks(
  note-size: 0.75em,
  quote-cells: auto,
  xian-color: auto,
  xian-side: "left",
  xian-stroke: 0.5pt,
  colors: none,
) = source-marks(
  note: (b) => as-note(zh-note-line(b, size: note-size)),
  quote: (b) => {
    if quote-cells != auto {
      quote-block(b, cells: quote-cells)
    } else {
      // 引文整段低「**正文首行缩进 + 1**」格：正文默认缩 2 格，引文就是 3 格；文档自己设了 n 格
      // （`#set par(first-line-indent: n * 1em)`）就是 n + 1 格——比正文多一格才显得是引文。
      context {
        let fli = par.first-line-indent
        let amount = if type(fli) == dictionary { fli.amount } else { fli }
        let n = if type(amount) == length { amount / 1em } else { 0 }
        quote-block(b, cells: n + 1)
      }
    }
  },
  xian: (b) => xian-mark(b, side: xian-side, stroke: xian-stroke, color: xian-color),
  colors: colors,
)

/// 章旨（「右經一章……」「右傳之N章……」）：另起一列、低 2 格、与經文同字号。
///
/// 返回的是「换列 + 缩进 + 正文」，**不含**后面的章题——章题由调用方接着排
/// （中华书局本把章题排在同一列、不缩进，例如「右傳之首章。釋明明德。」）。
#let zh-zhi(body, indent: 2) = {
  linebreak()
  zh-indent(indent)
  body
}

// ───────────────────────── 模板 ─────────────────────────

/// 中华书局式竖排书籍模板。
///
/// - `paper`：`"d32"`（140 × 203 mm，大 32 开）等，见 `core.papers`。
/// - `font-size` / `chars-per-line` / `lines` / `line-pitch`：字格参数，默认按参考本量得的
///   11pt / 44 字 / 17 列 / 1.56。
/// - `title`：书名（书眉默认值）。
/// - `header-odd` / `header-even`：奇数页 / 偶数页书眉；`auto` = 用 `title`。
///   参考本是「偶数页书名、奇数页篇名」，所以调用方一般传 `header-odd: [大學章句]`。
/// - `number`：是否排页码；`numbering`：页码格式（默认汉字 `"一"`）。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`。
/// - `body`：正文。
#let zh-book(
  paper: "d32",
  font-size: 11pt,
  chars-per-line: 44,
  lines: 17,
  line-pitch: 1.56,
  font: zh-fonts,
  title: none,
  header-odd: auto,
  header-even: auto,
  number: true,
  numbering: "一",
  page-offset: 0,
  margin: auto,
  // 額外的页面前景內容（與書眉 / 页碼同一層，頁面座標）。目錄的上下兩欄用它畫。
  foreground-extra: none,
  // 嚴格字格：不做兩端對齊的拉伸（實測 justify: true 會把字距拉到 1.12em）。
  justify: false,
  // 半角標點：中華書局本實測（逐像素）——「，」佔半格、點號在半格內；「：」+「「」
  // 合佔一格（各半格）；「」」「「」各半格；句末「。」「！」「？」仍佔整格。
  // 內核 `punct-adjust: "half"` 給的正是這個（`auto` / `grid` / `solid` 都不給固定半角；
  // 字體 `hwid` 特性會連帶影響全角括號與全角拉丁，且不處理句末二分アキ）。
  // 禁則（列首不排收尾標點）仍由內核的行分割器負責。
  punct-adjust: "half",
  // 标题（`= ` 卷题 / 序题、`== ` 篇题）
  heading-size: 1.7em,
  heading-sub-size: 1.2em,
  heading-weight: "bold",
  heading-font: none,
  heading-after: 1em,
  // 标题描边：本机字体只有 Regular（没有粗体字重），`weight: "bold"` 会落空，用描边加粗。
  heading-stroke: 0.35pt,
  // 标题块与后文之间的空隙（竖排里是**列间**的空隙；`heading-after` 是标题字与标题体内
  // 的注之间的行内空隙）。
  heading-below: 1em,
  // 书名号：源文里的《…》换成甲式波浪线（zh 预设默认替换）
  shuming: true,
  shuming-color: auto,
  // 正文段落首行缩进：默认**两格**（中華書局式）。`#yin` 引文单元按「首行缩进 + 1」格缩进
  // （见 `zh-marks`）：正文缩 2 格时引文就是 3 格；文档自己设了 n 格就是 n + 1 格。
  first-line-indent: 2em,
  body,
) = {
  let g = layout-geom(
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
  )
  // 书眉 / 页码：竖排、贴天头 / 地脚的小口侧，走 core 的 `page-fore`（`marginal-v` 引擎）。
  // 中华书局本的书眉 / 页码位置是**绝对值**（7mm / ph−16mm），所以用 `dy` 覆盖默认比例。
  let fore = page-fore(
    g,
    title: title,
    header-odd: header-odd,
    header-even: header-even,
    header-size: 0.78 * font-size,
    header-dy: 7mm,
    number: number,
    numbering: numbering,
    number-size: 0.78 * font-size,
    number-dy: g.ph - 16mm,
    page-offset: page-offset,
    extra: foreground-extra,
  )
  show: book.with(
    preset: "cn",
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
    foreground: fore,
    footer: none,
    punct-adjust: punct-adjust,
    justify: justify,
  )
  // `set` 只作用于同一个块内后续内容，所以放在 `book` 的 body 前面即可。
  set text(font: font)
  // 标题：顶格（不吃段落首行缩进）+ 描边加粗 + 与后文之间留 `heading-below` 的列间空隙。
  show heading: it => block(
    below: heading-below,
    {
      set par(first-line-indent: 0em)
      heading-rule(
        it,
        base: font-size,
        size: heading-size,
        sub-size: heading-sub-size,
        weight: heading-weight,
        font: heading-font,
        after: heading-after,
        stroke: heading-stroke,
      )
    },
  )
  show: shuming-rule.with(enable: shuming, color: shuming-color)
  set par(first-line-indent: first-line-indent)
  // 中西文之间的空格按**半角**（0.5em）排：竖排里 ASCII 空格的沿行推进量是整格（实测 1em），
  // 中西文之间留整格太宽。只动「汉字 ↔ 西文」两侧的空格，西文词与词之间的空格不变。
  show regex("[\u{4E00}-\u{9FFF}\u{3400}-\u{4DBF}] [\u{0021}-\u{007E}]|[\u{0021}-\u{007E}] [\u{4E00}-\u{9FFF}\u{3400}-\u{4DBF}]"): it => {
    let cs = it.text.clusters()
    cs.at(0) + h(0.5em) + cs.at(2)
  }
  body
}
