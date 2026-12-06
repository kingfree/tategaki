//! tategaki heng —— 大陆横排体例（GB/T 15834 标点、集注作**脚注**）。
//!
//! 与四个竖排预设共用同一套源文档约定（`#zhu` / `#yin` / `#u`）与同一套标记件，
//! 只是排版方向与注的处理方式不同：
//!
//! - `#zhu` → **页脚脚注**（标题体里的注走行内小字，不作脚注）；
//! - `#yin` → 引文单元，整段右缩进；
//! - `#u` → 专名号，在字**下**（`xian-mark` 在横排里就是画在字下）。
//!
//! 开本默认正度 16 开 185 × 260 mm。

#import "../core.typ": in-heading, glyph-fallback, glyph-registry
#import "../marks.typ": as-note, heading-rule, quote-block, xian-mark
#import "../source.typ": source-marks

/// 大陆横排的字体链（简体宋体优先）。
#let heng-fonts = (
  "Noto Serif SC",
  "Source Han Serif SC",
  "Noto Serif CJK SC",
  "SimSun",
  "Noto Serif CJK TC",
)

/// 源文档标记：`#zhu` / `#yin` / `#u` 的实现。
///
/// - `note-size`：注文字号。
/// - `quote-cells`：`#yin` 引文单元整段缩进几格。
#let heng-marks(note-size: 0.85em, quote-cells: 3, xian-color: auto) = source-marks(
  note: (b) => as-note(context {
    if in-heading.get() {
      // 标题体里的注（卷题的注）：紧跟标题下面的小字，不作脚注。
      text(size: note-size, b)
    } else {
      footnote(text(size: note-size, b))
    }
  }),
  quote: (b) => quote-block(b, cells: quote-cells),
  xian: (b) => xian-mark(b, color: xian-color),
)

/// 大陆横排书籍模板。
///
/// - `paper`：`(宽, 高)`。
/// - `leading` / `spacing`：行间距 / 段间距（**段间距略大于行间距**）。
/// - `footnote-reset`：`"page"` 时脚注按页重新编号。
#let heng-book(
  paper: (185mm, 260mm),
  font-size: 10.5pt,
  margin: (top: 22mm, bottom: 22mm, inside: 20mm, outside: 18mm),
  font: heng-fonts,
  leading: 0.9em,
  spacing: 1.3em,
  heading-size: 1.7em,
  heading-sub-size: 1.2em,
  heading-font: none,
  heading-after: 0.6em,
  number: true,
  numbering: "1",
  footnote-reset: "page",
  body,
) = {
  set page(
    width: paper.at(0),
    height: paper.at(1),
    margin: margin,
    numbering: if number { numbering } else { none },
    number-align: center,
  )
  set text(font: font, lang: "zh", region: "CN", size: font-size)
  set par(leading: leading, spacing: spacing, justify: true, first-line-indent: 0em)
  set footnote(numbering: "1", reset: footnote-reset)
  show heading: it => heading-rule(
    it,
    base: font-size,
    size: heading-size,
    sub-size: heading-sub-size,
    font: heading-font,
    after: heading-after,
  )
  // 缺字矢量回退（私用区异体字）
  show: glyph-fallback.with(registry: glyph-registry)
  body
}
