//! tategaki core — 与语言无关的竖排原语。
//!
//! 本模块不依赖任何预设，`lib.typ` 与 `presets/*.typ` 都从这里取基础能力：
//!
//! - 基础：`papers` / `presets` / `tate` / `book` / `tcy` / `ruby`
//! - 自动縦中横：`tcy-rule`
//! - 旁注引擎（ルビ / 注音 / 傍注）：`side-note`
//! - 行内双行小注（割注 / 夹注）：`inline-note`
//! - 着重号 / 圏点：`emphasis-mark`
//! - 柱 / 页码等页边内容：`marginal`
//!
//! 需要带竖排内核的 typst（`text(writing-mode: "vertical-rl")`，见
//! https://github.com/kingfree/typst 的 `feat/vertical-min` 分支）。

// ─────────────────────────────────────────────────────────────────────────────
// 基础
// ─────────────────────────────────────────────────────────────────────────────

/// 纸张尺寸（毫米）。
#let papers = (
  a4: (210, 297),
  a5: (148, 210),
  a6: (105, 148),
  b5: (176, 250),
  b6: (125, 176),
  bunko: (105, 148),
  d32: (140, 203),
)

/// 区域预设：语言/地区决定标点风格（内核按 `lang`/`region` 选 JIS / CNS / GB），
/// 字体只是候选链，缺哪个用哪个。
#let presets = (
  ja: (
    lang: "ja",
    region: none,
    fonts: ("Harano Aji Mincho", "Noto Serif CJK JP", "Noto Serif JP", "Yu Mincho", "Hiragino Mincho ProN"),
  ),
  tw: (
    lang: "zh",
    region: "TW",
    fonts: ("Noto Serif CJK TC", "Noto Serif TC", "PMingLiU"),
  ),
  cn: (
    lang: "zh",
    region: "CN",
    fonts: ("Noto Serif CJK SC", "Noto Serif SC", "SimSun"),
  ),
)

/// `numbering` 的别名。预设的 `*-book` 有一个叫 `numbering` 的参数（页码格式字符串），
/// 会把内建的 `numbering` 函数遮住；需要调用内建函数时用这个别名。
/// 统一定义在这里，预设不要再各自写一份。
#let number-fmt = numbering

/// 版心几何：页面尺寸、页边距、行长、版心幅、行间。
///
/// **唯一的几何来源**——`book` 与四个预设的 `*-book` / `*-geometry` 都从这里取，
/// 不要再各自复制页边距公式（原先 `core.book` / `zh-geometry` / `zh-book` / `tw-book` /
/// `ja-book` 各写了一份）。
///
/// - `paper`：`papers` 的键。
/// - `font-size`：字号（1zw）。
/// - `chars-per-line` / `lines`：字詰め / 行数（`margin: auto` 时用来反推版心）。
/// - `line-pitch`：行送，单位 zw（1.7 即 1.7 倍字号）。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`；`inside` 是ノド（订口）。
///
/// 返回 `(pw, ph, m, size, lead, pitch, line-length, block-extent, chars-per-line, lines)`。
/// 余幅被夹到 0 以上：字格大于纸张时页边距不会变成负数（负页边距会让版心溢出页面）。
#let layout-geom(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 44,
  lines: 18,
  line-pitch: 1.7,
  margin: auto,
) = {
  let (pw, ph) = papers.at(paper)
  let size = font-size
  let lead = line-pitch * size - size
  let line-length = chars-per-line * size
  let block-extent = lines * line-pitch * size - (line-pitch - 1) * size
  let m = if margin == auto {
    let rest-v = calc.max(0pt, ph * 1mm - line-length)
    let rest-h = calc.max(0pt, pw * 1mm - block-extent)
    (
      top: rest-v * 0.48,
      bottom: rest-v * 0.52,
      inside: rest-h * 0.53,
      outside: rest-h * 0.47,
    )
  } else {
    margin
  }
  (
    pw: pw * 1mm,
    ph: ph * 1mm,
    m: m,
    size: size,
    lead: lead,
    pitch: line-pitch * size,
    line-length: line-length,
    block-extent: block-extent,
    chars-per-line: chars-per-line,
    lines: lines,
  )
}

/// 把作用域切成竖排（行自上而下、列自右向左）。
#let tate(body) = {
  set text(writing-mode: "vertical-rl")
  body
}

/// 把内容「在页面上正立」：抵消页面层的顺时针 90° 旋转。
///
/// 只用于**行内**的图片 / 形状（`width` 沿行，不走流式布局，内核不会转置），以及在转置
/// 空间里排版的容器（如 `ja-figure`）的内容。块级元素（表格 / 网格 / 列表 / 代码块 / 块级
/// 公式）由内核按书写模式自动转置：把块内 `text(writing-mode:)` 切回横排即可，不要再包
/// `upright`（会双重补偿）。`reflow: true` 让旋转后的外框参与布局。
#let upright(body) = rotate(-90deg, reflow: true, body)

/// 正立图片：`width` / `height` 按**页面上的**横 / 纵解释。
///
/// 注意：`image()` 的相对路径按**调用处所在文件**解析（typst 的行为），所以预设里
/// 需要按自己的目录取相对路径时，应该在预设文件里写 `upright(image(path, …))`，
/// 而不是转调这个函数。
#let upright-image(
  path,
  width: auto,
  height: auto,
  fit: "contain",
  alt: none,
) = upright(image(path, width: width, height: height, fit: fit, alt: alt))

/// 行间线（专名号 / 私名号 / 甲式书名号 / 傍线 / 着重线）。
///
/// 内核在竖排下把 `underline` 画在列的**右**侧、`overline` 画在列的**左**侧
/// （JIS X 4051、CLReq），线可以跨列断开，也不撑厚行。`side: "left"` 用 `overline`
/// （中文的专名号 / 书名号、傍线在左），`side: "right"` 用 `underline`（日文的傍线、
/// 着重线在右）。
///
/// `evade` 在竖排下不生效（线是连续的），这里不暴露这个参数；`extent` 用内核默认值。
#let side-line(body, side: "left", stroke: auto, offset: auto) = {
  if side == "left" {
    overline(stroke: stroke, offset: offset, body)
  } else {
    underline(stroke: stroke, offset: offset, body)
  }
}

/// 内部：把 `str` 或**纯文字**内容块换成 `str`（逐字簇处理前用）。
#let plain-str(body) = if type(body) == str { body } else { body.text }

/// 内部：把单个字符转成安全的正则（转义元字符）。
#let regex-quote(c) = {
  let special = "\\.+*?()[]{}^$|"
  if special.contains(c) { "\\" + c } else { c }
}

/// 缺字矢量回退：把**登记了映射**的字符换成矢量字形（SVG），不再显示字体的 `.notdef`（☒）。
///
/// 宏包只提供机制，**不携带任何字形数据**：字符 → SVG 源码的映射由使用方（实例）自己给。
///
/// - `registry`：字典，键是**字符**，值是 SVG 源码字符串。默认空字典 = 什么都不做，
///   缺字照旧由内核渲染成字体的 `.notdef`（☒ 框）并给出 warning。
///
/// 方向：SVG 本身是正立标准方向。**竖排**（`vertical-rl` / `vertical-lr`）里行内
/// `image` 会被内核顺时针转 90°，用 `upright()` 抵消，净旋转 0°；**横排**
/// （`horizontal-tb`，含竖排里嵌的横排段）内核不转，再包 `upright()` 反而会逆时针转
/// 90°，所以按当前书写模式分支。
#let glyph-fallback(registry: (:), body) = {
  let keys = registry.keys()
  if keys.len() == 0 {
    return body
  }
  show regex(keys.map(regex-quote).join("|")): it => {
    let svg = registry.at(it.text, default: none)
    if svg == none {
      it
    } else {
      // `rotate` 是**块级**元素，直接放在行内会强制换列；包进 `box` 才是行内。
      // `text.writing-mode` 是样式相关值，只能在 `context` 里读。
      context {
        let img = image(bytes(svg), format: "svg", width: 1em, height: 1em)
        if text.writing-mode == "horizontal-tb" {
          box(img)
        } else {
          // 竖排：`upright()`（逆时针 90°）净旋转 0°；`rotate(90deg, …)` 会转成 180° 倒置。
          box(upright(img))
        }
      }
    }
  }
  body
}

/// 内部：把相对长度（`em`）换成绝对长度——量一个全角字的宽度。
/// （typst 不允许「相对长度 ÷ 绝对长度」，所以要先这样换算。）
#let em-abs(len) = measure(text(size: len, [口])).width

/// 沿行方向的正弦波浪线（长度 `length`）。坐标是**转置空间**：x 沿行、y 向页面左。
/// `amp` / `period` 必须是绝对长度（用 `em-abs` 换算过）。
#let wave-line(length, amp: 0.4pt, period: 5pt, stroke: 0.5pt) = {
  let n-period = calc.max(1, int(calc.round(length / period)))
  let n = n-period * 12
  let comps = (curve.move((0pt, amp)),)
  for i in range(1, n + 1) {
    let x = length * i / n
    let y = amp + amp * calc.sin(2 * calc.pi * n-period * i / n)
    comps.push(curve.line((x, y)))
  }
  curve(fill: none, stroke: stroke, ..comps)
}

/// 书名号甲式（波浪线 `﹏`，CLReq A.5 / 教育部《重訂標點符號手冊》h12）。
///
/// 直排时画在文字**左侧**（CLReq 5.6.1：行间线在左）。波浪线用 `curve` 逐段画正弦，
/// **每个字簇一个盒子**，所以可以跨列断开；同列内相邻字簇的相位一致、连成一条。
///
/// - `body`：要标线的文字（`str`；`content` 时整块不断）。
/// - `stroke`：线型。
/// - `gap`：线与字面框的间距。
/// - `amp`：波浪的振幅（峰到谷 2 × `amp`）。
/// - `period`：波浪的周期；每个字簇取整数个周期以保持相位连续。
///
/// 局限：只吃纯文字（`plain-str`）；振幅 / 周期要用 `em-abs` 换算成绝对长度。
#let book-mark(
  body,
  stroke: 0.5pt,
  gap: 0.12em,
  amp: 0.04em,
  period: 0.5em,
  color: auto,
  inset: 0.08em,
) = context {
  let cs = plain-str(body).clusters()
  let n = cs.len()
  let a = em-abs(amp)
  let p = em-abs(period)
  let i = em-abs(inset)
  let ink = if color == auto { text.fill } else { color }
  if n == 0 {
    body
  } else {
    cs
      .enumerate()
      .map(((j, c)) => {
        let m = measure(c)
        // 整条线两端各缩进 `inset`：相邻两次调用（两个相邻的书名）因此断开。
        let x0 = if j == 0 { i } else { 0pt }
        let x1 = if j == n - 1 { m.width - i } else { m.width }
        // 波浪线放在一个**零宽**的行内盒里（与 `cell-mark` 同一套底座），再接字簇。
        //
        // 不能写成 `box({ place(…); c })`：实测竖排下 `place` 在 `box` 里**仍占行内空间**，
        // 盒子会变成 2em 宽、波浪线整体错位一格（相邻字簇的波浪线接不上）。
        // 零宽盒显式 `width: 0pt`，`place` 再怎么占位也撑不开它。
        box({
          box(
            width: 0pt,
            height: m.height,
            baseline: 50%,
            place(
              top + left,
              dx: x0,
              dy: m.height + gap,
              wave-line(x1 - x0, amp: a, period: p, stroke: stroke + ink),
            ),
          )
          c
        })
      })
      .join()
  }
}

/// 竖排书籍模板。
///
/// - `preset`：`"ja"` / `"tw"` / `"cn"`，决定语言、地区与字体候选。
/// - `paper`：`"a5"` 等，见 `papers`。
/// - `font-size`：字号（1zw）。
/// - `chars-per-line` / `lines`：字詰め与行数，用来在 `margin: auto` 时反推版心。
/// - `line-pitch`：行送，单位 zw（1.7 即 1.7 倍字号）。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`；`inside` 是ノド（订口）。
/// - `header` / `footer`：横排内容；`footer: auto` 输出页码。

/// - `punct-adjust`：全角标点的宽度策略，直接透传给内核的 `text(punct-adjust:)`：
///   `"auto"`（默认，标点参与两端对齐与连续约物挤压）/ `"grid"`（对齐与断行时标点保持整格，
///   严格字格；连续约物与行首行末规则仍生效）/ `"solid"`（标点一律整格）。
/// - `justify`：是否两端对齐。严格字格版面（中华书局本 / 台大本 / 刻本）传 `false`，
///   列内字距恒为 1em；默认 `true`（日式 / CLReq 的行末调整）。
#let book(
  preset: "ja",
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 44,
  lines: 18,
  line-pitch: 1.7,
  margin: auto,
  header: none,
  footer: auto,
  page-offset: 0,
  foreground: none,
  punct-adjust: "auto",
  justify: true,
  body,
) = {
  let p = presets.at(preset)
  // 几何一律走 `layout-geom`（唯一来源）。
  let g = layout-geom(
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
  )
  let size = g.size

  set page(
    width: g.pw,
    height: g.ph,
    margin: g.m,
    binding: right,
    foreground: foreground,
    header: if header == none {
      none
    } else {
      context {
        set text(writing-mode: "horizontal-tb", size: 0.8 * size)
        header
      }
    },
    footer: if footer == auto {
      context {
        set text(writing-mode: "horizontal-tb", size: 0.8 * size)
        // 前置页（封面 / 目录）不计入正文页码：只改**显示**的数，不动计数器
        // （计数器一动，奇偶页的订口 / 小口就翻，页边内容和版框会错位）。
        // 编号 ≤ 0（前置页）时不排，避免印出「0」。
        let p = counter(page).get().first()
        let n = if page-offset == 0 { p } else { p - page-offset }
        if n > 0 { numbering("1", n) }
      }
    } else {
      footer
    },
  )
  set text(
    font: p.fonts,
    lang: p.lang,
    region: p.region,
    size: size,
    writing-mode: "vertical-rl",
    punct-adjust: punct-adjust,
  )
  // typst 的 par(spacing) 是段间「总」间距（会顶掉 leading），设成与 leading
  // 相等即得到「段间也是同样的行送」；LaTeX 的 \parskip 是额外叠加，语义不同。
  set par(
    leading: g.lead,
    // 严格字格版面（中华书局本 / 台大本 / 刻本）传 `justify: false`：列内每字正好 1em，
    // 不做两端对齐的拉伸（实测 justify: true 会把字距拉到 1.12em，破坏字格）。
    justify: justify,
    first-line-indent: (amount: 1em, all: true),
    spacing: g.lead,
  )
  body
}

// ─────────────────────────────────────────────────────────────────────────────
// 縦中横
// ─────────────────────────────────────────────────────────────────────────────

/// 自动縦中横的守卫状态。`tcy` 在自己的盒子里把它置为 `true`，`tcy-rule`
/// 读到 `true` 就原样返回，因此显式 `#tcy[38]` 与自动规则同时存在时不会转两次。
/// 状态更新写在**盒子内部**，不会泄漏到盒子外面。
#let tcy-off = state("tategaki-tcy-off", false)

/// 竖排页边内容（柱 / ノンブル / 书眉 / 页码）：画在**页面前景**里，字竖排。
///
/// **为什么不用 `page(header:)` / `page(footer:)`**：竖排内核只转置**正文流**，页眉 / 页脚
/// 区域仍按页面坐标横排——横排的页眉在页面上就是横着的（实测 tw 的书眉被摊开在整页宽上、
/// ja 的两位数ノンブル也是横的）。前景里用 `text(writing-mode: "vertical-rl", …)` 切到竖排，
/// 内核会在页面前景里自动转置并转正（`zh-book` 一直这么做）。
///
/// - `geom`：版面几何 `(pw:, ph:, m:, size:)`，用 `book` 的 auto 页边距公式算
///   （`m` 是 `(top:, bottom:, inside:, outside:)`）。
/// - `content` / `odd` / `even`：页边内容；`odd` / `even` 为 `auto` 时用 `content`；
///   `none` 不排。
/// - `side`：`"outer"`（小口）/ `"inner"`（ノド）/ `"left"` / `"right"`。
/// - `edge`：`"top"`（天头：柱 / 书眉）/ `"bottom"`（地脚：ノンブル / 页码）。
/// - `binding`：`right`（右綴じ）/ `left`。
/// - `size`：字号；`none` = 用 `geom.size`。
/// - `indent`：从页边中线向版心方向再缩进的量。
/// - `only`：`none` / `"odd"` / `"even"`。
///
/// 注意：内容要能放进对应的页边（天头 / 地脚），超长会压到正文或出页。
///
/// 同一页可以调用多次（书眉 + 页码），也可以只用 `only` 挑奇偶页。实现上**只用 `place`**
/// （out-of-flow），不包 100% 高的 `block`：页面前景里两个 100% 高的块会让整个前景溢出，
/// 实测两个块都不渲染。
#let marginal-v(
  geom,
  content: none,
  odd: auto,
  even: auto,
  side: "outer",
  edge: "top",
  binding: right,
  size: none,
  indent: 0pt,
  dy: auto,
  only: none,
  horizontal: false,
) = context {
  let p = counter(page).get().first()
  let is-odd = calc.odd(p)
  let skip = (only == "odd" and not is-odd) or (only == "even" and is-odd)
  let c = if is-odd {
    if odd == auto { content } else { odd }
  } else {
    if even == auto { content } else { even }
  }
  if skip or c == none {
    []
  } else {
    // 右綴じ：奇数页在左（小口 = 左）；左綴じ：奇数页在右（小口 = 右）
    let outer-is-left = (is-odd and binding == right) or (not is-odd and binding != right)
    let left-side = if side == "left" {
      true
    } else if side == "right" {
      false
    } else if side == "outer" {
      outer-is-left
    } else {
      not outer-is-left
    }
    let fs = if size == none { geom.size } else { size }
    let m = geom.m
    let ml = if outer-is-left { m.outside } else { m.inside }
    let mr = if outer-is-left { m.inside } else { m.outside }
    let x = if left-side {
      ml / 2 - 0.4 * fs + indent
    } else {
      geom.pw - mr / 2 - 0.4 * fs - indent
    }
    // `dy` 覆盖：默认按页边距比例（天头 0.2×top、地脚 ph−0.8×bottom）；
    // 需要绝对位置（中华书局本的书眉 7mm / 页码 ph−16mm）时传长度。
    let y = if dy != auto {
      dy
    } else if edge == "top" {
      0.2 * m.top
    } else {
      geom.ph - 0.8 * m.bottom
    }
    // **不能**包 `block(width: 100%, height: 100%)`：页面前景里放两个 100% 高的块会让
    // 整个前景溢出页面，实测两个块**都**不渲染（tw 的书眉 + 页码同时消失就是这个原因；
    // ja 的奇数页「柱 + ノンブル」同理）。`place` 是 out-of-flow，直接放在前景里即可。
    if horizontal {
      // 横排（阿拉伯数字页码）：页边里水平居中——整条页边作宽度，`align(center)` 居中。
      let mw = if left-side { ml } else { mr }
      let x0 = if left-side { indent } else { geom.pw - mr - indent }
      place(top + left, dx: x0, dy: y, box(width: mw, align(center, {
        // 页边内容里的数字（页码）不要被自动縦中横规则改写。
        tcy-off.update(true)
        text(writing-mode: "horizontal-tb", size: fs, c)
      })))
    } else {
      place(top + left, dx: x, dy: y, {
        // 页边内容里的数字（页码）不要被自动縦中横规则改写。
        tcy-off.update(true)
        text(writing-mode: "vertical-rl", size: fs, c)
      })
    }
  }
}

/// 页边内容的遮断状态。`marginal` 在自己的内容里把它置为 `true`，本层的 show rule
/// （`tcy-rule` 等）读到 `true` 就原样返回，这样柱 / ノンブル不会被正文的自动规则改写。
///
/// 局限：只能挡住**读这个 state 的**规则。用户自己写的 `#show "…": …` 之类任意规则
/// 挡不住（typst 没有「遮断 show rule」的机制），需要用户自己把规则收进作用域块。
#let marginal-off = state("tategaki-marginal-off", false)

/// 行长（沿行方向）的上下边界（页面坐标），由 `book` / 各预设写入。
///
/// `inline-note` 的可断切段用它算「本列还剩多少」；没写时退回页面几何（页高减页边距）——
/// 那在版心不等于「页面减页边距」的版式（如古籍的版框）里会偏长，注就提前换列了。
#let line-box = state("tategaki-line-box", none)

/// 正文页码：前置页（封面 / 目录）不计入正文编号。
///
/// - `p`：当前物理页号（`counter(page).get().first()`）。
/// - `page-offset`：前置页数。
///
/// 只改**显示**的数，不动计数器（计数器一动，奇偶页的订口 / 小口就翻，
/// 页边内容和版框会错位）。`n <= 0`（前置页）返回 `none`，调用方据此不排。
#let page-num(p, page-offset: 0) = {
  // `auto`：前置页（封面 / 目录）结束处有 `front-end` 标记，正文页码从 1 起。
  let off = if page-offset == auto {
    let hits = query(<tategaki-front-end>)
    if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
  } else {
    page-offset
  }
  let n = if off == 0 { p } else { p - off }
  if n > 0 { n } else { none }
}

/// 前置页（封面 / 目录）结束的标记：正文开头放一个，页码与目录据此自动偏移。
#let front-end = <tategaki-front-end>

/// 竖排书眉 / 页码的**页面前景**（`book(foreground:)` 用）。
///
/// 四个预设的 `*-book` 都要在页面上画竖排的柱 / ノンブル，统一从这里取：
/// 奇偶页书眉回退到 `title`、前置页不编号、奇偶页的小口 / ノド 判定都在这里，
/// 预设只传自己的默认值。
///
/// - `geom`：`layout-geom` 的返回值。
/// - `title`：书眉的默认内容。
/// - `header` / `header-odd` / `header-even`：两页共用 / 奇数页 / 偶数页的柱；
///   `auto` = 依次回退到 `header-odd`/`header-even` → `title`；`none` = 不排柱。
/// - `header-mode`：`"both"`（両柱）/ `"odd"`（片柱）。
/// - `number` / `numbering` / `page-offset`：ノンブル。
/// - `header-dy` / `number-dy`：`auto` = 按页边距比例；给了长度就用绝对位置。
/// - `extra`：追加到前景里的内容（页面坐标），目录两栏等用。
#let page-fore(
  geom,
  title: none,
  header: auto,
  header-odd: auto,
  header-even: auto,
  header-mode: "both",
  header-side: "outer",
  header-indent: 0pt,
  header-size: none,
  header-dy: auto,
  number: true,
  numbering: "1",
  footer: auto,
  number-side: "outer",
  number-indent: 0pt,
  number-size: none,
  number-dy: auto,
  number-horizontal: auto,
  page-offset: 0,
  extra: none,
) = context {
  let n = page-num(counter(page).get().first(), page-offset: page-offset)
  let odd-head = if header != auto { header } else if header-odd == auto { title } else { header-odd }
  let even-head = if header != auto { header } else if header-even == auto { title } else { header-even }
  if header != none {
    marginal-v(
      geom,
      odd: odd-head,
      even: even-head,
      side: header-side,
      edge: "top",
      indent: header-indent,
      size: header-size,
      dy: header-dy,
      only: if header-mode == "odd" { "odd" } else { none },
    )
  }
  // `footer` 给了内容就原样用（tw 的 `footer:` 参数）；`auto` = 排编号。
  let foot = if footer != auto {
    footer
  } else if n != none {
    number-fmt(numbering, n)
  } else {
    none
  }
  if number and foot != none {
    // `auto` = 页码是**阿拉伯数字**时横排（页边空间足够，数字横排更好读）；汉字数字
    // （`numbering("〇", n)` / `cn-pos`）仍竖排。预设可以传 `true` / `false` 强制。
    let foot-str = if type(foot) == str {
      foot
    } else if type(foot) == content and foot.has("text") {
      foot.text
    } else {
      none
    }
    let digits = foot-str != none and foot-str.clusters().all(c => c in "0123456789")
    let horiz = if number-horizontal == auto { digits } else { number-horizontal }
    marginal-v(
      geom,
      content: foot,
      side: number-side,
      edge: "bottom",
      indent: number-indent,
      size: number-size,
      dy: number-dy,
      horizontal: horiz,
    )
  }
  if extra != none { extra }
}

/// 縦中横：把 2–3 位数字横排塞进一格（1zw × 1zw）。
///
/// 做法：在转置坐标系里把内容逆时针转 90°，页面层的顺时针 90° 正好抵消，
/// 于是字形在页面上是正立的、横向排列。`hwid` 让数字用半角字形，两位数正好 1zw；
/// 字体没有 `hwid` 时数字会略窄于 1zw，在格子里居中。
///
/// - `fit: "shrink"`（默认）：内容比 1zw 宽时（例如没有 `hwid` 的三位数）等比缩小到
///   正好 1zw，盒子恒为 1zw × 1zw。
/// - `fit: "extend"`：不缩放，盒子沿行方向仍是 1zw，厚度取内容的自然宽度
///   （会向行间突出，行送不够时会压到邻列）。
#let tcy(body, fit: "shrink") = context {
  // `1em` 在程式碼裡仍是相對長度，量不到當前字號時就取 `text.size`。
  let em = text.size
  let inner = text(features: ("hwid",), top-edge: 0.88em, bottom-edge: -0.12em, body)
  // 竖排下 `measure` 的 width 是沿行长度（数字的自然宽度），旋转 90° 后变成厚度。
  let natural = measure(inner).width
  let k = if fit == "shrink" and natural > em { em / natural } else { 1 }
  // `em / natural` 是 float（长度相除），`scale` 的第一个参数要 ratio，所以乘上 100%。
  let content = if k == 1 { inner } else { scale(100% * k, reflow: true, inner) }
  box(
    width: em,
    height: if fit == "shrink" { em } else { auto },
    {
      tcy-off.update(true)
      align(center + horizon, rotate(-90deg, reflow: true, content))
    },
  )
}

/// 自动縦中横的 show rule（用 `#show: tcy-rule.with(...)` 装到作用域里）。
///
/// - `enable`：是否启用。
/// - `digits`：只对长度**恰好**为 `digits` 的数字串做縦中横；更长的保持侧排。
/// - `min-digits`：长度下限（默认 1）。港台预设用 `digits: 3, min-digits: 2`
///   覆盖 2–3 位数字。
/// - `pattern`：匹配用的正则。默认把小数点与千分位一起吃进同一个匹配，
///   这样 `3.14`、`1,234` 不会被拆成「3」+「14」而误把 14 做成縦中横。
/// - `gap`：在縦中横盒子前后各加的间距（CLReq 2.1.3：汉字与西文 / 数字之间不多于 1/4 字宽）。
///   用的是 `h(gap, weak: true)`，所以行首行末会自动消失。默认 `0pt`（不加）。
/// - `body`：作用域内剩余内容。
#let tcy-rule(
  enable: true,
  digits: 2,
  min-digits: 1,
  pattern: "[\d.,]+",
  gap: 0pt,
  body,
) = {
  // 正则只建一次。
  let num-re = regex("^\d{" + str(min-digits) + "," + str(digits) + "}$")
  show regex(pattern): it => context {
    let t = it.text
    let ok = enable and not tcy-off.get() and not marginal-off.get()
    if ok and t.len() <= digits and t.len() >= min-digits and t.match(num-re) != none {
      if gap == 0pt {
        tcy(t)
      } else {
        h(gap, weak: true) + tcy(t) + h(gap, weak: true)
      }
    } else {
      it
    }
  }
  body
}

// ─────────────────────────────────────────────────────────────────────────────
// 旁注 / 双行小注 / 着重号
// ─────────────────────────────────────────────────────────────────────────────

/// 简单ルビ / 注音。竖排时注音在字的右侧；横排时在上方。
///
/// `size` 是注音字号（默认 0.5em）。注音**占行内位置**（会把行撑厚）；
/// 需要「注音不改变行位置、按 2:1 调整字间」的完整行为请用 `side-note`。
#let ruby(base, reading, size: 0.5em) = box(
  // 让列的中心轴穿过正文的中心（正文在注音下方 / 竖排时在注音左侧）。
  baseline: size + 0.5em,
  stack(dir: ttb, text(size: size, reading), base),
)

/// 内部：把一串字簇按给定起点排成一层（相邻字簇之间用 `h()` 补齐）。
///
/// - `chars`：字簇数组。
/// - `widths`：每个字簇沿行方向的宽度。
/// - `positions`：每个字簇的起点（沿行方向，相对层首）。
/// - `tail`：层尾补白（2:1 规则的尾 1u）。
///
/// 负的 `h()` 是允许的，用来表达「注音压在邻字上」的悬挂。
#let layer(chars, widths, positions, tail: 0pt) = {
  let parts = ()
  let prev = 0pt
  for (i, c) in chars.enumerate() {
    let gap = positions.at(i) - prev
    if gap != 0pt { parts.push(h(gap, weak: false)) }
    parts.push(c)
    prev = positions.at(i) + widths.at(i)
  }
  if tail != 0pt { parts.push(h(tail, weak: false)) }
  parts.join()
}

/// 行头禁则（不得出现在行首）的字符。默认取 JLReq 3.1.7 的文字类简表
/// （終わり括弧類・ハイフン類・区切り約物・中点類・句点類・読点類・
/// 繰返し記号・長音記号・小書きの仮名）。中文可换成自己的集合。
#let kinsoku-no-start = (
  "）", "〕", "］", "｝", "〉", "》", "」", "』", "】", "〙", "〗", "〟", "’", "”", "›", "»", "｠",
  "‐", "〜", "゠", "–",
  "？", "！", "‼", "⁇", "⁈", "⁉",
  "・", "：", "；",
  "。", "．",
  "、", "，",
  "ヽ", "ヾ", "ゝ", "ゞ", "々", "〻",
  "ー",
  "ぁ", "ぃ", "ぅ", "ぇ", "ぉ", "っ", "ゃ", "ゅ", "ょ", "ゎ",
  "ァ", "ィ", "ゥ", "ェ", "ォ", "ッ", "ャ", "ュ", "ョ", "ヮ", "ヵ", "ヶ",
  "ㇰ", "ㇱ", "ㇲ", "ㇳ", "ㇴ", "ㇵ", "ㇶ", "ㇷ", "ㇸ", "ㇹ", "ㇺ", "ㇻ", "ㇼ", "ㇽ", "ㇾ", "ㇿ",
)

/// 行末禁则（不得出现在行末）的字符。默认取 JLReq 3.1.8 的始め括弧類。
#let kinsoku-no-end = (
  "（", "〔", "［", "｛", "〈", "《", "「", "『", "【", "〘", "〖", "〝", "‘", "“", "‹", "«", "｟",
)

/// 内部：把字符数组变成查表用的字典（`split-2` 的禁则判定从 O(表长) 降到 O(1)）。
#let char-set(arr) = {
  let d = (:)
  for c in arr { d.insert(c, true) }
  d
}

/// 默认禁则表的查表字典（`split-2` 用；见 `char-set`）。
#let kinsoku-no-start-set = char-set(kinsoku-no-start)
#let kinsoku-no-end-set = char-set(kinsoku-no-end)

/// 内部：把一段文字拆成两行（双行小注用）。
///
/// 规则（JLReq 3.4.2）：在**可断处**、且最接近全文一半的位置断开；第二行不得长于
/// 第一行。因此从 `ceil(n/2)` 起向后找第一个可断处；找不到再从 `floor(n/2)` 起向前找；
/// 都没有就硬断。
///
/// - `s`：要拆的字符串。
/// - `no-start` / `no-end`：禁则表。
/// - 返回：`(第一行, 第二行)`。
#let split-2(s, no-start: kinsoku-no-start, no-end: kinsoku-no-end) = {
  let cs = s.clusters()
  let n = cs.len()
  if n <= 1 { return (s, "") }
  // 默认表用模块级预算好的字典；自定义表现算一次（O(表长)，不是 O(n×表长)）。
  let ns = if no-start == kinsoku-no-start { kinsoku-no-start-set } else { char-set(no-start) }
  let ne = if no-end == kinsoku-no-end { kinsoku-no-end-set } else { char-set(no-end) }
  let ok = p => p > 0 and p < n and not ns.at(cs.at(p), default: false) and not ne.at(cs.at(p - 1), default: false)
  let mid = calc.ceil(n / 2)
  let pick = none
  for p in range(mid, n) {
    if pick == none and ok(p) { pick = p }
  }
  if pick == none {
    for p in range(mid - 1, 0, step: -1) {
      if pick == none and ok(p) { pick = p }
    }
  }
  if pick == none { pick = mid }
  (cs.slice(0, pick).join(), cs.slice(pick).join())
}

/// 旁注引擎（ルビ / 注音 / 傍注）。
///
/// 做法（全部在一个 `box` 里）：
///
/// - 亲文字层走正常流，注音层用 `place` 定位到盒子**外侧**，
///   所以注音不撑厚行、也不改变后面的行位置（JLReq 2.5.2：行位置以基本版面为准）。
/// - 竖排时注音在亲文字右侧（`side: "right"`，JLReq 3.3.4），横排时在上方（`"above"`）。
/// - 长度不等时按 JIS X 4051 / JLReq 3.3.6 的 **2:1 规则** 调整字间：
///   字间空 2u、首尾各空 1u，`u = 差 / (2 × 字数)`。
///
/// 参数：
///
/// - `base`：亲文字（`str` 才能逐字定位；`content` 时退化为整体居中、不做 2:1）。
/// - `reading`：注音。`kind: "group"` 时是一个 `str`（或 `content`）；
///   `"mono"` / `"jukugo"` 时是与亲文字等长的 `str` 数组（每个亲文字一个注音）。
/// - `kind`：`"group"`（グループルビ）/ `"mono"`（モノルビ）/ `"jukugo"`（熟語ルビ）。
///   熟語ルビ在任一注音 ≥3 字时按 JLReq 3.3.7 退化为グループルビ。
/// - `size`：注音字号。JLReq 3.3.3：亲文字的 1/2。
/// - `side`：`"right"` / `"above"`（默认，注音在右 / 上）或 `"left"` / `"below"`。
/// - `spread`：长度不等时是否按 2:1 调整字间（`false` 时只做居中）。
/// - `align`：`"center"`（中付き，JLReq 3.3.5 默认）或 `"start"`（肩付き）。
/// - `offsets`：可选的数组，与注音项一一对应，每项是 `(dx, dy)`（**em 的数字**），
///   用 `move` 把该注音项再挪一段。坐标系是转置空间：`dx` 沿行向下（负值往行首 / 页面
///   上），`dy` 向页面左（负值往页面右）。注音符号的声调符号要放在「音节最后一个符号的
///   右上角」时就靠它（教育部《國語注音符號手冊》：直式向上回返半个符号空间）。
///
/// 局限：不做 JLReq 3.3.8 的「注音可以压到哪些邻字上」的判断（盒子里看不到邻字），
/// 也不支持熟語ルビ在亲文字之间断行（整块不可断）。
#let side-note(
  base,
  reading,
  kind: "group",
  size: 0.5em,
  side: "right",
  spread: true,
  align: "center",
  offsets: none,
) = context {
  let is-str = type(base) == str
  let bc = if is-str { base.clusters() } else { () }
  let n = bc.len()
  let readings = if type(reading) == array { reading } else { (reading,) }
  let all-str = readings.all(r => type(r) == str)

  // kind 归一：mono/jukugo 需要「每个亲文字一个注音」；否则退化为 group
  let k = kind
  if k == "jukugo" {
    k = if all-str and readings.len() == n and readings.all(r => r.clusters().len() <= 2) {
      "mono"
    } else {
      "group"
    }
  }
  if k == "mono" and (not all-str or readings.len() != n or not is-str) { k = "group" }

  // —— 逐字测宽（沿行方向）——
  let bw = if is-str { bc.map(c => measure(c).width) } else { (measure(base).width,) }
  let wb = bw.fold(0pt, (a, b) => a + b)

  // 注音项：group 时逐字簇；mono 时每个亲文字一个注音串
  let note-chars = if k == "group" and all-str { readings.join().clusters() } else { () }
  let note-items = if k == "group" and note-chars.len() > 0 {
    note-chars.map(c => (c, measure(text(size: size, c)).width))
  } else if k == "group" {
    // 注音是 content：整体一项
    let r = readings.join()
    ((r, measure(text(size: size, r)).width),)
  } else {
    readings.map(r => (r, measure(text(size: size, r)).width))
  }
  let m = note-items.len()
  let nw = note-items.map(it => it.at(1))
  let wn = nw.fold(0pt, (a, b) => a + b)

  // —— 位置 ——
  let cum = ws => {
    let out = ()
    let acc = 0pt
    for w in ws { out.push(acc); acc += w }
    out
  }
  let bpos = cum(bw)
  let npos = ()
  if k == "group" {
    if spread and wn > wb and n > 0 {
      // 注音长：注音ベタ組，亲文字字间 2u、首尾 1u
      let u = (wn - wb) / (2 * n)
      let out = ()
      let acc = u
      for w in bw { out.push(acc); acc += w + 2 * u }
      bpos = out
      npos = cum(nw)
    } else if spread and wn < wb and m > 0 {
      // 注音短：亲文字ベタ組，注音字间 2u、首尾 1u
      let u = (wb - wn) / (2 * m)
      let out = ()
      let acc = u
      for w in nw { out.push(acc); acc += w + 2 * u }
      npos = out
    } else {
      npos = cum(nw)
    }
  } else {
    // mono：注音与对应的亲文字居中（中付き）或齐头（肩付き）
    let out = ()
    for (i, w) in bw.enumerate() {
      let x = bpos.at(i)
      let wi = nw.at(i)
      out.push(if align == "start" { x } else { x + w / 2 - wi / 2 })
    }
    npos = out
  }

  // —— 亲文字层 ——
  let layer-total = calc.max(wb, wn)
  let base-layer = if is-str and bpos != cum(bw) {
    layer(bc, bw, bpos, tail: layer-total - (bpos.last() + bw.last()))
  } else {
    base
  }

  // —— 注音层（place 到盒外）——
  let bt = measure(base).height
  let notes = ()
  for (i, it) in note-items.enumerate() {
    let c = it.at(0)
    let nh = measure(text(size: size, c)).height
    let dy = if side == "left" or side == "below" { bt } else { -nh }
    let item = text(size: size, c)
    let off = if offsets != none and i < offsets.len() { offsets.at(i) } else { none }
    if off != none {
      item = move(dx: off.at(0) * 1em, dy: off.at(1) * 1em, item)
    }
    notes.push(place(top + left, dx: npos.at(i), dy: dy, item))
  }

  box({
    set par(justify: false, first-line-indent: 0em)
    notes.join()
    base-layer
  })
}



/// 内部：把「字组」数组对半拆成两小列（不做禁则；字组本身已是最小不可拆单位）。
#let split-units(arr) = {
  let n = arr.len()
  if n <= 1 {
    (arr.join(), none)
  } else {
    let mid = int(calc.ceil(n / 2))
    (arr.slice(0, mid).join(), arr.slice(mid).join())
  }
}

/// 行内双行小注（割注 / 夹注）。
///
/// 构造（JLReq 3.4.2）：两行小字、行间为 0，整体宽度（行送り方向）= 2 × 注文字号，
/// 与本文行的中心对齐；首尾用 **2 倍注文字号** 的括弧包住，括弧与前后正文ベタ組。
/// 整块是一个不可断的 `box`，所以不会改变行位置（JLReq 2.5.2）。
///
/// 括弧在竖排里落到页面上是顺时针转 90° 的（（ → ︵），所以字体没有 `vert` 时也对。
///
/// 参数：
///
/// - `body`：`str`（按 `split-2` 自动拆成两行）或 `(第一行, 第二行)`（显式两行，
///   元素可以是 `str` 或 `content`）。
/// - `size`：注文字号。JLReq 3.4.2：一般 6pt 程度；默认取正文的 1/2。
/// - `bracket`：首尾括弧 `(開, 閉)`；`none` 表示不带括弧。
/// - `bracket-scale`：括弧字号 = 注文字号 × `bracket-scale`（JLReq 3.4.2：2 倍）。
/// - `gap`：两行之间的行间（JLReq 3.4.2：0）。
/// - `no-start` / `no-end`：自动拆行用的禁则表。
/// - `row-align`：两行小字沿行方向的对齐。`"center"`（默认，JLReq 割注：两行行长尽量等长后
///   居中）或 `"start"`（古籍夹注：两小列齐头）。
/// - `bracket-box`：括弧是否放进固定宽度的盒子。默认 `false`（括弧当普通文本，行首 / 行末会被
///   内核按 JLReq 3.1.5 / JIS 压成半格：天付き / ベタ組）；`true` 时始终占整格（古籍夹注）。
/// - `breakable`：放不下时是否按 JLReq 3.4.3 拆到下一行 / 下一页（见下）。
/// - `units`：带行内标记（专名号 / 句读圈…）的注按**字组**切：每个元素是一个不可拆的
///   字组（`str` 或 `content`），标记跟着它所属的字走。
///
/// **断行算法（`breakable: true`）**——按列切段，每段一个不可断的盒子、段间显式换列：
///
/// 1. 第一段按「到列尾的剩余长度」切：注紧跟前一个字排在本列、把本列排满；放不下就不排这一段，
///    后面的整列段由行分割器推到下一列。
/// 2. 之后的各段按**整列行长**切，一段正好占满一列；跨页由流式布局自然处理。
/// 3. 段与段之间插**显式 `linebreak()`**：每段独占一列。同一列里绝不能叠放两段——
///    否则读者按「右小列整列 → 左小列整列」读会把两段串错。
///
/// **阅读顺序**：每一段（本列放得下的那一段）用 `split-2` / `split-units` **对半拆成两小列**——
/// 前一半进**右**小列、后一半进**左**小列，两小列成对居中于列轴；段与段之间续到下一列，
/// 下一列同样先右后左。所以整条注读起来是「每列先把右小列排满、再排左小列」，
/// 不是右-左-右-左交错。
///
/// **剩余宽度怎么量**：竖排下沿行方向 = 页面纵向，所以「本列剩余 = 版心下缘 − 当前位置」。
/// 不能用 `layout(size => …)` 量：`size.width` 比真实剩余短，而且放不下的段会被排到
/// 后面的正文之后、还会丢字。所以这里用位置推算，段盒子全部留在流里。
///
/// 局限：`breakable` 只对 `str` / `(str, str)` / `units` 生效；段的切点不做禁则调整
/// （只按字数切），段内两小列的切点才走 `split-2` 的禁则。注若被放进比版心窄的容器
/// （`block(width:)` / 分栏）里，量到的是版心长度，段会偏长（行分割器会把放不下的段整体
/// 推到下一列，不会丢字）。
#let inline-note(
  body,
  size: 0.5em,
  bracket: ("（", "）"),
  bracket-scale: 2,
  gap: 0pt,
  no-start: kinsoku-no-start,
  no-end: kinsoku-no-end,
  breakable: false,
  row-align: "center",
  bracket-box: false,
  open: true,
  close: true,
  units: none,
  zero-width: (),
) = {
  // 内部：把两行小字装成一个**不可断**的盒。
  //
  // `row-align` 是两行小字沿行方向的对齐：`"center"`（JLReq 割注：两行行长尽量等长后居中）
  // 或 `"start"`（古籍夹注：两小列齐头）。
  let note-box(l1, l2, o: open, c: close) = {
    let inner = {
      set text(size: size)
      if l2 == none {
        l1
      } else {
        box(stack(
          dir: ttb,
          spacing: gap,
          align((if row-align == "start" { start } else { center }) + top, l1),
          align((if row-align == "start" { start } else { center }) + top, l2),
        ))
      }
    }
    // `set par` must stay at the top level of the box body: a `set par` inside a
    // nested code block turns that block into a paragraph-interrupting element,
    // which would split the note into several paragraphs stacked along the block
    // axis. `baseline: horizon` centers the box on the column axis (a ratio would
    // be interpreted as a baseline shift).
    box(baseline: horizon, {
      set par(justify: false, first-line-indent: 0em, leading: gap)
      // 括弧默认当普通文本排（行首 / 行末会被内核按 JLReq 3.1.5 / JIS 压成半格：天付き / ベタ組）；
      // `bracket-box: true` 时放进固定宽度的盒子，始终占整格（古籍夹注要这样）。
      if bracket != none and o {
        if bracket-box {
          box(width: bracket-scale * size, align(center + horizon, text(
            size: bracket-scale * size,
            bracket.at(0),
          )))
        } else {
          set text(size: bracket-scale * size)
          bracket.at(0)
        }
      }
      inner
      if bracket != none and c {
        if bracket-box {
          box(width: bracket-scale * size, align(center + horizon, text(
            size: bracket-scale * size,
            bracket.at(1),
          )))
        } else {
          set text(size: bracket-scale * size)
          bracket.at(1)
        }
      }
    })
  }

  let rows = if type(body) == array and body.len() == 2 {
    body
  } else if units != none {
    split-units(units)
  } else if type(body) == str {
    split-2(body, no-start: no-start, no-end: no-end)
  } else {
    (body, none)
  }
  // 可断时的切分单位：给了 `units`（带行内标记的字组）就按它切；否则按字簇切（纯文本）。
  let items = if units != none {
    units
  } else if type(body) == str {
    body.clusters()
  } else if type(body) == array and body.len() == 2 and body.all(x => type(x) == str) {
    (body.at(0) + body.at(1)).clusters()
  } else {
    none
  }

  // 情况 0：不可断 / 没有切分单位 → 一个盒子。
  if not breakable or items == none or items.len() == 0 {
    note-box(rows.at(0), rows.at(1))
  } else {
    // 可断：把注按「本列还剩多少」切成若干段，**每段一个不可断的盒子**，段与段之间
    // 插**显式 `linebreak()`**、每段独占一列（跨页由流式布局自然处理）。
    //
    // - 第一段按「到列尾的剩余长度」切：注紧跟前一个字排在本列、把本列排满；
    //   放不下就不排这一段，后面的整列段由行分割器推到下一列。
    // - 之后的各段按**整列行长**切，一段正好占满一列。
    // - 每段内部用 `split-2` / `split-units` **对半拆成两小列**：前一半进**右**小列、
    //   后一半进**左**小列 —— 整条注读起来是「每列先把右小列排满、再排左小列」，
    //   不是右-左-右-左交错。
    //
    // **为什么不用 `layout()` 量剩余宽度**：内核虽然让竖排续接已有段落的 `layout()` 留在行内，
    // 但实测 ① `size.width` 比真实剩余短（真实文档里差 70–100pt，注排不满本列）；
    // ② 把多段放进同一个 `layout()`（或嵌套 `layout()`）时，放不下的那段会被内核排到
    // **后面的正文之后**——注被正文插队，还会丢字。所以这里改用位置推算：
    // 竖排下沿行方向 = 页面纵向，本列剩余 = 版心下缘 − 当前位置。
    // 代价：注若被放进比版心窄的容器（`block(width:)` / 分栏）里，量到的是版心长度，
    // 段会偏长；此时行分割器会把放不下的段整体推到下一列（不会丢字）。
    context {
      let cw = measure(text(size: size)[字]).width // 一个小列的注字宽度
      let ow = if bracket == none or not open {
        0pt
      } else {
        measure(text(size: bracket-scale * size, bracket.at(0))).width
      }
      let cwid = if bracket == none or not close {
        0pt
      } else {
        measure(text(size: bracket-scale * size, bracket.at(1))).width
      }
      let total = items.len()
      // 整列行长 / 本列剩余（留 0.5pt 余量，避免段盒刚好卡在列底被行分割器推走）。
      // `page.margin` 可能是单个长度（`margin: 20pt`），取字段前先判类型。
      let mg = page.margin
      let m-top = if type(mg) == dictionary { mg.top } else { mg }
      let m-bot = if type(mg) == dictionary { mg.bottom } else { mg }
      // 版心不等于「页面减页边距」的版式由 `line-box` 给出真实边界。
      let lb = line-box.get()
      let full = if lb != none {
        lb.bottom - lb.top - 0.5pt
      } else {
        page.height - m-top - m-bot - 0.5pt
      }
      let remaining = if lb != none {
        lb.bottom - here().position().y - 0.5pt
      } else {
        page.height - m-bot - here().position().y - 0.5pt
      }
      // 先算各段取多少个单位。
      let takes = ()
      let i = 0
      let need-open = open // 开括弧还没排
      let fresh = false // 已经让出本列：之后按整列行长切
      let guard = 0
      while i < total and guard < 64 {
        guard += 1
        let avail = if fresh { full } else { remaining }
        let o = if need-open { ow } else { 0pt }
        let cols = int(calc.floor((avail - o - cwid) / cw))
        if cols < 1 {
          if not fresh {
            // 本列放不下：这一段不排，后面的整列段由行分割器推到下一列。
            fresh = true
            continue
          } else {
            // 整列也放不下（列太短）：硬排一小段，避免死循环。
            cols = 1
          }
        }
        let take = int(calc.min(2 * cols, total - i))
        takes.push(take)
        i += take
        fresh = true
      }
      // 末段若整段都是**零宽**单位（标点被句读规则换成零宽标记 / 丢掉），单排出来就是一个悬在空列
      // 里的圈点——并回上一段（零宽，不占地方），标记仍贴着它前面的字。
      // 零宽由调用方给的 `zero-width` 字符集判定（不做 `measure`：整书编译会慢一个量级）。
      if takes.len() >= 2 and zero-width.len() > 0 {
        let last-take = takes.pop()
        let prev-take = takes.pop()
        let tail = items.slice(total - last-take, total)
        let all-zero = tail.all(u => {
          let s = if type(u) == str { u } else if type(u) == content and u.has("text") { u.text } else { none }
          s != none and zero-width.contains(s)
        })
        if all-zero {
          takes.push(prev-take + last-take)
        } else {
          takes.push(prev-take)
          takes.push(last-take)
        }
      }
      // 再逐段排出：段间强制换列（同一列里叠放两段会让「右小列整列 → 左小列整列」的读法串错）。
      let out = ()
      let i = 0
      let need-open = open
      for take in takes {
        let chunk = items.slice(i, i + take)
        let last = i + take >= total
        let pair = if units != none {
          split-units(chunk)
        } else {
          split-2(chunk.join(), no-start: no-start, no-end: no-end)
        }
        out.push(note-box(..pair, o: need-open, c: last and close))
        if not last { out.push(linebreak()) }
        need-open = false
        i += take
      }
      out.join()
    }
  }
}

/// 着重号 / 圏点（JLReq 3.3.9）。
///
/// 每个字配一个符号，符号字号 = 亲文字的 1/2，竖排时默认在字的右侧（接字、中心对齐）。
///
/// `body` 可以是 `str` 或内容块（`#emphasis-mark[重要]`）：内容块会先取出其中的文本再逐字配
/// 符号——否则整段只会有一个符号（`#emphasis-mark[重要]` 只在第一个字旁出现符号）。
/// 取不到文本的复杂内容仍按「整块配一个符号」处理。
///
/// 参数：
///
/// - `body`：要强调的文字（`str` 或内容块）。
/// - `mark`：符号。JLReq 3.3.9：縦組用ゴマ点 `﹅`(U+FE45)，横組用ビュレット `•`(U+2022)。
/// - `size`：符号字号（JLReq 3.3.9：亲文字的 1/2）。
/// - `side`：`"right"` / `"above"`（默认）或 `"left"` / `"below"`。
#let emphasis-mark(body, mark: "﹅", size: 0.5em, side: "right") = {
  let s = if type(body) == str {
    body
  } else if type(body) == content and body.has("text") {
    body.text
  } else {
    none
  }
  let cs = if type(s) == str { s.clusters() } else { () }
  if cs.len() == 0 {
    side-note(body, mark, kind: "group", size: size, side: side, spread: false)
  } else {
    side-note(s, cs.map(_ => mark), kind: "mono", size: size, side: side)
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 单行小注（一行割注 / 点校本夹注）
// ─────────────────────────────────────────────────────────────────────────────

/// 单行小注：小字**沿本列继续排**，不占额外列宽、不另起一列（割注的一行式）。
///
/// 与 `inline-note`（双行割注 / 古籍集注）的区别：注只占一个小字的高（宽），
/// 走的是普通行内流，所以长注会像正文一样自然跨列、跨页，不需要切段。
///
/// **实现**：直接用 `text(size:)` 走文本流。内核把非空行的厚度钉在段落字号上，
/// 所以小字注不撑瘦列、列距不变，注文里的标点照常参与约物挤压与禁则。
///
/// **注意**：注必须是正文段落里的一段；整段只有注时，段落字号就是注字号，列会按注字号变薄。
/// 需要「整段都是注」时，用 `box` 或在段首放一个正文字号的空 `text` 顶住段落字号。
///
/// - `body`：注文，`str`（推荐；标点按字面排）、纯文字 content（取其文字），
///   或**带行内标记的 content**（整块按注字号排，行内标记照常生效）。
/// - `size`：注文字号（相对正文字号），默认 0.75em（中华书局本 / 台大本实测 0.73–0.76em）。
/// - `fill`：颜色，默认继承。
/// - `bracket`：首尾括弧，例如 `("〔", "〕")`；`none` 不加。
/// - `bracket-scale`：括弧字号倍数（相对注文字号），默认 1。
#let inline-note-line(
  body,
  size: 0.75em,
  fill: auto,
  bracket: none,
  bracket-scale: 1,
) = {
  // `body` 可以是 `str`、纯文字 content，或带行内标记的 content（书名号 / 专名号 /
  // 着重号 / ルビ……）。前两种取其文字走文本流；带标记的整块按注字号排，
  // `none` 在这里表示「不是纯文字」。
  let s = if type(body) == str {
    body
  } else if type(body) == content and body.has("text") {
    body.text
  } else {
    none
  }
  let open = if type(bracket) == array { bracket.at(0) } else if bracket == none { none } else { bracket }
  let close = if type(bracket) == array { bracket.at(1) } else if bracket == none { none } else { bracket }
  if s == "" and open == none { [] } else {
    let ink = fill
    let mk(c, fs) = if ink == auto { text(size: fs, c) } else { text(size: fs, fill: ink, c) }
    let out = ()
    if open != none { out.push(mk(open, size * bracket-scale)) }
    if s == none {
      out.push(mk(body, size))
    } else if s != "" {
      out.push(mk(s, size))
    }
    if close != none { out.push(mk(close, size * bracket-scale)) }
    out.join()
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 固定列距的标题
// ─────────────────────────────────────────────────────────────────────────────

/// 标题字：字号大于正文，但**列距不变**（逐字包进 1em 厚的盒子，字形向行间溢出）。
///
/// 为什么需要它：正文里直接放 `text(size: 1.3em, …)` 时，那一列的厚度会被撑到 1.3em，
/// 整页的列位置跟着偏（古籍的「章节标题后文字不居中」就是这么来的）。把每个字装进
/// 「厚 = 正文字号」的盒子里，柱子宽仍是 1em，字形只向两侧行间各溢出 (size − 1em)/2。
/// 行间 = `行送 − 正文字号`，默认 0.5em 以上，1.3em 的字只溢出 0.15em，不会压到邻列。
///
/// - `body`：标题文字（`str` 或 content；content 会取其中的文本）。
/// - `size`：标题字号（相对正文字号），默认 1.3em。
/// - `fill`：颜色，`auto` = 继承。
/// - `weight`：字重，`auto` = 继承；标题要加粗时传 `"bold"`。
#let title-inline(body, size: 1.3em, fill: auto, weight: auto) = context {
  let thick = text.size
  let ink = if fill == auto { text.fill } else { fill }
  let s = if type(body) == str {
    body
  } else if type(body) == content and body.has("text") {
    body.text
  } else {
    ""
  }
  // `text(weight:)` 不接受 `auto` 的透传，所以分两支写。
  let styled(c) = if weight == auto {
    text(size: size, fill: ink, c)
  } else {
    text(size: size, weight: weight, fill: ink, c)
  }
  let one(c) = box(
    width: measure(styled(c)).width,
    height: thick,
    baseline: 50%,
    place(top + left, dx: 0pt, dy: (thick - size) / 2, styled(c)),
  )
  let cells = s.clusters().map(one)
  if cells.len() == 0 { [] } else { cells.join() }
}

// ─────────────────────────────────────────────────────────────────────────────
// 页边内容
// ─────────────────────────────────────────────────────────────────────────────

/// 柱 / ノンブル（页边内容）：横排，按奇偶页对齐到小口（外侧）或ノド（内侧）。
///
/// 右綴じ（`binding: right`）时奇数页是見開き的左ページ，所以小口在左；
/// 偶数页是右ページ，小口在右（JLReq 2.6.2 注）。左綴じ时相反。
///
/// 参数：
///
/// - `content`：两页都用同一个内容；`none` 表示不排。
/// - `odd` / `even`：奇数页 / 偶数页各自的内容（`auto` = 用 `content`）。
/// - `side`：`"outer"`（小口，JLReq 2.6.1 的「天・小口寄り」）/ `"inner"`（ノド）/
///   `"left"` / `"right"`。
/// - `binding`：`right`（右綴じ）或 `left`。
/// - `indent`：从版心边缘**向内**再缩进的量（JLReq 2.6.1 b：0 或 1em）。
/// - `gap`：与版面的间距补偿，调用方按 `header-ascent` / `footer-descent` 算好后传入。
/// - `v`：页边区域内的纵向对齐；页眉用 `bottom`、页脚用 `top`（与内核一致）。
/// - `size`：字号；`none` 表示沿用外层。
/// - `only`：`none`（全部页）/ `"odd"`（片柱方式）/ `"even"`。
#let marginal(
  content: none,
  odd: auto,
  even: auto,
  side: "outer",
  binding: right,
  indent: 0pt,
  gap: 0pt,
  v: bottom,
  size: none,
  only: none,
) = context {
  let p = counter(page).get().first()
  let is-odd = calc.odd(p)
  let skip = (only == "odd" and not is-odd) or (only == "even" and is-odd)
  let c = if is-odd {
    if odd == auto { content } else { odd }
  } else {
    if even == auto { content } else { even }
  }
  if skip or c == none {
    []
  } else {
    // 右綴じ：奇数页在左（小口 = 左）；左綴じ：奇数页在右（小口 = 右）
    let outer-is-left = (is-odd and binding == right) or (not is-odd and binding != right)
    let x = if side == "left" {
      left
    } else if side == "right" {
      right
    } else if side == "outer" {
      if outer-is-left { left } else { right }
    } else {
      if outer-is-left { right } else { left }
    }
    // JLReq 2.6.1 b：左ページは先頭（=左端）から右へ、右ページは末尾（=右端）から左へ
    let pad-dict = if x == left {
      (left: indent + gap, right: 0pt)
    } else {
      (left: 0pt, right: indent + gap)
    }
    // `set` 规则只作用于**同一个块内**后续的内容：装在 `if` 块里（块内没有后续内容）不会外泄，
    // 所以 `size` 要分两支写，`c` 放在各自的块里。
    let inner = if size == none {
      {
        marginal-off.update(true)
        c
      }
    } else {
      {
        set text(size: size)
        marginal-off.update(true)
        c
      }
    }
    align(x + v, pad(inner, left: pad-dict.left, right: pad-dict.right))
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 封面 / 书眉 / 注的标记
// ─────────────────────────────────────────────────────────────────────────────

/// 封面：书名 + 副题（竖排：书名距天 `lead`）。
#let cover(
  title: "四書章句集注",
  subtitle: "宋　朱熹　集注",
  lead: 55mm,
  title-size: 1.9em,
  sub-size: 1em,
  gap: 6em,
) = {
  // 竖排里「沿行方向的空白」用零高盒子给（行首 `h()` 会被吃掉）。
  box(width: lead, height: 0pt)
  text(size: title-size, title)
  box(width: gap, height: 0pt)
  text(size: sub-size, subtitle)
}

/// 「正在排标题体里的注」的状态。标题规则在渲染注之前置真、之后置假；
/// 注的实现据此决定排法（横排本里：标题里的注走行内小字，正文里的注走脚注）。
#let in-heading = state("tategaki-in-heading", false)

/// 注的标签。`as-note` 给注打上它，目录 / 标题规则据此把注从标题里排除。
#let note-tag = <tategaki-note>

/// 包住注的内容：前面加一个零宽、带 `note-tag` 标签的 `metadata`。
#let as-note(c) = [#metadata(none) #note-tag #c]

/// 内容里（**任意深度**）有没有带 `note-tag` 的元素。
///
/// `as-note` 返回的是一个序列（`metadata` + 注内容），所以不能只看顶层标签。
#let has-note(c) = {
  if type(c) != content {
    false
  } else if c.at("label", default: none) == note-tag {
    true
  } else if c.at("children", default: ()).any(has-note) {
    true
  } else if c.has("text") {
    // `text` 元素的 body。
    has-note(c.text)
  } else if c.has("child") {
    // `styled` 元素：`text(fill: …)` 这类设色包装产生的就是它（`source-marks` 设色时用），
    // 既没有 `children` 也没有 `text`，注标签在 `child` 里。
    has-note(c.child)
  } else {
    false
  }
}

/// 取标题体里的**标题文字**：收 `text` 元素，遇到注（`note-tag`）就停。
#let title-text(body) = {
  let kids = body.at("children", default: (body,))
  let out = ""
  for k in kids {
    if has-note(k) { break }
    if k.func() == text { out += k.at("text", default: "") }
  }
  out
}

/// 把标题体拆成 `(标题文字, 其余内容)`：注（`note-tag`）及其后的内容落到第二项。
///
/// 标题规则用它只给**标题**套大字 / 粗体 / 标题字体，注仍按正文字号排。
#let split-heading(body) = {
  let kids = body.at("children", default: (body,))
  let title = ""
  let rest = ()
  let in-note = false
  for k in kids {
    if in-note {
      rest.push(k)
    } else if has-note(k) {
      in-note = true
      rest.push(k)
    } else if k.func() == text {
      title += k.at("text", default: "")
    }
  }
  (title, rest.join())
}

/// 当前章的标题文字（`here()` 之前最近的一个层级 ≤ `level` 的 heading）。
///
/// 书眉用它做「奇数页排章名」：`header-odd: context current-heading()`。
#let current-heading(level: 1) = {
  let hits = query(selector(heading).before(here()))
  let out = ""
  for h in hits {
    if h.at("depth", default: 1) <= level { out = title-text(h.at("body")) }
  }
  out
}
