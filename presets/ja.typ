//! 日本語プリセット（`ja`）。
//!
//! 只负责把**日文默认值**填进 `core.typ` 的通用引擎：
//!
//! - `ja-book`：右綴じ・奇数页在左、柱（书眉）与ノンブル（页码）、2 位数字自动縦中横
//! - `ja-ruby-mono` / `ja-ruby-jukugo` / `ja-ruby-group`：ルビ（旁注引擎 `side-note`）
//! - `ja-warichu`：割注（`inline-note`）
//! - `ja-kenten`：圏点（`emphasis-mark`）
//!
//! 依据：W3C JLReq（日本語組版処理の要件）https://www.w3.org/TR/jlreq/
//! 与 JAGAT VC-WD-02；JIS X 4051 只在 JLReq 的引述范围内引用。
//!
//! ```typst
//! #import "tategaki/lib.typ": ja-book, ja-ruby-group, ja-warichu, ja-kenten
//! #show: ja-book.with(paper: "a5", title: [吾輩は猫である])
//! 明治#tcy[38]年、#ja-ruby-group("吾輩", "わがはい")は猫である。
//! ```

#import "../core.typ": book, tcy-rule, tcy-off, side-note, inline-note, emphasis-mark, marginal, papers

// ─────────────────────────────────────────────────────────────────────────────
// 日文默认值的薄封装
// ─────────────────────────────────────────────────────────────────────────────

/// モノルビ（JLReq 3.3.5）：每个亲文字配一个注音，注音与亲文字居中。
///
/// - `base`：亲文字（`str`）。
/// - `readings`：与亲文字等长的注音数组。
#let ja-ruby-mono = side-note.with(kind: "mono", size: 0.5em, side: "right", align: "center")

/// 熟語ルビ（JLReq 3.3.7）：每个亲文字的注音 ≤2 字时按モノルビ逐字对应，
/// 否则整词按グループルビ处理。
///
/// - `base`：亲文字（`str`）。
/// - `readings`：与亲文字等长的注音数组。
#let ja-ruby-jukugo = side-note.with(kind: "jukugo", size: 0.5em, side: "right", align: "center")

/// グループルビ（JLReq 3.3.6）：整词一个注音，长度不等时按 2:1 调整字间。
///
/// - `base`：亲文字（`str` 或 `content`）。
/// - `reading`：注音（`str`）。
#let ja-ruby-group = side-note.with(kind: "group", size: 0.5em, side: "right", spread: true)

/// 割注（JLReq 3.4.2）：行内双行小注，首尾用 2 倍注文字号的（ ）包住。
///
/// - `body`：`str`（自动拆成两行）或 `(第一行, 第二行)`。
#let ja-warichu = inline-note.with(size: 0.5em, bracket: ("（", "）"), bracket-scale: 2, gap: 0pt)

/// 圏点（JLReq 3.3.9）：每个字右侧配一个ゴマ点 `﹅`，字号为亲文字的 1/2。
///
/// - `body`：要强调的文字（`str`）。
#let ja-kenten = emphasis-mark.with(mark: "﹅", size: 0.5em, side: "right")

// ─────────────────────────────────────────────────────────────────────────────
// 书籍模板
// ─────────────────────────────────────────────────────────────────────────────

/// 日文竖排书籍模板：右綴じ、奇数页在左，柱在天头小口、ノンブル在地侧小口，
/// 均横排；2 位数字自动縦中横。
///
/// 依据与默认值：
///
/// - `paper: "a5"`、`font-size: 10pt`、`chars-per-line: 44`、`lines: 18`：
///   与 `bench` 的对标规格一致（`docs/benchmark.md` §1）。
/// - `line-pitch: 1.7`（行送 1.7zw = 字 1zw + 行间 0.7zw）：
///   行间 0.7zw 足以容纳 1/2 字号的ルビ／圏点（JLReq 2.5.2：ルビ・圏点不得改变行位置；
///   JLReq 3.4.2：割注也会向行间等量突出）。
/// - 右綴じ・奇数页在左：JLReq 2.2.3（縦組は右綴じ）与 2.6.2 注
///   （縦組の見開きでは右ページが偶数ページ、左ページが奇数ページ）。
/// - `header-gap: auto`（= 1 × `font-size`）：JLReq 2.6.1 a（柱・ノンブルと基本版面との
///   上下方向の最低の空き量は基本版面の文字サイズの全角アキ）。
/// - `header-side: "outer"` / `number-side: "outer"`：JLReq 2.6.1（天・小口寄りに柱）。
/// - `tcy: true`、`tcy-digits: 2`：JLReq 3.2.5（短い数字列は縦中横）。
///
/// 参数：
///
/// - `paper` / `font-size` / `chars-per-line` / `lines` / `line-pitch` / `margin`：
///   透传给 `book`（`margin: auto` 时按字詰め・行数反推版心）。
/// - `title`：柱的默认内容（`header` / `header-odd` / `header-even` 为 `auto` 时用）。
/// - `header`：两页都用同一个柱；`none` 表示不要柱。
/// - `header-odd` / `header-even`：奇数页 / 偶数页各自的柱（両柱方式，
///   JLReq 2.6.3：偶数页放高级标题、奇数页放低级标题）。
/// - `header-mode`：`"both"`（両柱）或 `"odd"`（片柱，只在奇数页排）。
/// - `header-indent` / `number-indent`：从版心边缘向内缩进（JLReq 2.6.1 b：0 或 1em）。
/// - `header-gap` / `number-gap`：与版面的最小间距；`auto` = 1 × `font-size`。
///   给了长度就按绝对值用（注意写 `1em` 会按调用处的字号解析）。
/// - `numbering`：ノンブル的编号格式（`"1"`、`"一"`、`"i"`……）。
/// - `number: true`：是否排ノンブル。
/// - `font`：`none` 表示用 `book` 的 `ja` 预设字体链；给了就覆盖。
/// - `tcy` / `tcy-digits`：自动縦中横（见 `tcy-rule`）。
#let ja-book(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 44,
  lines: 18,
  line-pitch: 1.7,
  margin: auto,
  title: none,
  header: auto,
  header-odd: auto,
  header-even: auto,
  header-mode: "both",
  header-indent: 0pt,
  header-gap: auto,
  number: true,
  numbering: "1",
  number-indent: 0pt,
  number-gap: auto,
  font: none,
  tcy: true,
  tcy-digits: 2,
  body,
) = {
  // book 的 auto 页边距公式（与 core 的 book 一致），只为算 header-ascent 的补偿
  let (pw, ph) = papers.at(paper)
  let line-length = chars-per-line * font-size
  let block-extent = lines * line-pitch * font-size - (line-pitch - 1) * font-size
  let m = if margin == auto {
    let rest-v = ph * 1mm - line-length
    let rest-h = pw * 1mm - block-extent
    (top: rest-v * 0.48, bottom: rest-v * 0.52, inside: rest-h * 0.53, outside: rest-h * 0.47)
  } else {
    margin
  }
  // typst 的 header-ascent / footer-descent 默认是页边距的 30%；
  // 不足 1em 时在内容里补足（JLReq 2.6.1 a）
  let gap-of = g => if g == auto { font-size } else { g }
  let head-extra = calc.max(0pt, gap-of(header-gap) - 0.3 * m.top)
  let foot-extra = calc.max(0pt, gap-of(number-gap) - 0.3 * m.bottom)

  // 柱 / ノンブル是横排的页边内容，但 `tcy-rule` 是全局 show rule，会把其中的 2 位数字
  // （例如「第12章」的 12、两位数的页码）转成縦中横——在横排里就是躺倒 90°。
  // 所以在页边内容里先把 `tcy-off` 置真，规则读到就原样返回。
  // 注意：这只挡自动縦中横；用户自己的 show rule（例如给正文加ルビ）仍会命中页边内容，
  // 需要在正文里用作用域块把 show rule 收起来。
  let head-content = if header == none {
    none
  } else {
    let odd-head = if header != auto { header } else if header-odd == auto { title } else { header-odd }
    let even-head = if header != auto { header } else if header-even == auto { title } else { header-even }
    context {
      tcy-off.update(true)
      marginal(
        odd: odd-head,
        even: even-head,
        side: "outer",
        indent: header-indent,
        gap: head-extra,
        v: bottom,
        size: 0.8 * font-size,
        only: if header-mode == "odd" { "odd" } else { none },
      )
    }
  }
  let foot-content = if not number {
    none
  } else {
    context {
      tcy-off.update(true)
      marginal(
        content: counter(page).display(numbering),
        side: "outer",
        indent: number-indent,
        gap: foot-extra,
        v: top,
        size: 0.8 * font-size,
      )
    }
  }

  show: book.with(
    preset: "ja",
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
    header: head-content,
    footer: foot-content,
  )
  if font != none { set text(font: font) }
  show: tcy-rule.with(enable: tcy, digits: tcy-digits)
  body
}
