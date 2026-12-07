//! tategaki marks —— 竖排标记件：宫格定位（九宫）、专名号 / 书名号 / 圈号、
//! 引文缩进、缺字矢量回退。
//!
//! 全是**与语言无关**的规则；四个预设只传参数（颜色 / 侧别 / 字号 / 宫格 / 缩进格数），
//! 实例不再各写一份。

#import "core.typ": plain-str, em-abs, regex-quote, book-mark, upright, note-tag, as-note, title-text, split-heading, in-heading, title-inline

// ─────────────────────────────────────────────────────────────────────────────
// 宫格定位
// ─────────────────────────────────────────────────────────────────────────────

/// 宫格定位底座：固定 1em 厚、`baseline: 50%` 的行内盒，内容用 `place` 摆。
///
/// 盒子与正文字面框完全重合（不撑厚行、不改变列位），内容可以摆到盒子外面（行间 / 天头）。
/// 坐标系是**转置空间**：`place(top + left, dx, dy, …)` 的原点 = 盒子的沿行起点（页面上方）
/// 与页面右缘的交点；`dx > 0` 向页面**下**（行尾），`dy > 0` 向页面**左**。
///
/// - `width`：盒子沿行方向占的长度（标记类传 `0pt`）。
/// - `dx` / `dy`：内容的偏移。
#let cell-mark(width: 0pt, dx: 0pt, dy: 0pt, body) = box(
  width: width,
  height: 1em,
  baseline: 50%,
  place(top + left, dx: dx, dy: dy, body),
)

/// 九宫定位：把标记放到字的九宫格之一。
///
/// - `box`：`"inner"`（内宫 = 字面框 1em × 1em）或 `"outer"`（外宫 = 含行高 / 列宽的整格）。
/// - `cell`：1–9，按**页面上**的左→右、上→下编号（1 左上、2 上中、3 右上、4 左中、5 中、
///   6 右中、7 左下、8 下中、9 右下）。
/// - `size`：标记外径（用来把标记中心对到宫格中心）。
/// - `pitch`：行送（外宫用）。
/// - `shift`：沿行方向偏移几格（负数 = 往上一个字；句读落在**上一字**的右下就传 `-1`）。
#let gong(mark, cell: 5, box: "inner", size: 0.32em, pitch: 1.7em, shift: 0, dx: auto, dy: auto) = context {
  let em = text.size
  let sz = em-abs(size)
  let p = em-abs(pitch)
  let half = if box == "outer" { (p - em) / 2 } else { 0pt }
  let row = calc.ceil(cell / 3)
  let col = calc.rem(cell - 1, 3) + 1
  // 三等分：行 / 列的中心在 1/6、1/2、5/6 处（`row` / `col` 取 1–3）。
  // （旧实现写成 `(row - 1) * 0.5 + 0.1667`：第 2、3 行的「中心」落到 2/3、7/6，
  //   句读号用的第 9 宫（右下）因此跑进**下一个字**的格子里、盖住后字。）
  let fx = (row - 1) / 3 + 1 / 6
  let fy = (3 - col) / 3 + 1 / 6
  cell-mark(
    width: 0pt,
    // `dx` / `dy` 给了就按它们摆：`dx` 是沿行方向（负数 = 往上一格），
    // `dy` 是跨行方向从字面框右缘往左的偏移（负数 = 摆进右侧的行间空白）。
    dx: if dx == auto { fx * em - sz / 2 + shift * em } else { em-abs(dx) },
    dy: if dy == auto { -half + fy * (em + 2 * half) - sz / 2 } else { em-abs(dy) },
    mark,
  )
}

/// 圈 / 点：句读号、圈点、着重点的通用形状。
///
/// - `kind`：`"circle"`（空心圈）或 `"dot"`（实心点）。
/// - `size`：外径；点的半径是它的 0.34 倍。
/// - `stroke`：圈的线粗。
/// - `color`：颜色，`auto` = 继承。
#let quan-mark(kind: "circle", size: 0.32em, stroke: 0.045em, color: auto) = context {
  let ink = if color == auto { text.fill } else { color }
  if kind == "dot" {
    circle(radius: size * 0.34, fill: ink)
  } else {
    circle(radius: size / 2, stroke: stroke + ink)
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 行间线：专名号 / 书名号
// ─────────────────────────────────────────────────────────────────────────────

/// 专名号 / 私名号 / 傍线：逐字簇画一条**直线**，可跨列断开。
///
/// - `side`：`"left"`（中文的专名号在左）或 `"right"`（日文的傍线在右）。
/// - `stroke` / `gap` / `color`：线型、与字面框的间距、颜色（`auto` = 继承）。
/// - `inset`：整条线两端各缩进多少 —— **相邻两次调用之间因此会断开**，
///   两个相邻的专名（`#u[新安]#u[朱熹]`）各是一条线，不会连成一条。
#let xian-mark(body, side: "left", stroke: 0.5pt, gap: 0.12em, color: auto, inset: 0.08em) = context {
  let cs = plain-str(body).clusters()
  let n = cs.len()
  if n == 0 {
    body
  } else {
    let g = em-abs(gap)
    let i = em-abs(inset)
    let ink = if color == auto { text.fill } else { color }
    let parts = ()
    for (j, c) in cs.enumerate() {
      let m = measure(c)
      let x0 = if j == 0 { i } else { 0pt }
      let x1 = if j == n - 1 { m.width - i } else { m.width }
      let d = if side == "left" { m.height + g } else { -g }
      parts.push(box({
        box(
          width: 0pt,
          height: m.height,
          baseline: 50%,
          place(top + left, dy: d, line(start: (x0, 0pt), end: (x1, 0pt), stroke: stroke + ink)),
        )
        c
      }))
    }
    parts.join()
  }
}

/// 书名号规则：把源文里的《…》换成甲式波浪线（`enable: false` 时原样保留）。
///
/// 竖排里是否替换书名号**可选**，默认不替换；guji / zh 预设打开。
#let shuming-rule(
  enable: false,
  stroke: 0.5pt,
  gap: 0.12em,
  amp: 0.04em,
  period: 0.5em,
  color: auto,
  inset: 0.08em,
  body,
) = {
  // 规则必须装在函数体顶层：装在 `if` 块里不会外泄到 `body`。
  show regex("《[^《》]*》"): it => {
    if enable {
      let cs = it.text.clusters()
      book-mark(
        cs.slice(1, cs.len() - 1).join(),
        stroke: stroke,
        gap: gap,
        amp: amp,
        period: period,
        color: color,
        inset: inset,
      )
    } else {
      it
    }
  }
  body
}

/// 圈号「○」着色规则（集注里分隔音注 / 正文 / 后儒引语的圈号）。
#let circle-rule(color: auto, body) = {
  show "○": it => context {
    let ink = if color == auto { text.fill } else { color }
    text(fill: ink)[○]
  }
  body
}

// ─────────────────────────────────────────────────────────────────────────────
// 引文
// ─────────────────────────────────────────────────────────────────────────────

/// 引文单元：整段缩进 `cells` 格（**每一行 / 每一列**都缩进），并另起一段。
///
/// 竖排里是「每一列都低 N 格」，横排里是「整段右缩进 N 格」—— 同一套 `par` 参数。
#let quote-block(body, cells: 3) = {
  // `all: true`：紧跟标题的那一段也要缩进（默认 `all: false` 会跳过它）。
  set par(first-line-indent: (amount: cells * 1em, all: true), hanging-indent: cells * 1em)
  body
}

// ─────────────────────────────────────────────────────────────────────────────
// 标题规则（通用）
// ─────────────────────────────────────────────────────────────────────────────

/// 标题规则：卷题 / 序题（`= `）与篇题（`== `）各一套字号；标题后留 `after` 的间距；
/// 标题体里的注（`#zhu`）原样接排、按正文字号排，不跟着标题放大。
///
/// - `base`：正文字号（heading 元素自带 ×1.4 的默认样式，必须钉回正文）。
/// - `font`：标题字体（`none` = 继承）。
/// - `indent`：标题前空几格。
#let heading-rule(
  it,
  base: 11pt,
  size: 1.7em,
  sub-size: 1.2em,
  weight: "bold",
  font: none,
  after: 1em,
  indent: 0,
  stroke: none,
) = {
  let (t, rest) = split-heading(it.body)
  let d = it.at("depth", default: 1)
  let sz = if d <= 1 { size } else { sub-size }
  text(size: base, {
    if indent > 0 { box(width: indent * 1em, height: 0pt) }
    let head = title-inline(t, size: sz, weight: weight)
    if font != none { head = text(font: font, head) }
    // 字体没有粗体字重时（`weight: "bold"` 落空）用描边加粗；`none` = 不描。
    if stroke != none { head = text(stroke: stroke, head) }
    head
    box(width: after, height: 0pt)
    in-heading.update(true)
    rest
    in-heading.update(false)
  })
}


