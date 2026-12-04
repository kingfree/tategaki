//! 港台繁體中文預設（`tw`）。
//!
//! 只保留港台特有的東西，其餘全部用 `core.typ`：
//!
//! - `tw-book`：繁體書籍模板（CLReq 行距下限、右裝訂、奇數頁在左、書眉在書口側、頁碼在下方）
//! - 標點居中校正表（按字體實測）與 `tw-punct-shift`
//! - `tw-zhuozhong`（著重號，在字右）、`tw-xian`（專名號／甲式書名號，行間線在字左）、
//!   `tw-bopomofo`（注音符號，在右）
//!
//! 依據：W3C CLReq https://www.w3.org/TR/clreq/ 、教育部《重訂標點符號手冊》
//! https://language.moe.gov.tw/001/Upload/FILES/SITE_CONTENT/M0001/HAU/h3.htm
//!
//! ```typst
//! #import "tategaki/lib.typ": tw-book, tw-zhuozhong, tw-xian, tw-bopomofo
//! #show: tw-book.with(paper: "a5", title: [金剛經])
//! #tw-xian[孔子]#tw-zhuozhong[重要]，#tw-bopomofo("中文", "ㄓㄨㄥ ㄨㄣˊ")。
//! ```

#import "../core.typ": book, marginal, papers, punct-shift, side-note, emphasis-mark, tcy-rule

// ─────────────────────────────────────────────────────────────────────────────
// 字體
// ─────────────────────────────────────────────────────────────────────────────

/// 繁體字體候選鏈。標點位置由字體的 `vert` 字形決定；臺灣式「點號居中」需要字體
/// 本身提供相應字形，否則用下面的校正表。
#let tw-fonts = (
  "Noto Serif CJK TC",
  "Noto Serif TC",
  "Source Han Serif TC",
  "PMingLiU",
  "MingLiU",
  "新細明體",
  "Microsoft JhengHei",
)

// ─────────────────────────────────────────────────────────────────────────────
// 標點居中校正
// ─────────────────────────────────────────────────────────────────────────────

/// 標點居中校正表：`core.typ` 的 `punct-shift` 用的 `(dx, dy)`（單位 em）。
///
/// 坐標系是**轉置空間**：`dx` 沿行向下，`dy` 向頁面左。表裡的數值由實測的
/// 「墨跡中心相對字面框中心的偏移 `cx(右+) / cy(下+)`」換算而來：
/// `(dx, dy) = (-cy, cx)`。實測方法見 `docs/preset-tw.md`。
///
/// - `noto`：Noto Serif CJK TC。字體本身已接近居中，只需極小位移。
/// - `pmingliu`：PMingLiU / MingLiU。點號在字面右上（日式），需要較大位移。
#let tw-punct-shifts = (
  noto: (
    "。": (0.000, 0.003),
    "，": (0.027, -0.015),
    "、": (-0.009, -0.030),
    "；": (-0.096, -0.006),
    "：": (-0.036, 0.000),
    "？": (-0.003, -0.009),
    "！": (-0.003, 0.000),
    "．": (0.000, 0.003),
  ),
  pmingliu: (
    "。": (0.305, 0.322),
    "，": (0.317, 0.389),
    "、": (0.323, 0.328),
    "；": (-0.051, 0.000),
    "：": (0.003, 0.000),
    "？": (0.000, -0.003),
    "！": (0.000, 0.000),
    "．": (0.371, 0.386),
  ),
)

/// 標點居中校正的 show rule。用 `#show: tw-punct-shift.with(font: "noto")` 裝到作用域裡。
///
/// - `font`：`tw-punct-shifts` 裡的鍵（`"noto"` / `"pmingliu"`），或直接給一張
///   `字符 -> (dx, dy)` 的字典。
/// - `body`：作用域內剩餘內容。
///
/// 局限：`move` 不改變佔位寬度，被包住的標點不再參與內核的 CLReq 標點擠壓。
#let tw-punct-shift(font: "noto", body) = {
  let shifts = if type(font) == str { tw-punct-shifts.at(font) } else { font }
  punct-shift(shifts, body)
}

// ─────────────────────────────────────────────────────────────────────────────
// 雙面裝：線在左、點在右
// ─────────────────────────────────────────────────────────────────────────────

/// 著重號（CLReq：直排時在字**右**側，1/2 字號）。
///
/// - `body`：要強調的文字（`str`）。
#let tw-zhuozhong = emphasis-mark.with(mark: "﹅", size: 0.5em, side: "right")

/// 專名號／甲式書名號（CLReq：直排時行間線在字**左**側）。
///
/// - `body`：要標線的文字。
/// - `stroke`：線型。
/// - `gap`：線與字面框的間距。
#let tw-xian(body, stroke: 0.5pt, gap: 0.12em) = context {
  let w = measure(body).width
  side-note(
    body,
    box(inset: (top: gap, bottom: gap), line(length: w, stroke: stroke)),
    kind: "group",
    size: 1em,
    side: "left",
    spread: false,
  )
}

/// 注音符號（bopomofo）：注音在字**右**側，1/2 字號。
///
/// - `base`：被注音的字（`str`）。
/// - `reading`：注音（`str`），聲調符號照一般排法寫在音節後。
#let tw-bopomofo = side-note.with(kind: "group", size: 0.5em, side: "right", spread: true)

// ─────────────────────────────────────────────────────────────────────────────
// 書籍模板
// ─────────────────────────────────────────────────────────────────────────────

/// 繁體中文豎排書籍模板。
///
/// 依據與預設值：
///
/// - `lang: "zh"`、`region: "TW"`：內核按此選 CNS 標點風格（CLReq 的臺灣式標點）。
/// - `line-pitch: 1.5`：CLReq 行距下限——單面裝 1/2 em（即 1.5zw），雙面裝 5/8 em
///   （1.625zw，傳 `line-pitch: 1.625`）。
/// - 右裝訂、奇數頁在左：`book` 的 `binding: right`。
/// - 書眉在書口（小口）側、頁碼在下方書口側：CLReq 對臺灣直排書的常見做法
///   （書眉也可放在天頭，傳 `header-side: "left"` / `"right"` 固定一側）。
/// - `tcy: true`、`tcy-digits: 3`：CLReq 的「縱中橫」用於 2–3 位數字。
/// - `punct: "noto"`：標點居中校正表；`none` 表示不校正（字體已提供居中字形時）。
///
/// 參數：
///
/// - `paper` / `font-size` / `chars-per-line` / `lines` / `line-pitch` / `margin`：透傳給 `book`。
/// - `title`：書眉的預設內容。
/// - `header` / `footer`：覆蓋書眉／頁碼（`none` 表示不要）。
/// - `header-side` / `number-side`：`"outer"`（書口）/ `"inner"`（訂口）/ `"left"` / `"right"`。
/// - `font`：字體候選鏈，預設 `tw-fonts`。
/// - `punct`：見上。
/// - `tcy` / `tcy-digits` / `tcy-min-digits`：自動縱中橫。
#let tw-book(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 40,
  lines: 18,
  line-pitch: 1.5,
  margin: auto,
  title: none,
  header: auto,
  footer: auto,
  header-side: "outer",
  number-side: "outer",
  font: tw-fonts,
  punct: "noto",
  tcy: true,
  tcy-digits: 3,
  tcy-min-digits: 2,
  body,
) = {
  let head = if header == none {
    none
  } else {
    context {
      marginal(content: if header == auto { title } else { header }, side: header-side, v: bottom, size: 0.8 * font-size)
    }
  }
  let foot = if footer == none {
    none
  } else {
    context {
      marginal(content: if footer == auto { counter(page).display() } else { footer }, side: number-side, v: top, size: 0.8 * font-size)
    }
  }

  show: book.with(
    preset: "tw",
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
    header: head,
    footer: foot,
  )
  set text(font: font)
  if punct != none {
    show: tw-punct-shift.with(font: punct)
  }
  show: tcy-rule.with(enable: tcy, digits: tcy-digits, min-digits: tcy-min-digits)
  body
}
