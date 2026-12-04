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
#import "../core.typ": book, marginal, papers, title-inline
#import "guji.typ": guji-jiazhu, guji-jiazhu-xu

// 
umbering 是 typst 内建函数，但 zh-book 的参数也叫 
umbering（字符串）会把它遮住，
// 所以先在文件作用域存一份别名。
#let number-fmt = numbering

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
#let zh-heading(body, size: 1.35em, fill: auto) = title-inline(body, size: size, fill: fill)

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

/// 列内缩进：`n` 格空白。**必须用零高盒子**——行首的 `h()` 会被行分割器吃掉。
#let zh-indent(n) = box(width: n * 1em, height: 0pt)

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
  body,
) = {
  let (pw, ph) = papers.at(paper)
  let leading = line-pitch * font-size - font-size
  let line-length = chars-per-line * font-size
  let block-extent = lines * line-pitch * font-size - (line-pitch - 1) * font-size
  // 与 `book` 的 auto 页边距公式一致（书眉 / 页码画在页面前景，要自己算版心位置）。
  let m = if margin == auto {
    let rest-v = ph * 1mm - line-length
    let rest-h = pw * 1mm - block-extent
    (
      top: rest-v * 0.48,
      bottom: rest-v * 0.52,
      inside: rest-h * 0.53,
      outside: rest-h * 0.47,
    )
  } else {
    margin
  }
  let has-head = title != none or header-odd != auto or header-even != auto
  // 书眉 / 页码：竖排、贴天头 / 地脚的小口侧。
  //
  // 为什么画在**页面前景**而不是 typst 的 header/footer：竖排书眉是「竖排的字」，
  // 而页眉区域是横排的——`text(dir: ttb)` 塞进行内会被压成零宽（字叠在一起）。
  // 前景里 `rotate(90deg, text(dir: ttb, …))` 才是页面上的正立竖排（实测）。
  let fore = context {
    let p = counter(page).get().first()
    let odd = calc.odd(p)
    let ml = if odd { m.outside } else { m.inside }
    let mr = if odd { m.inside } else { m.outside }
    let vtext(s) = rotate(90deg, reflow: true, text(dir: ttb, size: 0.78 * font-size, s))
    let head = if odd {
      if header-odd == auto { title } else { header-odd }
    } else {
      if header-even == auto { title } else { header-even }
    }
    // 小口侧：右綴じ时奇数页在左、偶数页在右；书眉 / 页码落在**页边**里，不压正文。
    let x = if odd { ml / 2 - 0.4 * font-size } else { pw * 1mm - mr / 2 - 0.4 * font-size }
    block(width: 100%, height: 100%, {
      if has-head and head != none {
        place(top + left, dx: x, dy: 7mm, vtext(head))
      }
      if number {
        place(
          top + left,
          dx: x,
          dy: ph * 1mm - 16mm,
          vtext(if page-offset == 0 { counter(page).display(numbering) } else { number-fmt(numbering, p - page-offset) }),
        )
      }
    })
  }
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
  )
  // `set` 只作用于同一个块内后续内容，所以放在 `book` 的 body 前面即可。
  set text(font: font)
  body
}
