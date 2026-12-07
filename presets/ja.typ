//! 日本語プリセット（`ja`）。
//!
//! 只负责把**日文默认值**填进 `core.typ` 的通用引擎：
//!
//! - `ja-book`：右綴じ・奇数页在左、柱（书眉）与ノンブル（页码）、2 位数字自动縦中横
//! - `ja-ruby-mono` / `ja-ruby-jukugo` / `ja-ruby-group`：ルビ（旁注引擎 `side-note`）
//! - `ja-ruby-text`：青空文庫式の注音标记（`｜親文字《ルビ》` / `親文字《ルビ》`）
//! - `ja-warichu` / `ja-warichu-pair`：割注（`inline-note`）
//! - `ja-kenten` / `ja-bouten`：圏点（`emphasis-mark`）；`ja-kenten-ruby`：圏点＋ルビ
//! - `ja-heading`：行取り見出し
//! - `ja-bochu`：行間注（傍注）
//! - `ja-super` / `ja-sub`：添え字
//! - `ja-figure` / `ja-image`：正立图表
//! - `ja-tcy-latin`：西文缩写的縦中横
//!
//! 依据：W3C JLReq（日本語組版処理の要件）https://www.w3.org/TR/jlreq/
//! 与 JAGAT VC-WD-02；JIS X 4051 只在 JLReq 的引述范围内引用。
//! 条文号与实测结论见 `docs/preset-ja.md`。
//!
//! ```typst
//! #import "tategaki/lib.typ": ja-book, ja-ruby-group, ja-warichu, ja-kenten
//! #show: ja-book.with(paper: "a5", title: [吾輩は猫である])
//! 明治#tcy[38]年、#ja-ruby-group("吾輩", "わがはい")は猫である。
//! ```

#import "../core.typ": book, tcy, tcy-rule, tcy-off, side-note, inline-note, inline-note-line, emphasis-mark, marginal, marginal-v, papers, side-line, upright, upright-image, layout-geom, number-fmt, page-fore
#import "../marks.typ": as-note, heading-rule, quote-block, shuming-rule, xian-mark
#import "../source.typ": source-marks

// `numbering` 是 typst 内建函数，但 `ja-book` 的参数也叫 `numbering`（字符串）会遮住它；
// 别名 `number-fmt` 由 `core.typ` 统一提供，预设不再各存一份。

// ─────────────────────────────────────────────────────────────────────────────
// ルビ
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

// ─────────────────────────────────────────────────────────────────────────────
// 割注
// ─────────────────────────────────────────────────────────────────────────────

/// 割注（JLReq 3.4.2）：行内双行小注，首尾用 2 倍注文字号的（ ）包住。
///
/// - `body`：`str`（自动拆成两行）或 `(第一行, 第二行)`。
#let ja-warichu = inline-note.with(size: 0.5em, bracket: ("（", "）"), bracket-scale: 2, gap: 0pt)

/// 割注（显式两行）：`ja-warichu` 的 `body` 是数组时的具名版本，
/// 免得在调用处写 `#ja-warichu((第一行, 第二行))` 的双重括号。
///
/// 局限与 `ja-warichu` 相同：整块是不可断的行内盒，一列排不下时整体推到下一列，
/// 不做 JLReq 3.4.3「割注跨本文两行」的拆开处理。
///
/// - `first` / `second`：两行内容（`str` 或 `content`）。
#let ja-warichu-pair(first, second, size: 0.5em, bracket: ("（", "）"), bracket-scale: 2, gap: 0pt) = inline-note(
  (first, second),
  size: size,
  bracket: bracket,
  bracket-scale: bracket-scale,
  gap: gap,
)

// ─────────────────────────────────────────────────────────────────────────────
// 圏点（傍点）
// ─────────────────────────────────────────────────────────────────────────────

/// 圏点の種類 → 符号（JLReq 3.3.9 / JIS X 4051 の圏点用文字）。
///
/// JLReq 3.3.9 只点名两个：縦組のゴマ点 `﹅`(U+FE45 SESAME DOT) 与
/// 横組のビュレット `•`(U+2022 BULLET)。其余种类取自 JIS X 4051 的圏点用文字表
/// （同 JLReq 附录的符号表）：白ゴマ `﹆`(U+FE46)、黒丸 `●`(U+25CF)、
/// 白丸 `○`(U+25CB)、二重丸 `◎`(U+25CE BULLSEYE)、蛇の目 `◉`(U+25C9 FISHEYE)。
/// ばつ点不在 JLReq / JIS X 4051 的表里（出版慣行），这里取 `×`(U+00D7
/// MULTIPLICATION SIGN)，需要别的字形时用 `mark:` 覆盖。
#let ja-bouten-marks = (
  goma: "﹅",
  shirogoma: "﹆",
  maru: "●",
  shiro: "○",
  nijumaru: "◎",
  janome: "◉",
  batsu: "×",
  bullet: "•",
  // Harano Aji Mincho は U+FE45 / U+FE46 を「ごま粒 1 個」の字形で描く。
  // 旧来の「二点ゴマ」の見た目が要るときは U+2025 TWO DOT LEADER（縦組では
  // `vert` で縦二点になる）を使う。
  goma2: "‥",
)

/// 圏点（JLReq 3.3.9）：每个字右侧配一个符号，字号为亲文字的 1/2。
///
/// - `body`：要强调的文字（`str`）。
/// - `kind`：`"goma"`（默认，ゴマ点 `﹅`）/ `"shirogoma"`（白ゴマ `﹆`）/
///   `"maru"`（黒丸 `●`）/ `"shiro"`（白丸 `○`）/ `"nijumaru"`（二重丸 `◎`）/
///   `"janome"`（蛇の目 `◉`）/ `"batsu"`（ばつ点 `×`）/ `"bullet"`（ビュレット `•`，横組用）/
///   `"goma2"`（二点ゴマ `‥`、フォントが U+FE45 を一点で描く場合の代替）。
/// - `mark`：直接给符号，覆盖 `kind`（`str`）。
/// - `size`：符号字号（JLReq 3.3.9：亲文字的 1/2）。
/// - `side`：`"right"`（縦組）/ `"above"`（横組）或 `"left"` / `"below"`。
///
/// 慣行として圏点は句読点類・括弧類には付けない（JLReq 3.3.9 注）。
#let ja-bouten(body, kind: "goma", mark: none, size: 0.5em, side: "right") = {
  let m = if mark != none { mark } else { ja-bouten-marks.at(kind, default: ja-bouten-marks.goma) }
  emphasis-mark(body, mark: m, size: size, side: side)
}

/// 圏点（ゴマ点）。`ja-bouten` 的默认种类，保留给已经写好的文档。
///
/// - `body`：要强调的文字（`str`）。
#let ja-kenten = emphasis-mark.with(mark: "﹅", size: 0.5em, side: "right")

/// 傍線（JLReq 3.3.9 注の「傍線（又は下線）」、位置は JLReq 2.5.1 / Figure 37）。
///
/// 縦組では親文字の**右側**（ルビ・圏点と同じ側の行間）か**左側**に引く。
/// 線は内核の `underline`（右）/ `overline`（左）に任せる：行を厚くせず、
/// 行位置も変えない（JLReq 2.4.2 注「行間にルビ・圏点・傍線・下線などを配置する
/// 例がある．このようなものを配置した場合でも，行間は一定にし，変更しない」）、
/// かつ列をまたいで切れる。
///
/// - `body`：線を引く文字。
/// - `side`：`"right"`（既定、ルビと同じ側）/ `"left"`。
/// - `stroke` / `offset`：`underline` / `overline` と同じ（`auto` = 既定）。
#let ja-bousen(body, side: "right", stroke: auto, offset: auto) = side-line(
  body,
  side: side,
  stroke: stroke,
  offset: offset,
)

/// 内部：只在盒外摆一圈符号（不含亲文字层），`dy` 是符号层的起点偏移。
///
/// `side-note` 总是把注音层和亲文字层一起返回；圏点とルビを併用するときは
/// 親文字层只要一份，所以符号层单独摆。
#let ja-mark-layer(base, mark, size, dy) = {
  let cs = if type(base) == str { base.clusters() } else { () }
  if cs.len() == 0 {
    // 亲文字是 content：整块居中摆一个符号
    let bw = measure(base).width
    let kw = measure(text(size: size, mark)).width
    place(top + left, dx: bw / 2 - kw / 2, dy: dy, text(size: size, mark))
  } else {
    let parts = ()
    let acc = 0pt
    let kw = measure(text(size: size, mark)).width
    for c in cs {
      let w = measure(c).width
      parts.push(place(top + left, dx: acc + w / 2 - kw / 2, dy: dy, text(size: size, mark)))
      acc += w
    }
    parts.join()
  }
}

/// 圏点＋ルビ（JLReq 3.3.9 ＋ jlreq-d §5.6.2）。
///
/// 两者都放在亲文字的右侧（縦組）时不能重叠。jlreq-d §5.6.2 的处理是
/// 「ルビと圏点の場合は，圏点を移動させ…縦組では右方向に」，即
/// **圏点放在ルビ的外侧**（离亲文字更远）；三者并用时顺序是
/// 傍線 → ルビ → 圏点。JLReq 3.3.9 本身没有规定并用时的内外关系。
///
/// - `base`：亲文字（`str`）。
/// - `reading`：注音（`str`；`ruby-kind: "mono"` / `"jukugo"` 时是与亲文字等长的数组）。
/// - `kind` / `mark` / `size`：圏点（同 `ja-bouten`）。
/// - `ruby-kind` / `ruby-size` / `spread`：ルビ（同 `ja-ruby-*`）。
/// - `side`：`"right"`（默认）/ `"left"`。
#let ja-kenten-ruby(
  base,
  reading,
  kind: "goma",
  mark: none,
  size: 0.5em,
  ruby-kind: "group",
  ruby-size: 0.5em,
  spread: true,
  side: "right",
) = context {
  let m = if mark != none { mark } else { ja-bouten-marks.at(kind, default: ja-bouten-marks.goma) }
  // ルビ层的厚度（side-note 把注音层贴在亲文字外侧）
  let rh = measure(text(size: ruby-size, reading)).height
  let kh = measure(text(size: size, m)).height
  let dy = if side == "left" or side == "below" { rh } else { -(rh + kh) }
  box({
    set par(justify: false, first-line-indent: 0em)
    ja-mark-layer(base, m, size, dy)
    side-note(base, reading, kind: ruby-kind, size: ruby-size, side: side, spread: spread, align: "center")
  })
}

// ─────────────────────────────────────────────────────────────────────────────
// 見出し（行取り）
// ─────────────────────────────────────────────────────────────────────────────

/// 見出しのレベル → 行取り数（既定値）。
///
/// JLReq 4.1.6 只说「見出しのレベルに応じて行取り数を変える」并给了 Figure 213
/// （大・中・小見出しの行取りの設定例，图里的数字不在正文里）；JLReq 2.4.2 / 2.4.3
/// 是基本版面の設計，不是行取りの既定値。这里取 jlreq（LaTeX）パッケージの既定
/// （`_part{lines=3}` / `_section{lines=2}` / `_subsection{lines=2}`）作为默认，
/// level ≥ 4 退化为 1 行（不做行取り）。
#let ja-heading-lines = (3, 2, 2)

/// 見出しのレベル → 文字サイズ比（JLReq 4.1.3：本文 9pt なら小 10pt・中 12pt・大 14pt）。
#let ja-heading-scale = (1.556, 1.333, 1.111)

/// 見出しのレベル → 行頭字下げ（基本版面の文字サイズで 4・6・8 字；JLReq 4.1.3 注）。
#let ja-heading-indent = (4, 6, 8)

/// 内部：行取りの占める領域（行送り方向）を、ブロックの実際の外側アキから逆算する。
///
/// ブロックの前後のアキ（`above` / `below`）と行間 `lead` の関係は
/// `adv = above + height + below − lead`（行頭では `above` が捨てられるので
/// `height + below`）。これが `k × pitch` になるように `height` を決める。
#let ja-slot-height(k, pitch, lead, above, below) = k * pitch + lead - above - below

/// 行取り見出し（JLReq 4.1.6「行取りの処理例」）。
///
/// 見出しが N 行取りの領域を占め、内容は N 行の中央に配置する。占める領域は
/// 「行の幅 × N ＋ 行間 × (N−1)」（JLReq 4.1.6）で、**後続の行の位置を変えない**
/// （JLReq 2.5.2：行位置は基本版面で設定した位置に従う）。中にルビ・圏点・割注を
/// 入れてよい。
///
/// - `level`：見出しのレベル（1 = 大見出し、2 = 中見出し、3 = 小見出し）。
/// - `lines`：行取り数。`auto` = 按 `level` 取 `ja-heading-lines`，
///   并且内容折り返して既定値に収まらないときは必要行数まで自動で増やす。
///   数値を渡すとその行数固定（収まらなくても増やさない）。
/// - `size`：見出しの文字サイズ。`auto` = 按 `level` 取 `ja-heading-scale` × 基本字号。
/// - `indent`：行頭字下げ（基本字号の整数倍が望ましい、JLReq 4.1.3 注）。
///   `auto` = 按 `level` 取 `ja-heading-indent` × 基本字号；`0pt` で天付き。
/// - `halign`：`"start"`（行頭そろえ＋字下げ、縦組の既定）/
///   `"center"`（中央そろえ、横組の大・中見出しで多い）。
///   （参数名不叫 `align`，否则会遮住函数体里要用的 `align()`。）
/// - `leading`：見出しが 2 行以上に折り返したときの行間。
///   `auto` = 見出し文字サイズの二分アキ（JLReq 4.1.6 注：三分アキ又は二分アキ）。
/// - `body`：見出しの内容。
///
/// 局限：見出しは一体として扱う（`breakable: false` / `sticky: true`、
/// JLReq 4.1.6 注・4.1.7）ので、ページ末で本文が 1 行も入らないときは
/// 見出しごと次ページへ送られる（前のページ末は空いたまま）。
#let ja-heading(
  level: 1,
  lines: auto,
  size: auto,
  indent: auto,
  halign: "start",
  leading: auto,
  body,
) = context {
  let base = text.size
  let lead = par.leading
  let pitch = base + lead
  let lv = int(calc.max(1, level))
  let idx = calc.min(lv, 3) - 1
  let sz = if size == auto { base * ja-heading-scale.at(idx) } else { size }
  let ind = if indent == auto { base * ja-heading-indent.at(idx) } else { indent }
  let ld = if leading == auto { 0.5 * sz } else { leading }
  let inner = {
    set par(justify: false, first-line-indent: 0em, leading: ld)
    set text(size: sz)
    if halign == "center" {
      align(center + horizon, body)
    } else {
      align(horizon, pad(left: ind, body))
    }
  }
  let need = measure(inner).height
  let k = if lines == auto {
    calc.max(ja-heading-lines.at(idx), int(calc.ceil((need + lead) / pitch)))
  } else {
    int(lines)
  }
  block(
    width: 100%,
    height: ja-slot-height(k, pitch, lead, lead, lead),
    above: lead,
    below: lead,
    breakable: false,
    sticky: true,
    inner,
  )
}

// ─────────────────────────────────────────────────────────────────────────────
// 傍注（行間注）
// ─────────────────────────────────────────────────────────────────────────────

/// 行間注（JLReq 4.2.1 の注「行間注など」）。
///
/// 小字を本文の列の**右側の行間**に配置する。行を厚くせず、行位置も変えない
/// （JLReq 2.5.2）。`base` を与えたときは `side-note` と同じ 2:1 規則
/// （JLReq 3.3.6 / JIS X 4051：長い側をベタ組にし、短い側の字間を 2u・両端 1u で
/// 広げる）で親文字と長さをそろえる。
///
/// なお JLReq の「傍注（縦組）」は別物（見開き単位・小口側に掲げる注、JLReq 4.2.6）。
/// ここで作るのは行間に置く注（行間注）である。
///
/// - `body`：注の本文（`str` または `content`）。
/// - `size`：注の文字サイズ（既定 0.5em）。
/// - `align`：`"start"` = 注の先頭が挿入位置にそろう（親文字なし時の既定）、
///   `"end"` = 注の末尾が挿入位置にそろう（直前の語句に注を掛けるときに使う）。
///   `base` を与えたときは無視され、注は親文字に対して中付きになる。
/// - `base`：注を掛ける親文字（`str`）。与えると親文字も一緒に組む（`side-note` と同じ）。
/// - `spread`：`base` を与えたとき、長さ不一致を 2:1 規則で調整するか。
/// - `side`：`"right"`（既定、縦組）/ `"left"`。
///
/// 局限：`base: none` のとき、注は行末を越えると次の列の領域にはみ出す
/// （行間注は行をまたげない）。長い注は `base` を与えるか、内容を分割すること。
#let ja-bochu(body, size: 0.5em, align: "start", base: none, spread: true, side: "right") = context {
  if base == none {
    let em = text.size
    let inner = text(size: size, body)
    let w = measure(inner).width
    let h = measure(inner).height
    let dx = if align == "end" { -w } else { 0pt }
    let dy = if side == "left" or side == "below" { em } else { -h }
    box(width: 0pt, height: em, {
      set par(justify: false, first-line-indent: 0em)
      // 外面的盒子宽度是 0（不占行内位置），所以给注一个显式宽度的内层盒子，
      // 否则注会在 0 宽的区域里被折成一字一行、沿行送り方向堆起来。
      place(top + left, dx: dx, dy: dy, box(width: w, inner))
    })
  } else {
    side-note(base, body, kind: "group", size: size, side: side, spread: spread)
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 添え字
// ─────────────────────────────────────────────────────────────────────────────

/// 内部：添え字の箱。`dy` は箱の上端からの外側オフセット。
#let ja-ornament(body, base, size, dy) = context {
  let em = text.size
  let sz = size * em
  let inner = text(size: sz, body)
  let w = measure(inner).width
  let bw = if base == none { 0pt } else { measure(base).width }
  box(width: bw + w, height: em, {
    set par(justify: false, first-line-indent: 0em)
    place(top + left, dx: bw, dy: dy, box(width: w, inner))
    if base != none { base }
  })
}

/// 上付き添え字（JLReq 3.7.1）。縦組では親文字の**右側**（転置空間の −y、
/// つまりルビと同じ側の行間）に置き、行は厚くしない（JLReq 2.5.1）。
/// 親文字との字間はベタ組、大きさは親文字の 0.7 倍（JLReq 3.7.1 は 60% 前後を推奨）。
///
/// - `body`：添え字（`str` または `content`）。
/// - `base`：親文字（`str` / `content`）。与えると親文字と一体の箱になり、
///   行分割されない（JLReq 3.7.1：親文字群中の文字（添え字付き）は分割禁止）。
///   `none` のときは直前の文字に付く（分割禁止は呼び出し側の責任）。
/// - `size`：親文字に対する倍率（既定 0.7）。
///
/// JLReq 3.7.1 の注は、縦組では添え字付きの文字列を**時計回り 90° 回転**して
/// 配置する（短い場合は縦中横でもよい）としている。その方式はカーネルが
/// 欧文 run に対して自動で行うので、`H#ja-sub[2]O` と書かずに `H₂O` と書けばよい。
#let ja-super(body, base: none, size: 0.7) = context {
  let h = measure(text(size: size * text.size, body)).height
  ja-ornament(body, base, size, -h)
}

/// 下付き添え字（JLReq 3.7.1）。縦組では親文字の**左側**（転置空間の +y、
/// ルビと反対側の行間）に置く。他は `ja-super` と同じ。
///
/// - `body`：添え字。
/// - `base`：親文字（`none` なら直前の文字に付く）。
/// - `size`：親文字に対する倍率（既定 0.7）。
#let ja-sub(body, base: none, size: 0.7) = context {
  let em = text.size
  ja-ornament(body, base, size, em)
}

// ─────────────────────────────────────────────────────────────────────────────
// 図版（正立）
// ─────────────────────────────────────────────────────────────────────────────

/// 縦組でも正立する内容。`core` の `upright`（`rotate(-90deg, reflow: true, …)`）の別名。
/// 図版の中身（`rect` / `grid` / `cetz` など）はこれか `ja-image` に包む。
///
/// - `body`：ページ上に正立させたい内容。
#let ja-upright = upright

/// 縦組でも正立する画像。`core` の `upright` を使う。`width` / `height` は
/// **ページ上の**横・縦として効く。
///
/// - `path`：画像パス。`image()` を**このファイルで**呼ぶので、相対パスは `presets/`
///   からの相対になる（`core.typ` の `upright-image` だと `core.typ` からの相対）。
/// - `width` / `height` / `fit` / `alt`：`image` と同じ。
#let ja-image(path, width: auto, height: auto, fit: "contain", alt: none) = upright(
  image(path, width: width, height: height, fit: fit, alt: alt),
)

/// 図版（JLReq 4.3.3「縦組における図版配置の条件」）。
///
/// `body` は**ページ上に正立した内容**を渡す（`ja-image` か `ja-upright` で包む）。
/// 図題（図の名称）は既定で**図の下**（ページ下 = 転置空間の +x）に置く。
/// 図版は一体として扱い（`breakable: false`）、`snap: true` のときは占める
/// 行送り方向の量を 行送りの整数倍に切り上げて、**後続の行の位置を変えない**。
///
/// - `body`：図版の中身（`ja-image` / `ja-upright` で正立させた内容）。
/// - `caption`：図題（`none` で図題なし）。
/// - `caption-side`：`"below"`（既定、図の下）/ `"right"`（図の右 = 転置 −y）。
/// - `caption-size`：図題の文字サイズ（基本字号に対する倍率、既定 0.8）。
/// - `pad`：図版の前後の空き量。`auto` = 行間（`par.leading`）。
///   JLReq 4.3.3 は「最小の空き量は本文の文字サイズ又は行間、できれば 1.5 倍で統一」
///   としているので、1.5em などに変えたいときは長さを渡す。
/// - `snap`：行送りの整数倍に切り上げるか（既定 `true`）。
///
/// 局限：図版の行詰め方向の長さ（ページ上の高さ）が行長を超えるとはみ出す。
/// 図版周囲への本文の回り込み（JLReq 4.3.3 の「回り込み」）はしない。
///
/// 注意：`body` を**二重に** `rotate(-90deg, reflow: true, …)` すると横倒しになる
/// （`ja-figure` 自身は回転しない）。
#let ja-figure(
  body,
  caption: none,
  caption-side: "below",
  caption-size: 0.8,
  pad: auto,
  snap: true,
) = context {
  let em = text.size
  let lead = par.leading
  let pitch = em + lead
  let p = if pad == auto { lead } else { pad }
  let inner = if caption == none {
    body
  } else {
    let cap = text(size: caption-size * em, caption)
    // 転置空間では x = 行方向（ページ下向き）、y = 行送り方向（ページ左向き）。
    // 「図の下」= x 方向に並べる、「図の右」= y 方向の手前（ページ右）に並べる。
    if caption-side == "right" {
      grid(columns: 1, rows: (auto, auto), align: left, gutter: 0.5 * em, cap, body)
    } else {
      grid(columns: (auto, auto), rows: 1, align: top, gutter: 0.5 * em, body, cap)
    }
  }
  let m = measure(inner)
  let k = int(calc.max(1, calc.ceil((m.height + 2 * p - lead) / pitch)))
  block(
    width: m.width,
    height: if snap { ja-slot-height(k, pitch, lead, p, p) } else { m.height },
    above: p,
    below: p,
    breakable: false,
    align(horizon, inner),
  )
}

// ─────────────────────────────────────────────────────────────────────────────
// 縦中横
// ─────────────────────────────────────────────────────────────────────────────

/// 縦中横（西文缩写）。`PC` / `AI` / `PDF` のような 2–3 字の欧文を 1 格里横排。
///
/// `core` の `tcy` の薄いラッパー。`hwid` が効かない欧文は 1zw より広いので、
/// 既定の `fit: "shrink"` で等比に縮めて 1zw × 1zw に収める。
/// `fit: "extend"` は縮めず、行間に突き出す（行送りに余裕があるとき用）。
///
/// - `body`：横排にする文字列。
/// - `fit`：`"shrink"`（既定）/ `"extend"`。
///
/// 3 位以上の数字の方針：`ja-book` の既定 `tcy-digits: 2` は 2 位だけ自動縦中横、
/// 3 位以上は側排（時計回り 90°）のまま。3 位も縦中横にしたいときは
/// `ja-book(tcy-digits: 3)`（等比縮小で 1zw に収まる）か、個別に `#tcy[123]`。
/// JLReq 3.2.5 は「縦中横に配置する文字列は横方向にベタ組で配置し、全体を行の
/// 中央に配置する」とだけ定めており、桁数の目安は示していない。
#let ja-tcy-latin(body, fit: "shrink") = tcy(body, fit: fit)

// ─────────────────────────────────────────────────────────────────────────────
// 青空文庫式の注音
// ─────────────────────────────────────────────────────────────────────────────

/// 内部：字簇数组里第一个 `ch` 的下标（没有则 `none`）。
#let ja-index-of(cs, ch) = {
  let out = none
  for (i, c) in cs.enumerate() {
    if out == none and c == ch { out = i }
  }
  out
}

/// 内部：把注音按亲文字数均分（余数给前面几段），返回与亲文字等长的数组。
///
/// 熟語ルビ（JLReq 3.3.7）は「それぞれの漢字等とその読みを示すルビとを
/// できるだけ対応させる」ので、1 つの注音文字列を親文字数で分割する。
/// 熟字訓（紫陽花《あじさい》など）は辞書なしでは判定できないので、
/// `ja-ruby-text(kind: "group")` で明示する。
#let ja-split-reading(reading, n) = {
  let cs = reading.clusters()
  let m = cs.len()
  if n <= 1 { return (reading,) }
  let q = int(m / n)
  let r = m - q * n
  let out = ()
  let acc = 0
  for i in range(n) {
    let len = q + (if i < r { 1 } else { 0 })
    out.push(cs.slice(acc, acc + len).join())
    acc += len
  }
  out
}

/// 内部：把 `｜親文字《ルビ》` / `親文字《ルビ》` 的一段解析成 `side-note`。
///
/// - `n` 段之外的规则：`n == 1`（親文字 1 字に注音 1 つ）ならモノルビ、
///   それ以外は熟語ルビ（各親文字の注音が 2 字以下ならモノルビ、3 字以上なら
///   グループルビに退化、`ja-ruby-jukugo` と同じ）。
/// - `m < n`（注音のほうが短い）ときはグループルビ。
#let ja-ruby-parse(s, kind: auto, size: 0.5em, side: "right") = {
  let cs = s.clusters()
  let i = ja-index-of(cs, "《")
  let j = ja-index-of(cs, "》")
  if i == none or j == none or j <= i { return s }
  let base-cs = cs.slice(0, i)
  let base = if base-cs.len() > 0 and base-cs.first() == "｜" { base-cs.slice(1).join() } else { base-cs.join() }
  let reading = cs.slice(i + 1, j).join()
  let tail = cs.slice(j + 1).join()
  let n = base.clusters().len()
  let m = reading.clusters().len()
  if n == 0 or m == 0 { return s }
  let use = if kind != auto {
    kind
  } else if n == 1 {
    "mono"
  } else if m < n {
    "group"
  } else {
    "jukugo"
  }
  let note = if use == "group" {
    side-note(base, reading, kind: "group", size: size, side: side, spread: true)
  } else {
    side-note(base, ja-split-reading(reading, n), kind: use, size: size, side: side, align: "center")
  }
  if tail == "" { note } else { note + tail }
}

/// 青空文庫式の注音标记（`｜親文字《ルビ》` / `親文字《ルビ》`）を `side-note` に変換する。
///
/// `#show: ja-ruby-text` として作用域に掛ければ、プレーンな青空文庫テキストを
/// そのまま組める。関数として `#ja-ruby-text[……]` と書いてもよい。
///
/// - `auto-base`：`｜` がないとき親文字をどこまで遡るか。
///   `"kanji"`（既定、青空文庫の慣行）= 《》の直前の**漢字の連続**（々〆ヵヶを含む）。
///   仮名にルビを振るときは `｜` で明示する。
///   `"kanji-kana"` = 直前の漢字・仮名の連続（`｜` を書き忘れたときの救済）。
/// - `kind`：`auto`（既定）/ `"mono"` / `"jukugo"` / `"group"`。
///   `auto` は親文字 1 字ならモノルビ、2 字以上なら熟語ルビ（各親文字の注音が
///   2 字以下ならモノルビ、3 字以上でグループルビに退化）。
///   熟字訓（紫陽花《あじさい》など）は自動判定できないので `"group"` を明示する。
/// - `size`：注音の文字サイズ（既定 0.5em、JLReq 3.3.3）。
/// - `side`：`"right"`（既定）/ `"left"`。
/// - `body`：作用域内の残り。
///
/// 注意：これは show rule なので、柱・ノンブルなどのページ余白の内容にも掛かる。
/// 余白に `《》` を書かないこと（`tcy-rule` と同じ制約）。
#let ja-ruby-text(body, auto-base: "kanji", kind: auto, size: 0.5em, side: "right") = {
  // 漢字：CJK 統合漢字（拡張 A 含む）＋ 々〆ヵヶ
  let kanji = "[㐀-䶿一-鿿々〆ヵヶ]"
  let cls = if auto-base == "kanji-kana" { "[㐀-䶿一-鿿々〆ヵヶぁ-ゟァ-ヿ]" } else { kanji }
  show regex("(｜[^｜《》]+|" + cls + "+)《[^｜《》]+》"): it => ja-ruby-parse(
    it.text,
    kind: kind,
    size: size,
    side: side,
  )
  body
}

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
///   行间 0.7zw 足以容纳 1/2 字号的ルビ／圏点（JLReq 2.5.2：ルビ・圏点不得改变行位置;
///   JLReq 3.4.2：割注也会向行间等量突出）。
/// - 右綴じ・奇数页在左：JLReq 2.2.3（縦組は右綴じ）与 2.6.2 注
///   （縦組の見開きでは右ページが偶数ページ、左ページが奇数ページ）。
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
/// - `header-side` / `number-side`：柱 / ノンブル放哪一侧：`"outer"`（默认，小口寄り）/
///   `"inner"`（ノド寄り）/ `"left"` / `"right"`。
/// - `numbering`：ノンブル的编号格式（`"1"`、`"一"`、`"i"`、`"I"`、`"a"`、`"A"`；
///   typst 支持漢数字 `"一"`）。全角数字 `"１"` 不支持。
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
  header-side: "outer",
  header-indent: 0pt,
  number: true,
  numbering: "1",
  page-offset: 0,
  number-side: "outer",
  number-indent: 0pt,
  font: none,
  tcy: true,
  tcy-digits: 2,
  // 标题（`= ` 卷题 / 序题、`== ` 篇题）；文库本用黑体
  heading-size: 1.4em,
  heading-sub-size: 1.2em,
  heading-weight: "regular",
  heading-font: ("MS Gothic", "Noto Sans CJK JP", "Meiryo"),
  heading-after: 1em,
  // 标题块与后文之间的空隙（竖排里是**列间**的空隙）。`auto` = 1em 与正文段落间隙
  // （`par.spacing`）取大者——标题与正文的间隙至少不小于段落间隙。
  heading-below: auto,
  // 书名号：日文体例保留《…》
  shuming: false,
  shuming-color: auto,
  body,
) = {
  let g = layout-geom(
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
  )

  // 柱 / ノンブル是横排的页边内容，但 `tcy-rule` 是全局 show rule，会把其中的 2 位数字
  // （例如「第12章」的 12、两位数的页码）转成縦中横——在横排里就是躺倒 90°。
  // 所以在页边内容里先把 `tcy-off` 置真，规则读到就原样返回。
  // 注意：这只挡自动縦中横；用户自己的 show rule（例如给正文加ルビ）仍会命中页边内容，
  // 需要在正文里用作用域块把 show rule 收起来。
  // 柱 / ノンブル畫在**頁面前景**裡（豎排）。不能用 typst 的 header / footer：
  // 內核只轉置正文流，頁眉區仍按頁面座標橫排，柱會被攤開在整頁寬上、
  // 兩位數的ノンブル也會橫著排（實測）。
  // 柱 / ノンブル走 core 的 `page-fore`（`marginal-v` 引擎）；`marginal-v` 内部会把
  // `tcy-off` 置真，所以 `tcy-rule` 不会把页边的 2 位数字（例如「第12章」的 12）
  // 转成縦中横。用户自己的 show rule（例如给正文加ルビ）仍会命中页边内容，
  // 需要在正文里用作用域块把 show rule 收起来。
  let fore = page-fore(
    g,
    title: title,
    header: header,
    header-odd: header-odd,
    header-even: header-even,
    header-mode: header-mode,
    header-side: header-side,
    header-indent: header-indent,
    header-size: 0.8 * font-size,
    number: number,
    numbering: numbering,
    number-side: number-side,
    number-indent: number-indent,
    number-size: 0.8 * font-size,
    page-offset: page-offset,
  )

  show: book.with(
    preset: "ja",
    paper: paper,
    font-size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    margin: margin,
    header: none,
    footer: none,
    foreground: fore,
  )
  show: tcy-rule.with(enable: tcy, digits: tcy-digits)
  // 标题：顶格（不吃段落首行缩进）+ 与后文之间留 `heading-below` 的列间空隙。
  show heading: it => context {
    let below = if heading-below == auto {
      // `measure` 在竖排下的 `width` 是沿行长度；「口」的沿行长度正好是当前 1em。
      let em = measure([口]).width
      let sp = par.spacing
      if type(sp) == length and sp > em { sp } else { em }
    } else {
      heading-below
    }
    block(
      // 标题**前面**不留额外空隙（保持原来的行内流行为），只给后文留 `below`。
      above: 0pt,
      below: below,
      {
        set par(first-line-indent: 0em)
        heading-rule(
          it,
          base: font-size,
          size: heading-size,
          sub-size: heading-sub-size,
          weight: heading-weight,
          font: heading-font,
          after: heading-after,
        )
      },
    )
  }
  show: shuming-rule.with(enable: shuming, color: shuming-color)
  // `set` 规则只作用于**同一个块内**后续的内容：装在 `if` 块里（块内没有后续内容）不会外泄，
  // 所以 `body` 要放在各自的块里。
  if font != none {
    set text(font: font)
    body
  } else {
    body
  }
}

// ───────────────────────── 源文档标记 ─────────────────────────

/// 源文档标记（见 `source-marks`）。
///
/// - `note-size`：割注字号（JLReq 3.4.2 的 1/2 偏小，文库本实际约 0.7）。
/// - `note-bracket`：割注首尾的括弧；`none` 不加（文库本不加）。
/// - `colors`：五类标记的设色（见 `siku-colors`），`none` 保持单色。
#let ja-marks(
  note-size: 0.7em,
  note-bracket: none,
  quote-cells: 3,
  xian-color: auto,
  colors: none,
) = source-marks(
  note: (b) => as-note(inline-note-line(b, size: note-size, bracket: note-bracket)),
  quote: (b) => quote-block(b, cells: quote-cells),
  xian: (b) => xian-mark(b, side: "right", color: xian-color),
  colors: colors,
)
