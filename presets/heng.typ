//! 大陆横排本（GB/T 15834 标点、集注作脚注、引文整段缩进）。
//!
//! 横排不需要竖排内核；这一份只用宏包里与方向无关的通用件：标记件（引文缩进 /
//! 专名号）、标题规则、缺字矢量回退。

#import "../core.typ": glyph-fallback, has-note, title-inline
#import "../marks.typ": quote-block, xian-mark
#import "../source.typ": source-marks

/// 源文档标记：注一律作**脚注**（按页重新编号），标题体里的注也一样——内核原生
/// 支持标题里的脚注，注落在页脚、目录条目与 PDF 书签里只留标题文字。
#let heng-marks(note-size: 0.85em, quote-cells: 3, xian-color: auto, colors: none) = source-marks(
  note: (b) => footnote(text(size: note-size, b)),
  quote: (b) => quote-block(b, cells: quote-cells),
  xian: (b) => xian-mark(b, color: xian-color),
  colors: colors,
  // 脚注内容会被 typst 搬到页脚，外层 `text(fill:)` 跟不过去，得连内容一起设色。
  tint-body: true,
)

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
  // 缺字矢量回退：映射由实例提供，宏包只给机制。
  show: glyph-fallback.with(registry: glyph-registry)
  show heading: it => heng-heading-rule(it, base: font-size)
  body
}
