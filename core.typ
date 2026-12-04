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
//! - 标点位置校正：`punct-shift`
//!
//! 需要带竖排内核的 typst（`text(dir: ttb)`，见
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

// ─────────────────────────────────────────────────────────────────────────────
// 縦中横
// ─────────────────────────────────────────────────────────────────────────────

/// 自动縦中横的守卫状态。`tcy` 在自己的盒子里把它置为 `true`，`tcy-rule`
/// 读到 `true` 就原样返回，因此显式 `#tcy[38]` 与自动规则同时存在时不会转两次。
/// 状态更新写在**盒子内部**，不会泄漏到盒子外面。
#let tcy-off = state("tategaki-tcy-off", false)

/// 縦中横：把 2–3 位数字横排塞进一格（1zw）。
///
/// 做法：在转置坐标系里把内容逆时针转 90°，页面层的顺时针 90° 正好抵消，
/// 于是字形在页面上是正立的、横向排列。`hwid` 让数字用半角字形，两位数正好 1zw；
/// 字体没有 `hwid` 时会略宽于 1zw。
#let tcy(body) = box({
  tcy-off.update(true)
  rotate(
    -90deg,
    reflow: true,
    text(features: ("hwid",), top-edge: 0.88em, bottom-edge: -0.12em, body),
  )
})

/// 自动縦中横的 show rule（用 `#show: tcy-rule.with(...)` 装到作用域里）。
///
/// - `enable`：是否启用。
/// - `digits`：只对长度**恰好**为 `digits` 的数字串做縦中横；更长的保持侧排。
/// - `min-digits`：长度下限（默认 1）。港台预设用 `digits: 3, min-digits: 2`
///   覆盖 2–3 位数字。
/// - `pattern`：匹配用的正则。默认把小数点与千分位一起吃进同一个匹配，
///   这样 `3.14`、`1,234` 不会被拆成「3」+「14」而误把 14 做成縦中横。
/// - `body`：作用域内剩余内容。
#let tcy-rule(
  enable: true,
  digits: 2,
  min-digits: 1,
  pattern: "[\d.,]+",
  body,
) = {
  show regex(pattern): it => context {
    let t = it.text
    let ok = enable and not tcy-off.get()
    if ok and t.len() <= digits and t.len() >= min-digits and t.match(regex("^\d{" + str(min-digits) + "," + str(digits) + "}$")) != none {
      tcy(t)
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
  let ok = p => p > 0 and p < n and not no-start.contains(cs.at(p)) and not no-end.contains(cs.at(p - 1))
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
    notes.push(place(top + left, dx: npos.at(i), dy: dy, text(size: size, c)))
  }

  box({
    set par(justify: false, first-line-indent: 0em)
    notes.join()
    base-layer
  })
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
///
/// 局限：不做 JLReq 3.4.3「割注跨本文两行」的拆开处理；注音过长时整块推到下一行。
#let inline-note(
  body,
  size: 0.5em,
  bracket: ("（", "）"),
  bracket-scale: 2,
  gap: 0pt,
  no-start: kinsoku-no-start,
  no-end: kinsoku-no-end,
) = {
  let (l1, l2) = if type(body) == array and body.len() == 2 {
    body
  } else if type(body) == str {
    split-2(body, no-start: no-start, no-end: no-end)
  } else {
    (body, none)
  }
  let inner = {
    set text(size: size)
    if l2 == none {
      l1
    } else {
      box(stack(
        dir: ttb,
        spacing: gap,
        align(center + top, l1),
        align(center + top, l2),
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
    if bracket != none {
      set text(size: bracket-scale * size)
      bracket.at(0)
    }
    inner
    if bracket != none {
      set text(size: bracket-scale * size)
      bracket.at(1)
    }
  })
}

/// 着重号 / 圏点（JLReq 3.3.9）。
///
/// 每个字配一个符号，符号字号 = 亲文字的 1/2，竖排时默认在字的右侧（接字、中心对齐）。
///
/// 参数：
///
/// - `body`：要强调的文字（`str`，逐字配符号）。
/// - `mark`：符号。JLReq 3.3.9：縦組用ゴマ点 `﹅`(U+FE45)，横組用ビュレット `•`(U+2022)。
/// - `size`：符号字号（JLReq 3.3.9：亲文字的 1/2）。
/// - `side`：`"right"` / `"above"`（默认）或 `"left"` / `"below"`。
#let emphasis-mark(body, mark: "﹅", size: 0.5em, side: "right") = {
  let cs = if type(body) == str { body.clusters() } else { () }
  if cs.len() == 0 {
    side-note(body, mark, kind: "group", size: size, side: side, spread: false)
  } else {
    side-note(body, cs.map(_ => mark), kind: "mono", size: size, side: side)
  }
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
    align(x + v, pad({
      if size != none { set text(size: size) }
      c
    }, left: pad-dict.left, right: pad-dict.right))
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 标点位置校正
// ─────────────────────────────────────────────────────────────────────────────

/// 内部：把单个字符转成安全的正则（转义元字符）。
#let regex-quote(c) = {
  let special = "\\.+*?()[]{}^$|"
  if special.contains(c) { "\\" + c } else { c }
}

/// 标点位置校正：按字符把标点移到指定位置（竖排里主要是「点号居中」「引号贴角」）。
///
/// - `shifts`：字典，键是单个字符，值是 `(dx, dy)`，单位是 `em`（相对当前字号）。
///   坐标系是**转置空间**：`dx` 沿行向下，`dy` 向页面左。
/// - `body`：作用域内剩余内容。
///
/// 局限：`move` 不改变布局宽度，被包住的标点占位仍是它的自然宽度，而且**不再参与
/// 内核的 CLReq 标点挤压**（连续约物、行首行末约物不会被压缩）。
#let punct-shift(shifts, body) = {
  for (c, d) in shifts {
    show regex(regex-quote(c)): it => move(dx: d.at(0) * 1em, dy: d.at(1) * 1em, it)
  }
  body
}
