//! tategaki — 縦組み（竖排）宏包。
//!
//! 需要带竖排内核的 typst（`text(dir: ttb)`，见
//! https://github.com/kingfree/typst 的 `feat/vertical-min` 分支）。
//! 本包只做用户态的事，不改内核：
//!
//! - `book`：竖排书籍模板（右綴じ、奇偶页镜像页边距、字詰め/行数、行送、页码）
//! - `tate`：只把作用域切成竖排
//! - `tcy`：縦中横（2–3 位数字横排塞进一格）
//! - `ruby`：ルビ（注音，竖排时在字右侧）
//!
//! ```typst
//! #import "@preview/tategaki:0.1.0": book, tcy, ruby
//! #show: book.with(preset: "ja", paper: "a5")
//! 明治#tcy[38]年#tcy[12]月、#ruby("吾輩", "わがはい")は猫である。
//! ```

/// 纸张尺寸（毫米）。
#let papers = (
  a4: (210, 297),
  a5: (148, 210),
  a6: (105, 148),
  b5: (176, 250),
  b6: (125, 176),
  bunko: (105, 148),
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

/// 把作用域切成竖排（行自上而下、列自右向左）。
#let tate(body) = {
  set text(dir: ttb)
  body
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
  body,
) = {
  let p = presets.at(preset)
  let (pw, ph) = papers.at(paper)
  let size = font-size
  let leading = line-pitch * size - size
  let line-length = chars-per-line * size
  let block-extent = lines * line-pitch * size - (line-pitch - 1) * size
  let m = if margin == auto {
    let rest-v = ph * 1mm - line-length
    let rest-h = pw * 1mm - block-extent
    (
      top: rest-v * 0.48,
      bottom: rest-v * 0.52,
      inside: rest-h * 0.53,
      outside: rest-h * 0.47,
    )
  } else {
    margin
  }

  set page(
    width: pw * 1mm,
    height: ph * 1mm,
    margin: m,
    binding: right,
    header: if header == none {
      none
    } else {
      context {
        set text(dir: ltr, size: 0.8 * size)
        header
      }
    },
    footer: if footer == auto {
      context {
        set text(dir: ltr, size: 0.8 * size)
        counter(page).display()
      }
    } else {
      footer
    },
  )
  set text(font: p.fonts, lang: p.lang, region: p.region, size: size, dir: ttb)
  // typst 的 par(spacing) 是段间「总」间距（会顶掉 leading），设成与 leading
  // 相等即得到「段间也是同样的行送」；LaTeX 的 \parskip 是额外叠加，语义不同。
  set par(
    leading: leading,
    justify: true,
    first-line-indent: (amount: 1em, all: true),
    spacing: leading,
  )
  body
}

/// 縦中横：把 2–3 位数字横排塞进一格（1zw）。
///
/// 做法：在转置坐标系里把内容逆时针转 90°，页面层的顺时针 90° 正好抵消，
/// 于是字形在页面上是正立的、横向排列。`hwid` 让数字用半角字形，两位数正好 1zw；
/// 字体没有 `hwid` 时会略宽于 1zw。
#let tcy(body) = box(
  rotate(
    -90deg,
    reflow: true,
    text(features: ("hwid",), top-edge: 0.88em, bottom-edge: -0.12em, body),
  ),
)

/// ルビ（注音）。竖排时注音在字的右侧；横排时在上方。
///
/// `size` 是注音字号（默认 0.5em）。这是用户态近似：不做注音溢出、与正文
/// 的 2:1 字间调整，也不支持跨行断开。
#let ruby(base, reading, size: 0.5em) = box(
  // 让列的中心轴穿过正文的中心（正文在注音下方 / 竖排时在注音左侧）。
  baseline: size + 0.5em,
  stack(dir: ttb, text(size: size, reading), base),
)
