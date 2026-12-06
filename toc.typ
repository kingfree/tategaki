//! tategaki toc —— 目录：内核 `outline` 的薄封装（竖排 / 横排通用）。
//!
//! 条目由内核 `outline` 按**文档自然顺序**生成（不预设顺序、不手工编排）；
//! 本文件只做三件事：
//!
//! 1. 条目标题取 `title-text`（源文件里 `= 卷题#zhu[注]` 的注不进目录）；
//! 2. 页码沿用正文口径（`<tategaki-front-end>` 之前的页不编号）；
//! 3. 分栏交给内核 `outline(columns:, columns-axis:)`——竖排 `"inline"` = 上下两栏，
//!    `"block"` = 左右两栏；横排就是普通左右分栏。目录大题跨全部栏。
//!
//! 引导点用条目自带的 `it.fill`（typst 默认），页码在行尾（竖排 = 列底）；
//! 层级缩进由 `outline(indent:)` 给出（篇题比卷题多缩 1 格）。

#import "core.typ": title-text

/// 一条目录条目：标题文字 + 引导点（`it.fill`）+ 页码，包成指向正文的链接。
///
/// 缩进 / 前缀交给内核的 `it.indented` / `it.prefix`，这里只换标题文字与页码。
#let toc-entry(it, page, entry-size: 0.9em, font: none) = link(
  it.element.location(),
  it.indented(it.prefix(), {
    set text(size: entry-size)
    if font != none { set text(font: font) }
    title-text(it.element.body)
    if it.fill != none { box(width: 1fr, it.fill) } else { h(1fr) }
    page
  }),
)

/// 目录。
///
/// - `title`：目录大题（跨全部栏）；`none` 不排。
/// - `count`：分几栏。竖排默认 2（上下两栏），横排传 1。
/// - `axis`：`"inline"`（竖排 = 上下两栏）/ `"block"`（竖排 = 左右两栏）/ `"auto"`。
/// - `gutter`：栏间距。
/// - `num`：页码格式函数（`(n) => …`）。
/// - `levels`：收哪些层级（1 起）。
/// - `offset`：页码偏移；`auto` = 用 `<tategaki-front-end>` 标记算前置页数。
/// - `entry-size`：条目字号（相对正文）。
/// - `entry-spacing`：条目之间的块间距；`auto` = 段内行距（条目落在界行上），
///   `0pt` = 一字一格紧排（刻本目录用）。
/// - `indent`：每层缩进（`auto` = 1 格 = `entry-size`）。
/// - `font`：条目字体（`none` = 继承）。
#let toc(
  title: "目　錄",
  count: 2,
  axis: "inline",
  gutter: 1.5em,
  num: (n) => str(n),
  levels: (1, 2),
  offset: 0,
  entry-size: 0.9em,
  entry-spacing: auto,
  indent: auto,
  font: none,
) = {
  let ind = if indent == auto { entry-size } else { indent }
  set columns(gutter: gutter)
  show outline.entry: it => context {
    // 页码沿用正文口径：前置页（封面 / 目录）不计入。
    let off = if offset == auto {
      let hits = query(<tategaki-front-end>)
      if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
    } else {
      offset
    }
    let pg = num(it.element.location().page() - off)
    let entry = toc-entry(it, pg, entry-size: entry-size, font: font)
    // 条目之间的块间距：`auto` 沿用 outline 自带的 `above` = 段内行距（竖排里
    // 每个条目正好占一个行送、落在界行上）；给数值则用它（`0pt` = 一字一格紧排）。
    if entry-spacing == auto {
      set block(below: 0pt)
      entry
    } else {
      set block(above: entry-spacing, below: 0pt)
      entry
    }
  }
  outline(
    title: title,
    depth: calc.max(..levels),
    columns: count,
    columns-axis: axis,
    indent: ind,
  )
}
