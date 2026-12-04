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

/// 把作用域切成竖排（行自上而下、列自右向左）。
#let tate(body) = {
  set text(dir: ttb)
  body
}

/// 把内容「在页面上正立」：抵消页面层的顺时针 90° 旋转。
///
/// 竖排下流里的所有内容最后都会被页面层顺时针转 90°，图片、图表、表格要在页面上正立
/// 就得先逆时针转回来。`reflow: true` 让旋转后的外框参与布局。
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

/// 段落级探针（**不占位**）：记下「行长」与行的起点，供可断夹注 / 割注算「本行还剩多少」。
///
/// 装法：`#show par: note-par`（`book` 默认会装上，`line-probe: false` 可关）。
/// 不装也能用 `inline-note`，只是 `breakable: true` 会退化成不可断。
#let note-par(it) = layout(size => {
  place(top + left, [#metadata((len: size.width)) <tategaki-line>])
  it
})

/// 竖排书籍模板。
///
/// - `preset`：`"ja"` / `"tw"` / `"cn"`，决定语言、地区与字体候选。
/// - `paper`：`"a5"` 等，见 `papers`。
/// - `font-size`：字号（1zw）。
/// - `chars-per-line` / `lines`：字詰め与行数，用来在 `margin: auto` 时反推版心。
/// - `line-pitch`：行送，单位 zw（1.7 即 1.7 倍字号）。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`；`inside` 是ノド（订口）。
/// - `header` / `footer`：横排内容；`footer: auto` 输出页码。
/// - `line-probe`：是否给每个段落装上 `note-par` 探针（可断夹注 / 割注靠它量「本行剩余」）。
///   默认 `true`；不需要可断注音时关掉可以省掉每段一个 `metadata`。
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
  line-probe: true,
  foreground: none,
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
    foreground: foreground,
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
        if page-offset == 0 {
          counter(page).display()
        } else {
          // 前置页（封面 / 目录）不计入正文页码：只改**显示**的数，不动计数器
          // （计数器一动，奇偶页的订口 / 小口就翻，页边内容和版框会错位）。
          numbering("1", counter(page).get().first() - page-offset)
        }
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
  // 可断夹注 / 割注要靠它量「本行剩余」；不占位，只多一个 metadata。
  // 注意：show rule 必须声明在 `book` 的作用域顶层，包在 `if` 块里会只作用于那个块。
  show par: if line-probe { note-par } else { it => it }
  body
}

// ─────────────────────────────────────────────────────────────────────────────
// 縦中横
// ─────────────────────────────────────────────────────────────────────────────

/// 自动縦中横的守卫状态。`tcy` 在自己的盒子里把它置为 `true`，`tcy-rule`
/// 读到 `true` 就原样返回，因此显式 `#tcy[38]` 与自动规则同时存在时不会转两次。
/// 状态更新写在**盒子内部**，不会泄漏到盒子外面。
#let tcy-off = state("tategaki-tcy-off", false)

/// 页边内容的遮断状态。`marginal` 在自己的内容里把它置为 `true`，本层的 show rule
/// （`tcy-rule` 等）读到 `true` 就原样返回，这样柱 / ノンブル不会被正文的自动规则改写。
///
/// 局限：只能挡住**读这个 state 的**规则。用户自己写的 `#show "…": …` 之类任意规则
/// 挡不住（typst 没有「遮断 show rule」的机制），需要用户自己把规则收进作用域块。
#let marginal-off = state("tategaki-marginal-off", false)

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
  show regex(pattern): it => context {
    let t = it.text
    let ok = enable and not tcy-off.get() and not marginal-off.get()
    if ok and t.len() <= digits and t.len() >= min-digits and t.match(regex("^\d{" + str(min-digits) + "," + str(digits) + "}$")) != none {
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

/// 每个可断注音实例的计数器（用来在 `query` 结果里认出自己）。
#let note-counter = counter("tategaki-note")

/// 内部：注音所在行的信息 `(rem: 本行从注音起点到行尾还剩多少, len: 行长)`；量不到时返回 `none`。
///
/// 位置来自**上一轮**排版的 `metadata`（typst 的 introspection 会迭代到稳定），
/// 所以第一次调用返回 `none`，第二轮起才有值。`id` 是注音实例的序号（从 1 起）。
#let note-line-info(id) = {
  let notes = query(<tategaki-note>)
  if id > notes.len() { return none }
  let me = notes.at(id - 1)
  let p = me.location().position()
  if p == none { return none }
  let lines = query(<tategaki-line>).filter(e => e.location().page() == me.location().page())
  if lines.len() == 0 { return none }
  let line = lines.first()
  let lp = line.location().position()
  if lp == none { return none }
  // 竖排：沿行 = 页面 y；横排：沿行 = 页面 x。
  let vertical = text.dir == ttb or text.dir == btt
  let used = if vertical { p.y - lp.y } else { p.x - lp.x }
  (rem: line.value.len - used, len: line.value.len)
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
///
/// **断行算法（`breakable: true`）**——先量夹注长度，再按「是否可能换行 / 换页」选不同的
/// 盒子组合，而不是用一个盒子解决所有情况：
///
/// 1. 量出整块夹注的沿行长度 `w`，以及本行从夹注起点到行尾的剩余空间 `rem`、行长 `L`
///    （`rem` / `L` 来自 `note-par` 放的不占位探针 + `location().position()`）。
/// 2. `w <= rem`：**一个盒子**（现有行为，最省）。
/// 3. `rem < w`：**每段一个盒子 + 段间强制换行**。第一段按 `rem` 切（带开括弧），
///    之后每段按整行 `L` 切，末段带闭括弧；每段各自按 `split-2` 拆成两行小字。
///    - 只可能换行（`w <= L`）：两段就够。
///    - 可能换页（`w > L`）：段数 = `ceil((w - rem) / L) + 1`，跨页由流式布局自然处理
///      （下一行在下一页），不需要额外机制。
///    - 本行连一列都放不下（`rem` 太小）：先强制换行，再从行首按整行切。
///
/// 位置来自上一轮排版，typst 的 introspection 会迭代到稳定，所以需要 2 轮收敛；
/// **同一段里可断夹注越多，需要的轮数越多，建议每段不超过 3 个**（typst 最多迭代 5 轮，
/// 超过会给出警告并停在最后一轮）。
///
/// 局限：`breakable` 只对 `str` / `(str, str)` 生效；没有装 `note-par` 时退化成不可断；
/// 段的切点不做禁则调整（只按字数切），行内两行小字的切点才走 `split-2` 的禁则。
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
) = {
  // 内部：把两行小字装成一个**不可断**的盒。
  //
  // `probe: true` 时把定位用的 `metadata` 放进盒子**内部**，这样它和注音一起被行分割器
  // 移动（放在盒子外面的话，行分割器可能在标签和注音之间断开，量到的位置就不对了）。
  // `row-align` 是两行小字沿行方向的对齐：`"center"`（JLReq 割注：两行行长尽量等长后居中）
  // 或 `"start"`（古籍夹注：两小列齐头）。
  let note-box(l1, l2, o: open, c: close, probe: false) = {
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
      if probe {
        [#metadata(()) <tategaki-note>]
      }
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
  } else if type(body) == str {
    split-2(body, no-start: no-start, no-end: no-end)
  } else {
    (body, none)
  }
  // 阅读顺序的全文（可断时用来切段）；不是纯文本就不给断。
  let full = if type(body) == str {
    body
  } else if type(body) == array and body.len() == 2 and body.all(x => type(x) == str) {
    body.at(0) + body.at(1)
  } else {
    none
  }

  // 情况 0：不可断 / 不是纯文本 → 一个盒子。
  if not breakable or full == none {
    note-box(rows.at(0), rows.at(1))
  } else {
    note-counter.step()
    context {
      let id = note-counter.get().first()
      let info = note-line-info(id)
      if info == none {
        // 第一轮：还不知道剩余空间。放一个**占满本行剩余空间**的探针盒 + 强制换行——
        // 这样本行的排版（含两端对齐的拉伸）与最终「第一段填满本行」时一致，
        // 下一轮量到的位置才不会在两轮之间来回跳（否则 introspection 不收敛）。
        box(width: 1fr, [#metadata(()) <tategaki-note>]) + linebreak(justify: true)
      } else {
        // 先量夹注长度，再决定用哪种盒子组合。
        let whole = note-box(
          ..split-2(full, no-start: no-start, no-end: no-end),
          probe: true,
        )
        let w = measure(whole).width
        if w <= info.rem {
          // 情况 1：放得下 → 一个盒子。
          whole
        } else {
        // 情况 2 / 3：放不下 → 按「本行剩余 / 整行」切段，每段一个盒子，段间强制换行。
        let cw = measure(text(size: size)[字]).width // 一列（一个注音字）的宽度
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
        let cs = full.clusters()
        let total = cs.len()
        // 累加器：`avail` 是当前这一行还能放多长，`first` 表示是不是第一段，
        // `probed` 表示定位用的 metadata 是否已经放进某个盒子。
        let st = (pos: 0, avail: info.rem, first: true, probed: false, out: ())
        while st.pos < total {
          let o = if st.first { ow } else { 0pt }
          // 每段都预留闭括弧的位置，这样末段一定放得下。
          let cols = int(calc.floor((st.avail - o - cwid) / cw))
          if cols < 1 {
            // 这一行连一列都放不下：强制换行，下一段从行首开始。
            st.out.push(linebreak(justify: true))
            st.avail = info.len
            st.first = false
          } else {
            let remaining = total - st.pos
            let take = int(calc.min(2 * cols, remaining))
            let last = take == remaining
            let chunk = cs.slice(st.pos, st.pos + take).join()
            st.out.push(note-box(
              ..split-2(chunk, no-start: no-start, no-end: no-end),
              o: st.first and open,
              c: last and close,
              probe: not st.probed,
            ))
            st.probed = true
            st.pos += take
            st.avail = info.len
            st.first = false
            if not last {
              st.out.push(linebreak(justify: true))
            }
          }
        }
        st.out.join()
        }
      }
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
/// **为什么逐字装盒子**：小字只有 `size`（默认 0.7em）厚，若直接 `text(size: 0.7em)`，
/// 整列只剩 0.7em 厚，列距会变（大字标题撑宽列间距是同一个毛病）。逐字包进
/// 「厚 = 正文字号、宽 = 字宽」的盒子，注就钉在 1em 的列里，小字在列内居中。
/// 代价：注文里的标点不参与内核的约物挤压（`。` `、` 按整格走），行内禁则也只在盒外生效。
///
/// - `body`：注文，`str`（推荐；标点按字面排）或 content（content 会被转成字符串）。
/// - `size`：注文字号（相对正文字号），默认 0.7em。
/// - `fill`：颜色，默认继承。
/// - `bracket`：首尾括弧，例如 `("〔", "〕")`；`none` 不加。括弧随注同样厚。
/// - `bracket-scale`：括弧字号倍数（相对注文字号），默认 1。
#let inline-note-line(
  body,
  size: 0.7em,
  fill: auto,
  bracket: none,
  bracket-scale: 1,
) = context {
  let thick = text.size
  let ink = if fill == auto { text.fill } else { fill }
  // content → str：逐字排要在字符串上切。
  let s = if type(body) == str {
    body
  } else if type(body) == content and body.has("text") {
    body.text
  } else {
    ""
  }
  let one(c, fs) = box(
    width: measure(text(size: fs, c)).width,
    height: thick,
    baseline: 50%,
    place(
      top + left,
      dx: 0pt,
      dy: (thick - fs) / 2,
      // 竖排里小字的字面框比字号矮，`dy` 只把 em 框往下推一半，视觉上仍在列中。
      text(size: fs, fill: ink, c),
    ),
  )
  let cells = s.clusters().map(c => one(c, size))
  let open = if type(bracket) == array { bracket.at(0) } else if bracket == none { none } else { bracket }
  let close = if type(bracket) == array { bracket.at(1) } else if bracket == none { none } else { bracket }
  if cells.len() == 0 { [] } else {
    let out = ()
    if open != none { out.push(one(open, size * bracket-scale)) }
    out += cells
    if close != none { out.push(one(close, size * bracket-scale)) }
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
#let title-inline(body, size: 1.3em, fill: auto) = context {
  let thick = text.size
  let ink = if fill == auto { text.fill } else { fill }
  let s = if type(body) == str {
    body
  } else if type(body) == content and body.has("text") {
    body.text
  } else {
    ""
  }
  let one(c) = box(
    width: measure(text(size: size, c)).width,
    height: thick,
    baseline: 50%,
    place(top + left, dx: 0pt, dy: (thick - size) / 2, text(size: size, fill: ink, c)),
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
// 标点位置校正
// ─────────────────────────────────────────────────────────────────────────────

/// 内部：把单个字符转成安全的正则（转义元字符）。
#let regex-quote(c) = {
  let special = "\\.+*?()[]{}^$|"
  if special.contains(c) { "\\" + c } else { c }
}

/// 标点位置校正：按字符把标点移到指定位置（竖排里主要是「点号居中」「引号贴角」）。
///
/// - `shifts`：字典，键是单个字符，值是 `(dx, dy)`，**单位是 em 的数字**（相对当前字号，
///   写 `(0.5, 0)` 而不是 `(0.5em, 0em)`）。坐标系是**转置空间**：`dx` 沿行向下，
///   `dy` 向页面左。
/// - `body`：作用域内剩余内容。
///
/// 实现：`show regex` + `box(width: measure(it).width, move(…))`。
///
/// - `move` 是**块级**元素（内核把 `move` / `scale` / `rotate` / `skew` 都包成 `BlockElem`），
///   直接写在行内会把后面的内容挤到下一列（实测 `あ。` 变成两列）。所以必须包进盒子，
///   盒宽显式写成标点的自然宽度。
/// - 代价：被包住的标点**不再参与内核的 CLReq 标点挤压**（行首 / 行末约物、连续约物）
///   与禁则——盒子在行内是「可断」的。要「挪字形但保留挤压」需要内核提供行内字形位移原语，
///   目前没有。
///
/// 注意：`show` 规则只作用于**同一个块内**后续的内容，所以这里用**一条**正则装全部标点
/// （旧实现「每个标点装一条」写在 `for` 循环里，规则不会外泄到循环外，等于没装）。
#let punct-shift(shifts, body) = {
  let keys = shifts.keys()
  if keys.len() == 0 {
    body
  } else {
    show regex(keys.map(regex-quote).join("|")): it => context {
      let d = shifts.at(it.text, default: none)
      if d == none {
        it
      } else {
        box(width: measure(it).width, move(dx: d.at(0) * 1em, dy: d.at(1) * 1em, it))
      }
    }
    body
  }
}
