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
/// `tcy-digits`：页码**不超过这么多位**时用縦中横（默认 3；`none` = 关闭，页码一律按
/// `dir` 排）。单位数字不套 `tcy()`——内核在 ttb 里本来就把它正立；4 位以上仍侧排。
///
/// `tcy-off` 是**按排版顺序全局生效**的状态：写在盒子 / 代码块里也挡不住后面的内容
/// （实测 `tcy()` 自己的 `tcy-off.update(true)` 会让后面所有自动縦中横失效）。所以排完
/// 页码立刻把状态恢复成进来时的值，否则目录之后的正文会失去自动縦中横。
#let toc-number(page, dir, tcy-digits: 3) = {
  // 单个数字不套 `tcy()`：内核在 ttb 里本来就把它正立，`tcy()` 反而会转成躺倒（实测）。
  // 非字符串的页码（`numbering(...)` 之类的内容块）按多位处理。
  let n = if type(page) == str { page.len() } else { none }
  // 位数判断只管**阿拉伯数字**页码：汉字数字（`numbering("〇", n)`）在竖排里本来就逐字
  // 正立，套 `tcy()` 反而会变成横排。
  let digits = type(page) == str and page.clusters().all(c => c in "0123456789")
  let upright = if dir == "upright" {
    if n == none { true } else { n > 1 }
  } else if tcy-digits != none and digits {
    n > 1 and n <= tcy-digits
  } else {
    false
  }
  if upright {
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
#let toc-entry(it, page, entry-size: 0.9em, font: none, fill: auto, number-dir: "auto", number-tcy-digits: 3, lead: 0pt) = link(
  it.element.location(),
  {
    // 登记条目行首：guji 的前景按本页各带的行首（减半个栏间距）画两带之间的分隔线。
    // **必须在 `it.indented` 之前**：层级 2 的条目会被 `indented` 推后一个缩进，登记在它之后
    // 拿到的是「缩进后的位置」，分隔线就会画进下栏第一行字的字面里（实测线在 295.8pt、
    // 下栏标题顶在 291.7pt；只排了一带的末页更糟，线直接落在上栏里）。
    [#metadata(none) <tategaki-toc-entry>]
    it.indented(it.prefix(), box(width: 100% - lead, {
      set text(size: entry-size)
      if font != none { set text(font: font) }
      // 行首间隙 `lead`；行尾的同样间隙由外层 `box(width: 100% - lead)` 给出。
      // （行尾直接写 `h(-lead)` 会被行分割器当行尾空白丢掉，实测下栏会溢出版框；
      // `block(inset: (top:, bottom:))` 在竖排里不沿行方向，间隙会消失。）
      h(lead)
      title-text(it.element.body)
      let filler = if fill == auto { it.fill } else { fill }
      if filler != none { box(width: 1fr, filler) } else { h(1fr) }
      toc-number(page, number-dir, tcy-digits: number-tcy-digits)
    }))
  },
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
  number-tcy-digits: 3,
  lead: auto,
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
    // 起始间隙：行首加 `lead`、行尾减掉同样的量（行长度不变）。上下两栏（竖排）时
    // 上栏顶格、下栏带半个栏间距，两栏观感不一致；这样两栏的文字都从同一个间隙起，
    // 分隔线两侧的空白也相等。**不判断「哪条是本栏第一条」**——那要看排版结果，
    // 而间隙又会影响排版，会反馈成环（实测 `state` 不收敛）。
    let ld = if lead == auto {
      if count > 1 and text.writing-mode != "horizontal-tb" { gutter / 2 } else { 0pt }
    } else {
      lead
    }
    let entry = toc-entry(it, pg, entry-size: entry-size, font: font, fill: fill, number-dir: number-dir, number-tcy-digits: number-tcy-digits, lead: ld)
    // 条目之间的块间距：`auto` 沿用 outline 自带的 `above` = 段内行距（竖排里
    // 每个条目正好占一个行送、落在界行上）；给数值则用它（`0pt` = 一字一格紧排）。
    let spaced = if entry-spacing == auto {
      { set block(below: 0pt); entry }
    } else {
      { set block(above: entry-spacing, below: 0pt); entry }
    }
    spaced
  }
  // 登记栏间距（绝对值）：前景画分隔线时要减半个栏间距。

  // 标题（`目　錄`）不加行首间隙：它是 heading，正文按纯文本重排，实测 `h()` / `box()`
  // 都无效；标题是独立一列，与两带的条目无关。
  // 登记栏间距（绝对值）：前景画分隔线时要减半个栏间距。
  context [#metadata((gutter: gutter.abs + gutter.em * text.size)) <tategaki-toc-info>]
  outline(
    title: title,
    depth: calc.max(..levels),
    columns: count,
    indent: ind,
  )
}
