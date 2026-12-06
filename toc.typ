//! tategaki toc —— 目录：内核 `outline` 的薄封装（竖排 / 横排通用）。
//!
//! 条目由内核 `outline` 按**文档自然顺序**生成（不预设顺序、不手工编排）；
//! 本文件只做三件事：
//!
//! 1. 条目标题取 `title-text`（源文件里 `= 卷题#zhu[注]` 的注不进目录）；
//! 2. 页码沿用正文口径（`<tategaki-front-end>` 之前的页不编号）；
//! 3. 分栏交给内核 `outline(columns:)`——分几栏是 `outline` 自己的参数；栏的轴向 /
//!    间距 / 分隔线 / 是否平衡全部走 `columns` 元素自己的设置
//!    （`set columns(axis: …, gutter: …, separator: …, balanced: …)`），与 `columns()`
//!    元素同源。竖排 `axis: "inline"` = 上下两栏，`"block"` = 左右两栏；横排就是
//!    普通左右分栏。目录大题跨全部栏。
//!
//! 引导点用条目自带的 `it.fill`（typst 默认），页码在行尾（竖排 = 列底）；
//! 层级缩进由 `outline(indent:)` 给出（篇题比卷题多缩 1 格）。

#import "core.typ": title-text, tcy, tcy-off

/// 目录页码按方向排。
///
/// - `"upright"`：縦中横（正立），显式 `tcy`；
/// - `"sideways"` / `"auto"`：侧排（躺倒），与**正文页码（ノンブル）同机制**——正文页码由
///   core 的 `marginal-v` 画在页面前景里并把 `tcy-off` 置真，目录页码照做。多位数字躺倒；
///   单个数字由内核按 ttb 默认正立（与正文页码一致，不是縦中横）。
///
/// `tcy-off` 是**按排版顺序全局生效**的状态：写在盒子 / 代码块里也挡不住后面的内容
/// （实测 `tcy()` 自己的 `tcy-off.update(true)` 会让后面所有自动縦中横失效）。所以排完
/// 页码立刻把状态恢复成进来时的值，否则目录之后的正文会失去自动縦中横。
#let toc-number(page, dir) = {
  // 单个数字不套 `tcy()`：内核在 ttb 里本来就把它正立，`tcy()` 反而会转成躺倒（实测）。
  // 非字符串的页码（`numbering(...)` 之类的内容块）按多位处理。
  let multi = if type(page) == str { page.len() > 1 } else { true }
  if dir == "upright" and multi {
    tcy(page)
  } else {
    tcy-off.update(true)
    page
  }
  // 恢复成默认的 `false`：`tcy-off` 按排版顺序全局生效，不恢复的话目录之后的正文会失去
  // 自动縦中横。**不能**读回进来时的值再恢复——实测连续多个页码时读到的仍是 `true`，
  // 恢复不掉（状态读取与同一区域内的更新不同步）。
  tcy-off.update(false)
}

/// 一条目录条目：标题文字 + 引导点（`it.fill`）+ 页码，包成指向正文的链接。
///
/// 缩进 / 前缀交给内核的 `it.indented` / `it.prefix`，这里只换标题文字与页码。
#let toc-entry(it, page, entry-size: 0.9em, font: none, fill: auto, number-dir: "auto") = link(
  it.element.location(),
  it.indented(it.prefix(), {
    set text(size: entry-size)
    if font != none { set text(font: font) }
    title-text(it.element.body)
    let filler = if fill == auto { it.fill } else { fill }
    if filler != none { box(width: 1fr, filler) } else { h(1fr) }
    toc-number(page, number-dir)
  }),
)

/// 目录。
///
/// - `title`：目录大题（跨全部栏）；`none` 不排。
/// - `count`：分几栏。竖排默认 2（上下两栏），横排传 1。
/// - `gutter`：栏间距。
///
/// 栏的轴向不在这里给：按内核 `columns` 元素的设置走（`set columns(axis: …)`），
/// 竖排 `"inline"` = 上下两栏、`"block"` = 左右两栏。
/// - `num`：页码格式函数（`(n) => …`）。
/// - `levels`：收哪些层级（1 起）。
/// - `offset`：页码偏移；`auto` = 用 `<tategaki-front-end>` 标记算前置页数。
/// - `entry-size`：条目字号（相对正文）。
/// - `entry-spacing`：条目之间的块间距；`auto` = 段内行距（条目落在界行上），
///   `0pt` = 一字一格紧排（刻本目录用）。
/// - `indent`：每层缩进（`auto` = 1 格 = `entry-size`）。
/// - `font`：条目字体（`none` = 继承）。
/// - `fill`：条目里的引导点；`auto` = 用内核 `outline` 自带的 `it.fill`（默认引导点），
///   `none` = 不铺点、标题与页码之间留空白（有界行分格的刻本目录用）。
/// - `number-dir`：页码方向。`"auto"`（默认）= 跟随正文页码（ノンブル）的方向，即侧排
///   （多位数字躺倒、单数字由内核正立）；`"upright"` = 縦中横（正立）；`"sideways"` = 侧排。
///   见 `toc-number`：外层的自动縦中横规则（`tcy-rule`）在目录里不可靠（`tcy-off` 状态按
///   排版顺序全局泄漏，第一个縦中横之后全部失效），所以页码方向在这里显式给。
#let toc(
  title: "目　錄",
  count: 2,
  gutter: 1.5em,
  num: (n) => str(n),
  levels: (1, 2),
  offset: 0,
  entry-size: 0.9em,
  entry-spacing: auto,
  indent: auto,
  font: none,
  fill: auto,
  number-dir: "auto",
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
    let entry = toc-entry(it, pg, entry-size: entry-size, font: font, fill: fill, number-dir: number-dir)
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
    indent: ind,
  )
}
