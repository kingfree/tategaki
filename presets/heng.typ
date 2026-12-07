//! 大陆横排本（GB/T 15834 标点、集注作脚注、引文整段缩进）。
//!
//! 横排不需要竖排内核；这一份只用宏包里与方向无关的通用件：标记件（引文缩进 /
//! 专名号）、标题规则、缺字矢量回退。

#import "../core.typ": glyph-fallback, has-note, title-inline
#import "../marks.typ": quote-block, xian-mark
#import "../source.typ": source-marks

/// 源文档标记：注一律作**脚注**（按页重新编号），标题体里的注也一样——内核原生
/// 支持标题里的脚注，注落在页脚、目录条目与 PDF 书签里只留标题文字。
///
/// 注 body 开头放一个零宽 `metadata`，记「首行文字字号 ÷ 条目字号」（`ratio`）：脚注条目的
/// 序号位移按它算（见 `heng-footnote-entry`）。标记必须与 `text(size:)` **同级**——
/// `text(...)` 返回的是带样式的 content，遍历时读不到它的字段。
#let heng-marks(note-size: 0.85em, quote-cells: 3, xian-color: auto, colors: none) = {
  let k = if repr(note-size).ends-with("em") { note-size / 1em } else { 0.85 }
  source-marks(
    note: (b) => footnote([#metadata((ratio: k))#text(size: note-size, b)]),
    // 校勘记小一号（`source-marks` 默认是 `note(text(size: 0.8em, b))`），这里显式写出来，
    // 顺带把字号比标进去。
    jiao: (b) => footnote([#metadata((ratio: k * 0.8))#text(size: note-size, text(size: 0.8em, b))]),
    quote: (b) => quote-block(b, cells: quote-cells),
    xian: (b) => xian-mark(b, color: xian-color),
    colors: colors,
    // 脚注内容会被 typst 搬到页脚，外层 `text(fill:)` 跟不过去，得连内容一起设色。
    tint-body: true,
  )
}

/// 标题规则：卷题 / 序题（`= `）与篇题（`== `）各一套字号，标题后留 `after`。
///
/// 标题体不用拆成「标题 + 注」（注是脚注，由内核排到页脚）：文字段按标题字号 / 字重排
/// （走 `title-inline`，行厚仍是正文字号），其余内容（脚注标记等）原样跟在后面。
#let heng-heading-rule(it, base: 10.5pt, size: 1.7em, sub-size: 1.2em, after: 0.6em) = {
  let d = it.at("depth", default: 1)
  let sz = if d <= 1 { size } else { sub-size }
  let kids = it.body.at("children", default: (it.body,))
  text(size: base, {
    for k in kids {
      if k.func() == text and not has-note(k) {
        title-inline(k.at("text", default: ""), size: sz, weight: "bold")
      } else {
        k
      }
    }
    box(width: after, height: 0pt)
  })
}

/// 沿内容树找第一个 `metadata` 元素的值（没有就 `none`）。
#let find-meta(c) = {
  if c.func() == metadata { return c.at("value", default: none) }
  let kids = c.at("children", default: none)
  if kids != none {
    for x in kids {
      let v = find-meta(x)
      if v != none { return v }
    }
    return none
  }
  let b = c.at("body", default: none)
  if b == none { none } else { find-meta(b) }
}

/// 脚注条目：序号与**文字顶部齐平**。
///
/// 内核默认条目把序号做成 `super`（字号 0.6em、基线按字体度量上抬），放进脚注区后序号会
/// 高出同行文字的顶（实测 0.6–0.7pt；校勘记条目字号更小，高出约 2pt）。这里只改序号的
/// **基线位移**，不动字号，也不重写条目——缩进、序号盒宽（1.8em）、分隔线、续行行为都
/// 保持内核默认，版式（断行、页数）不变。
///
/// 位移取「首行文字墨迹顶 − 序号墨迹顶」= 0.85·T − 0.75·N：
/// - T 是这一条注首行文字的字号，N = 0.6em 是序号字号；汉字墨迹顶约 0.85em、数字约 0.75em
///   （实测 Noto Serif SC）。
/// - T 与条目字号 E 之比 `k` 由 `heng-marks` 写在注 body 里的零宽 `metadata` 标记给出
///   （`ratio`），没有标记按 `0.85`；位移 = (0.85·k − 0.45)·1em，`1em` 在条目里解析成 E。
///
/// `baseline` 向下为正，故取负值；给数值则直接用它（`0.27em` ≈ 普通注的位移）。
#let heng-footnote-entry(baseline: auto, entry) = {
  let dy = if baseline == auto {
    let m = find-meta(entry.note.body)
    let k = if type(m) == dictionary { m.at("ratio", default: 0.85) } else { 0.85 }
    (0.85 * k - 0.45) * 1em
  } else {
    baseline
  }
  set super(typographic: false, size: 0.6em, baseline: -dy)
  entry
}

/// 目录条目：页码从正文起算（`front-end` 之前的页不计）。
///
/// 条目走内核默认的 `it.indented(...)`（它返回块，所以每个条目独占一行并按层级对齐）；
/// 引导点放进 `1fr` 宽的盒子撑满剩余空间，页码跟在后面落在行尾——裸的 `it.fill` 会
/// 自己占满一整行，把页码挤到下一行行首。
#let heng-outline-entry(it) = context {
  let hits = query(<tategaki-front-end>)
  let off = if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
  let pg = it.element.location().page() - off
  link(it.element.location(), it.indented(it.prefix(), {
    it.body()
    [ ]
    box(width: 1fr, it.fill)
    [ ]
    numbering("1", pg)
  }))
}

/// 版面：正度 16 开、段间距略大于行间距、脚注按页重新编号。
#let heng-book(
  paper: (185mm, 260mm),
  margin: (top: 22mm, bottom: 22mm, inside: 20mm, outside: 18mm),
  font: (
    "Noto Serif SC",
    "Source Han Serif SC",
    "Noto Serif CJK SC",
    "SimSun",
    "Noto Serif CJK TC",
  ),
  font-size: 10.5pt,
  lang: "zh",
  region: "CN",
  number: true,
  page-numbering: "1",
  leading: 0.9em,
  spacing: 1.3em,
  justify: true,
  footnote-numbering: "1",
  footnote-number-baseline: auto,
  glyph-registry: (:),
  body,
) = {
  set page(
    width: paper.at(0),
    height: paper.at(1),
    margin: margin,
    numbering: if number { page-numbering } else { none },
    number-align: center,
  )
  set text(font: font, lang: lang, region: region, size: font-size)
  set par(leading: leading, spacing: spacing, justify: justify, first-line-indent: 0em)
  set footnote(numbering: footnote-numbering, reset: "page")
  // 脚注序号与文字顶部齐平（见 `heng-footnote-entry`）。
  show footnote.entry: heng-footnote-entry.with(baseline: footnote-number-baseline)
  // 缺字矢量回退：映射由实例提供，宏包只给机制。
  show: glyph-fallback.with(registry: glyph-registry)
  show heading: it => heng-heading-rule(it, base: font-size)
  body
}
