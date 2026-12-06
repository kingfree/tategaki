//! tategaki toc —— 目录（竖排 / 横排通用）。
//!
//! 条目由 `query(heading)` **按文档自然顺序**生成（不预设顺序、不手工编排）：
//! `= `（卷题 / 序题）与 `== `（篇题）各占一行（竖排里是各占一列），
//! 标题起首、引导点填满、页码齐行尾。
//!
//! 竖排默认**上下两栏**（`columns: 2, axis: "inline"`，内核的沿行方向分栏）；
//! 横排传 `columns: 1`。

#import "core.typ": title-text

/// 目录。
///
/// - `title`：目录大题；`none` 不排。
/// - `columns`：分几栏。竖排默认 2（上下两栏），横排传 1。
/// - `axis`：`"inline"`（竖排 = 上下两栏）/ `"block"`（竖排 = 左右两栏）/ `"auto"`。
/// - `gutter`：栏间距。
/// - `num`：页码格式函数（`(n) => …`）。
/// - `dot`：引导符。
/// - `indent`：按 heading 层级（1 起）的缩进格数数组。
/// - `offset`：页码偏移（前置页数）。
/// - `levels`：收哪些层级。
/// - `title-size` / `entry-size`：字号（相对正文）。
/// - `font`：条目字体（`none` = 继承）。
#let toc(
  title: "目　錄",
  title-size: 1.4em,
  entry-size: 0.9em,
  count: 2,
  axis: "inline",
  gutter: 1.5em,
  num: (n) => str(n),
  dot: "・",
  indent: (0, 1, 2),
  offset: 0,
  levels: (1, 2),
  font: none,
) = context {
  // `offset: auto`：前置页结束处有 `front-end` 标记，页码与正文一致地从 1 起。
  let off = if offset == auto {
    let hits = query(<tategaki-front-end>)
    if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
  } else {
    offset
  }
  let hs = query(heading)
  let items = ()
  for h in hs {
    let d = h.at("depth", default: 1)
    if levels.contains(d) {
      items.push((depth: d, text: title-text(h.at("body")), page: h.location().page()))
    }
  }
  let body = layout(size => {
    let band = size.width
    let em = text.size
    let out = ()
    if title != none {
      out.push(box(width: band, height: 0pt, text(size: title-size, weight: "bold", title)))
      out.push(linebreak())
    }
    let dw = measure(text(size: entry-size, dot)).width
    for it in items {
      let ind = indent.at(it.depth - 1, default: 0)
      let t = measure(text(size: entry-size, it.text)).width
      let p = measure(text(size: entry-size, num(it.page - off))).width
      let avail = band - ind * em - t - p - 0.5 * em
      let nd = int(calc.max(0, calc.floor(avail / dw)))
      out.push(box(width: band, height: 0pt, {
        if ind > 0 { box(width: ind * em, height: 0pt) }
        if font != none { set text(font: font) }
        text(size: entry-size, it.text)
        text(size: entry-size, dot * nd)
        text(size: entry-size, num(it.page - off))
      }))
      out.push(linebreak())
    }
    out.join()
  })
  if count <= 1 {
    body
  } else {
    columns(count, gutter: gutter, axis: axis, balanced: false, body)
  }
}
