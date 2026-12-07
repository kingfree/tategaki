//! 古籍（线装书）版式预设。
//!
//! 在 `tategaki` 的竖排内核之上，用**纯用户态**原语复刻线装书版式：
//!
//! - `guji-book`：竖排大字正文模板（版框、界行、版心、天头地脚、句读模式）
//! - 版心 / 版框各型：四周双边 / 单边 / 左右双边，白口 / 细黑口 / 大黑口，单鱼尾 / 双鱼尾，
//!   乌丝栏 / 朱丝栏 / 无界行
//! - `guji-shuer`（书耳）、`guji-paiji`（牌记）、`guji-tiqian`（题签）
//! - `guji-jiazhu` / `guji-jiazhu-xu`（夹注、跨列续注）
//! - `guji-judou`（句读）、`guji-quandian`（圈点）、`guji-meipi`（眉批）、`guji-pangpi`（旁批）
//! - `guji-jiaochou` 系列（校勘符号与校语）、`guji-taitou`（抬頭）
//! - `guji-kaeri` / `guji-okuri`（漢文訓讀的返り点 / 送り仮名）
//! - `guji-seal` / `guji-seal-at`（朱文 / 白文印）、`guji-xian`（侧线）、`guji-image`（书影）
//!
//! 几何模型（内核在转置坐标系里排版，页面层把整个区域顺时针转 90°）：
//! 正文区在页面上的宽 = `列数 × 行送 − (行送 − 字号)`（第 0 列贴右缘，最后一列的
//! 行间空隙落在左缘外），高 = `每列字数 × 字号`。版框、界行、版心都按这个模型
//! 画在**页面背景**里（背景是横排坐标系，原点 = 页面左上角），所以界行与实际列位
//! 严格对齐。
//!
//! **行内盒的写法（内核实测，见 `docs/wip/guji-full.md`）**：竖排文字行的厚度 = 1em 且
//! A = D = 0.5em；内核把行内盒的厚度方向**居中在行的基线上**，`baseline` 只影响行厚
//! （A / D），不影响盒子的位置。所以本预设里所有行内构件都写成
//! `box(width:, height: 1em, baseline: 50%, place(top + left, dx:, dy:, …))`
//! ——盒子与字面框完全重合、不撑厚行；比 1em 厚的内容（夹注的两小列、旁批…）用 `place` 定位。
//!
//! **不要用 `box(baseline: 50%, …)` 包 auto 高度的内容**（例如 `stack(dir: ttb, …)` 排的
//! 两小列）：盒高变成内容的厚度，A = D = 高度/2，行会被撑厚半格——旧的 `guji-jiazhu`
//! 就是这样把整行撑厚 0.5em、后面的列整体偏离界行（已重写）。`stack` 本身没问题：
//! `core.typ` 的 `inline-note` 用 `baseline: horizon` + `set par(leading: 0pt)`，实测不撑厚行。
//!
//! ```typst
//! #import "@preview/tategaki:0.1.0": guji-book, guji-jiazhu, guji-judou
//! #show: guji-book.with(chars-per-line: 20, lines: 8, title: [金剛經], volume: [卷一])
//! 如是我聞#guji-jiazhu[一時佛在舍衛國祇樹給孤獨園][與大比丘眾千二百五十人俱]一時佛在舍衛國。
//! ```

// 说明：`inline-note` 默认把两小列各自 `align(center + top, …)`，两列不等长时短列会**居中**；
// 古籍夹注要**齐头**（两小列同时起头），所以不可断的夹注在本地重排（见 `guji-jiazhu`）。
// `breakable: true` 时才转调 `inline-note(..., row-align: "start", breakable: true)`。
//
// 标点位置由内核按字形墨迹校正（缺 `vert` 时把点号挪到 em 盒右上角，`lang: zh` +
// `region: TW` 时居中），宏包不再做位移。
#import "../marks.typ": as-note, circle-rule, gong, quote-block, shuming-rule, xian-mark
#import "../source.typ": source-marks
#import "../core.typ": inline-note, in-heading, split-heading, line-box, title-text
#import "../core.typ": (
  papers,
  split-2,
  upright,
  side-line,
  inline-note,
  kinsoku-no-start,
  kinsoku-no-end,
  title-inline,
)

// ───────────────────────── 颜色 ─────────────────────────

/// 朱色默认值（朱砂红）。`guji-book(zhu:)` 可以整体改掉；批注、圈点、句读、校勘、
/// 侧线的 `color: auto` 都读它。
#let guji-zhu-default = rgb("#C8102E")

/// 印泥色预设（`guji-seal` / `guji-seal-at` 的 `color:` 可以直接给键名）。
///
/// - `zhusha` 朱砂（最常见）、`zhuhong` 朱红、`yinni` 印泥（偏暗）
/// - `nijin` 泥金、`qing` 青（蓝印）、`mo` 墨
#let guji-seal-inks = (
  zhusha: rgb("#C8102E"),
  zhuhong: rgb("#D8341F"),
  yinni: rgb("#B02A1E"),
  nijin: rgb("#B8860B"),
  qing: rgb("#1F3A93"),
  mo: black,
)

// ───────────────────────── 状态 ─────────────────────────

/// 版框**外缘**上边的页面 y 坐标（`guji-book` 写入，`guji-meipi` 读取）。
///
/// 写的是外粗框的外缘（含线宽），所以眉批的下缘落在外框线上方，不会压到框线。
#let guji-frame-top = state("guji-frame-top", none)

/// 版框**外缘**下边的页面 y 坐标（`guji-book` 写入，地脚批注读取）。
#let guji-frame-bottom = state("guji-frame-bottom", none)

/// 纸色（`guji-book` 写入，`guji-seal` 的白文用它做字色）。
#let guji-paper = state("guji-paper", white)

/// 朱色（`guji-book(zhu:)` 写入；`color: auto` 的批注类函数读取）。
#let guji-zhu = state("guji-zhu", none)

/// 版面几何（`guji-book` 写入 `guji-geometry` 的结果 + 页边距 + 版心位置）。
#let guji-geom = state("guji-geom", none)

/// 标点模式（`guji-book(punctuation:)` 写入）。
///
/// `guji-jiazhu` 在 `context` 里排夹注，`guji-book` 装的 `show regex` 规则挂不到那里的 text，
/// 所以夹注里的现代标点要由 `guji-jiazhu` 自己再转一次。
#let guji-punct-mode = state("guji-punct-mode", "none")

/// 夹注句读的样式（`guji-book` 写入：颜色 / 大小）。
#let guji-punct-judou = state("guji-punct-judou", (color: auto, size: 0.32em))

/// 待钤印章 / 页面装饰（书耳、题签）的登记标签。
///
/// `guji-seal-at` / `guji-shuer` / `guji-tiqian` 把要画的东西写成**带标签的 `metadata`**，
/// `guji-book` 的页面前景用 `query(<guji-seal>)` / `query(<guji-furniture>)` 取回来画。
///
/// **为什么不用 `state`**：`state` 只能读到「文档顺序上更早」的更新，而页面前景在排版里
/// 的位置由分页决定（正文被 `layout` 探针 / 分页切开时，登记点会落在前景之后）——实测
/// 正文作用域里**中途、卷末**登记的印前景一律读不到，只有登记在作用域开头（或前一个
/// 作用域里）才出印。`query` 是全文档 introspection，与顺序无关，所以改成 metadata + query。
///
/// 登记项的形状：
///
/// - `<guji-seal>`：`(page:, x:, y:, dx:, dy:, content:, kind:, size:, cols:, rows:, preset:, color:, text-color:)`
/// - `<guji-furniture>`：`(page:, kind: "shuer" | "tiqian", …)`，书耳带 `side / size / stroke / pad / fill / body`，
///   题签带 `x / y / body`

/// 读 `guji-book` 写入的几何。**只能在 `context` 里调用**；不在 `guji-book` 里会 panic。
#let guji-geom-now() = {
  let g = guji-geom.get()
  if g == none { panic("这个函数需要在 guji-book 里使用（它要读版面几何）") }
  g
}

/// 解析朱色：`auto` 时读 `guji-book` 写入的 `guji-zhu`，没有就退到 `red`。
/// **只能在 `context` 里调用**（`auto` 分支要读状态）。
#let guji-resolve-zhu(c) = {
  if c == auto {
    let z = guji-zhu.get()
    if z == none { red } else { z }
  } else {
    c
  }
}

/// 把 `guji-seal-inks` 的键名换成颜色；其它值原样返回。
#let guji-ink(c) = {
  if type(c) == str and guji-seal-inks.keys().contains(c) { guji-seal-inks.at(c) } else { c }
}

// ───────────────────────── 字体候选 ─────────────────────────

/// 古籍正文字体候选链：楷体优先，其次宋体／明体。
///
/// 竖排内核按「字体链里第一个存在的字体」选字，缺字时自动落到链上下一款，
/// 所以繁体缺字会由后面的明体补上。全字庫正楷體（TW-Kai）是最贴近刻本的书体，
/// 排在最前；没有就退到系统楷体（KaiTi / STKaiti），再退到明体。
#let guji-fonts = (
  "TW-Kai",
  "全字庫正楷體",
  "TW-Kai-98_1",
  "KaiTi",
  "楷体",
  "SimKai",
  "STKaiti",
  "华文楷体",
  "Kaiti SC",
  "Noto Serif CJK TC",
  "Source Han Serif TC",
  "Noto Serif TC",
  "PMingLiU",
  "MingLiU",
  "SimSun",
  "宋体",
  "Noto Serif CJK SC",
  "Source Han Serif SC",
  "Noto Serif SC",
)

/// 楷体链（刻本匠体 / 写刻本）：`guji-fonts` 的楷体部分。
#let guji-fonts-kai = (
  "TW-Kai",
  "全字庫正楷體",
  "TW-Kai-98_1",
  "KaiTi",
  "楷体",
  "SimKai",
  "STKaiti",
  "华文楷体",
  "Kaiti SC",
  "Noto Serif CJK TC",
  "PMingLiU",
  "SimSun",
)

/// 宋体 / 明体链（宋刻本以后的通行刻本字体）。
#let guji-fonts-song = (
  "Noto Serif CJK TC",
  "Source Han Serif TC",
  "Noto Serif TC",
  "PMingLiU",
  "MingLiU",
  "SimSun",
  "NSimSun",
  "宋体",
  "Noto Serif CJK SC",
  "Source Han Serif SC",
  "Noto Serif SC",
  "STSong",
)

/// 仿宋链（清刻本 / 影宋本常见）。
#let guji-fonts-fangsong = (
  "FangSong",
  "仿宋",
  "STFangsong",
  "华文仿宋",
  "Noto Serif CJK SC",
  "SimSun",
  "Noto Serif CJK TC",
)

// ───────────────────────── 几何 ─────────────────────────

/// 版面几何：由字号、行款、版心宽、纸张算出正文区、版框与页边距。
///
/// - `size`：正文字号（1zw）。
/// - `chars-per-line`：行款「每列字数」。
/// - `lines`：行款「每半叶列数」（不含版心）。
/// - `line-pitch`：行送，单位 zw（列距 = 行送 × 字号）。
/// - `banxin-width`：版心宽，单位 zw。
/// - `frame-pad`：版框上下留白。
/// - `frame-gap`：四周双边的内外线间距（单边时传 0）。
/// - `page`：`(宽, 高)`。
/// - `banxin` / `banxin-side`：有没有版心、版心在哪一侧（`"auto"` 奇偶页镜像到书口侧）。
///
/// 返回一个字典：`w` / `h` 是正文区（流式区域）的宽高；`pitch` / `lead` 是列距与
/// 行间空隙；`bw` 是版心宽；`margin` 是算好的页边距（版框居中，天头大于地脚）。
#let guji-geometry(
  size: 12pt,
  chars-per-line: 20,
  lines: 8,
  line-pitch: 1.8,
  banxin-width: 1.5,
  frame-pad: 0pt,
  frame-gap: 1.5pt,
  page: (148mm, 210mm),
  banxin: true,
  banxin-side: "auto",
) = {
  let (pw, ph) = page
  let pitch = line-pitch * size
  let lead = pitch - size
  let w = lines * pitch - lead // 正文区宽（页面 x 方向）
  let h = chars-per-line * size // 正文区高（页面 y 方向）
  let bw = if banxin { banxin-width * size } else { 0pt }
  let gap = frame-gap
  let frame-w = lines * pitch + bw + 2 * gap
  let frame-h = h + 2 * frame-pad + 2 * gap
  let rest-h = calc.max(0pt, pw - frame-w)
  let rest-v = calc.max(0pt, ph - frame-h)
  // 版框（含版心）水平居中：订口只留版框边，书口侧还要让出版心。
  let inside = rest-h / 2 + lead / 2 + gap
  let outside = rest-h / 2 + bw + lead / 2 + gap
  // 天头大于地脚（古书天头约占余幅的六成）。
  let top = rest-v * 0.62 + frame-pad + gap
  let bottom = rest-v * 0.38 + frame-pad + gap
  (
    pw: pw,
    ph: ph,
    size: size,
    pitch: pitch,
    lead: lead,
    w: w,
    h: h,
    bw: bw,
    pad: frame-pad,
    gap: gap,
    frame-w: frame-w,
    frame-h: frame-h,
    banxin: banxin,
    banxin-side: banxin-side,
    margin: (top: top, bottom: bottom, inside: inside, outside: outside),
  )
}

/// 当前页的版框内缘、正文区与列格（页面坐标，原点 = 页面左上角）。
///
/// **只能在 `context` 里调用**（要读页码）。
///
/// - `g`：`guji-geometry` 的结果。
/// - `margin` / `banxin` / `banxin-side`：`auto` 时取 `g` 里的值。
///
/// 返回：`(odd:, ml:, mr:, side:, n:, xr:, xl:, bw:, fx0:, fx1:, fy0:, fy1:, text-right:, text-left:)`。
/// `xr` 是第 0 列的右格线、`xl` 是最后一列的左格线；`fx0` / `fx1` 是版框内缘的左右边；
/// `fy0` / `fy1` 是版框内缘的上下边。
#let guji-frame-now(g, margin: auto, banxin: auto, banxin-side: auto) = {
  let m = if margin == auto { g.margin } else { margin }
  let has-bx = if banxin == auto { g.banxin } else { banxin }
  let bs = if banxin-side == auto { g.banxin-side } else { banxin-side }
  let p = counter(page).get().first()
  let odd = calc.odd(p)
  // 右綴じ：奇数页订口在右、书口在左；偶数页相反（与 typst 的 binding: right 一致）。
  let ml = if odd { m.outside } else { m.inside }
  let mr = if odd { m.inside } else { m.outside }
  let side = if bs == "auto" {
    if odd { "left" } else { "right" }
  } else {
    bs
  }
  let n = int(calc.round((g.w + g.lead) / g.pitch))
  let bw = if has-bx { g.bw } else { 0pt }
  let xr = ml + g.w + g.lead / 2 // 第 0 列的右格线
  let xl = xr - n * g.pitch // 最后一列的左格线
  let fx0 = if side == "left" { xl - bw } else { xl }
  let fx1 = if side == "left" { xr } else { xr + bw }
  let fy0 = m.top - g.pad
  let fy1 = m.top + g.h + g.pad
  (
    odd: odd,
    ml: ml,
    mr: mr,
    side: side,
    n: n,
    xr: xr,
    xl: xl,
    bw: bw,
    fx0: fx0,
    fx1: fx1,
    fy0: fy0,
    fy1: fy1,
    text-right: ml + g.w,
    text-left: ml,
    text-top: m.top,
    text-bottom: m.top + g.h,
  )
}

// ───────────────────────── 行内盒与通用小工具 ─────────────────────────

/// 行间标记到字面框的间距（着重圈、旁点、乙、插入号、侧线都用它）。
///
/// 行间宽度 = `行送 − 字号`（默认 0.8em），界行线在行间的**正中**；标记贴着字面框放，
/// 占的是「字与界行线之间」的半格（默认 0.4em）。标记比半格宽时会压到界行线上——
/// 刻本里「有旁批的评点本一般会取消栏线」，所以带旁批 / 訓点 / 插入小字的页面
/// 建议 `jiehang: none` 或加大 `line-pitch`。
#let guji-mark-gap = 0.08em

/// 竖排行内盒：固定 1em 厚、`baseline: 50%`，内容用 `place` 定位。
///
/// 这是本预设里**所有**行内构件（夹注、句读、圈点、眉批、旁批、校勘符号、訓点、侧线）的
/// 统一底座：盒子与正文字面框完全重合（不撑厚行、不改变列位），内容可以任意厚、
/// 可以摆到盒子外面（行间、天头）。
///
/// 坐标系是**转置空间**：`place(top + left, dx, dy, …)` 的原点 = 盒子的沿行起点
/// （页面上方）与页面右缘的交点；`dx > 0` 向页面**下**（行尾），`dy > 0` 向页面**左**
/// （`dy < 0` 出台到右侧行间）。
///
/// - `width`：盒子沿行方向占的长度（标记类传 `0pt`）。
/// - `dx` / `dy`：内容的偏移。
/// - `body`：内容。
#let guji-cell(width: 0pt, dx: 0pt, dy: 0pt, body) = box(
  width: width,
  height: 1em,
  baseline: 50%,
  place(top + left, dx: dx, dy: dy, body),
)

/// 把长度换成**绝对长度**：相对部分（`em`）按当前字号解析，绝对部分原样保留。
/// 非长度值原样返回。**只能在 `context` 里调用**（要读 `text.size`）。
///
/// 例：`0.5em` → `0.5 × text.size`；`0.5em + 2pt` → `2pt + 0.5 × text.size`；`6pt` → `6pt`。
#let guji-abs(l) = {
  if type(l) == length { l.abs + l.em * text.size } else { l }
}

/// 汉数字：123 → 一百二十三（0 → 〇）。用于版心卷次、页码。
///
/// 支持 0–9999。10–19 的十位「一」省略（卷十、卷十一，不写「卷一十」）；中间只缺一位时
/// 零省略（105 → 一百五、2024 → 二千二十四），连缺两位以上时保留一个〇（1005 → 一千〇五）。
/// `formal: true` 用大写（壹贰叁…）。
#let guji-hansu(n, formal: false) = {
  let d = if formal { ("零", "壹", "贰", "叁", "肆", "伍", "陆", "柒", "捌", "玖") } else {
    ("〇", "一", "二", "三", "四", "五", "六", "七", "八", "九")
  }
  let u = if formal { ("", "拾", "佰", "仟") } else { ("", "十", "百", "千") }
  let n = int(n)
  if n < 0 {
    "负" + guji-hansu(-n, formal: formal)
  } else if n < 10 {
    d.at(n)
  } else if n < 10000 {
    let s = ""
    let digits = ()
    let m = n
    while m > 0 {
      digits.push(calc.rem(m, 10))
      m = int(calc.floor(m / 10))
    }
    // digits 是从个位起的
    let out = ()
    let zero-run = 0
    for i in range(digits.len() - 1, -1, step: -1) {
      let v = digits.at(i)
      if v == 0 {
        zero-run += 1
      } else {
        if zero-run > 0 and out.len() > 0 {
          // 中间的零：只缺一位时省略（105 → 一百五、2024 → 二千二十四）；
          // 连缺两位以上时保留一个〇（1005 → 一千〇五），否则会与 1500 混淆。
          if zero-run > 1 { out.push(d.at(0)) }
        }
        zero-run = 0
        // 10–19 的十位「一」省略（卷十、卷十一，不写「卷一十」）。
        if not (i == 1 and v == 1 and digits.len() == 2) { out.push(d.at(v)) }
        if i > 0 { out.push(u.at(i)) }
      }
    }
    out.join()
  } else {
    str(n)
  }
}

/// 在（横排的）页面背景里画一小段竖排文字。
///
/// 背景/前景是横排坐标系；内核会把书写模式不同的片段在各自的坐标系里排版再转回来，
/// 所以这里只需要切到竖排。
#let guji-vtext(body, size: 1em, fill: black) = text(
  writing-mode: "vertical-rl",
  size: size,
  fill: fill,
  body,
)

/// content → str：字符串原样；单个 `text` 元素的 content（`[…]`）取 `.text`；其它返回 `none`。
///
/// 逐字处理的函数（圈点、侧线、校勘符号、跨列续注）用它把 `#f[文字]` 变成字符串；
/// 给了带格式的 content（`[甲#emph[乙]丙]`）时返回 `none`，调用方按「整段」处理。
#let guji-as-str(c) = {
  if type(c) == str { c } else if type(c) == content and c.has("text") { c.text } else { none }
}

/// 把 content 拆成「字组」数组：每组 = 一个字（或一个不可拆的行内元素）+ 跟在它后面的
/// **零宽附件**（`box(width: 0pt, …)` 一类，句读圈、着重号…）。
///
/// - `text` 元素按 cluster 拆开（`[甲乙]` → `("甲",)`、`("乙",)`）；
/// - 序列（`[甲#emph[乙]丙]`）递归展开；
/// - 其它元素（`emph`、带样式的 `text(fill: …)[…]`…）各自算一个**不可拆**的组；
/// - 显式写了 `width: 0pt` 的元素算**附件**，并进前一组（没有前一组时自成一组），
///   所以句读圈不占字数、也不会被切到另一列去。
///
/// 夹注 / 跨列续注要按字数切块，而夹注里常带句读圈一类行内标记——只靠 `guji-as-str`
/// （带标记就返回 `none`）会让整条注退化成不可断的整块，所以用字组来切。
///
/// 注意 typst 的 `content.fields()`：标记文本是 `text` 字段、序列是 `children` 字段、
/// 带样式的 `text(…)` 是 `child` + `styles`（没有 `text`），所以最后一种整体保留。
#let guji-atoms(c) = {
  let flat = if type(c) == str {
    c.clusters()
  } else if type(c) == content {
    if c.has("text") {
      c.text.clusters()
    } else if c.has("children") {
      c.children.map(guji-atoms).flatten()
    } else {
      (c,)
    }
  } else {
    (c,)
  }
  let groups = ()
  for a in flat {
    // 零宽附件：显式 `width: 0pt` 的盒子（句读圈、着重号…）与 WORD JOINER
    // （`judou` 用来禁止「字｜圈」之间断行，U+2060 自己单独成簇）。都不占字数。
    let att = (type(a) == content and a.fields().at("width", default: auto) == 0pt) or (type(a) == str and a == "\u{2060}")
    if att and groups.len() > 0 {
      let g = groups.pop()
      g.push(a)
      groups.push(g)
    } else {
      groups.push((a,))
    }
  }
  groups
}

/// 取字组数组的 `[a, b)` 一段拼回 content（`b` 省略 = 到末尾）。空段返回 `[]`——typst 的
/// `array.join()` 对空数组返回 `none`，直接用会报 `type none has no method …`。
#let guji-atoms-join(atoms, a: 0, b: none) = {
  let n = atoms.len()
  let end = if b == none { n } else { calc.min(b, n) }
  let part = if a >= end { () } else { atoms.slice(a, end).flatten() }
  if part.len() == 0 { [] } else { part.join() }
}

/// 把 `n` 个字符按禁则拆成 `cols` 列（夹注 / 牌记用）。返回字符串数组。
#let guji-split-n(s, cols: 2) = {
  let cs = s.clusters()
  let n = cs.len()
  if cols <= 1 or n == 0 {
    (s,)
  } else {
    let per = int(calc.ceil(n / cols))
    let out = ()
    for i in range(cols) {
      let a = i * per
      let b = calc.min(n, a + per)
      if a < n { out.push(cs.slice(a, b).join()) }
    }
    out
  }
}

// ───────────────────────── 版心部件 ─────────────────────────

/// 鱼尾：版心里的分界图形（一块黑，缺口处像鱼尾）。
///
/// - `w` / `h`：宽高。
/// - `notch`：`"bottom"` 缺口在下（上鱼尾），`"top"` 缺口在上（下鱼尾）。
/// - `depth` / `span`：缺口深（占高比例）与缺口底宽（占宽比例）。
#let guji-yuwei(w, h, notch: "bottom", depth: 0.5, span: 0.62) = {
  let nw = w * span
  let nd = h * depth
  let x0 = (w - nw) / 2
  let x1 = (w + nw) / 2
  if notch == "top" {
    polygon(
      fill: black,
      (0pt, 0pt),
      (x0, 0pt),
      (w / 2, nd),
      (x1, 0pt),
      (w, 0pt),
      (w, h),
      (0pt, h),
    )
  } else {
    polygon(
      fill: black,
      (0pt, 0pt),
      (w, 0pt),
      (w, h),
      (x1, h),
      (w / 2, h - nd),
      (x0, h),
      (0pt, h),
    )
  }
}

/// 版心各部件的定位（背景与前景共用，见 `guji-banxin`）。
///
/// 返回 `(名称, dx, dy, 内容)` 的数组，按绘制顺序。**只能在 `context` 里调用**（要 `measure`）。
///
/// - `x` / `y` / `w` / `h`：版心列的左上角与宽高（页面坐标）。
/// - `title` / `volume` / `pianming` / `page-number`：书名、卷次（章节）、篇名、页码。
/// - `layout`：中段的排法。
///   - `"single"`（默认）：一列到底——书名居上，卷次、篇名接在后面，页码贴下缘。
///   - `"upper"`：书名移到**上鱼尾之上**的空白段，鱼尾以下排卷次、篇名、页码（白口专用；
///     黑口或上段放不下书名时自动退回 `"single"`）。
///   - `"lower"`：**两个鱼尾之间**放书名，下鱼尾以下放卷次、篇名、页码（要 `yuwei: "double"`
///     且白口；否则退回 `"single"`）。
///   - `"split"`：鱼尾以下对半——上半放书名，下半放卷次、篇名、页码。
///   - `"columns"`：并排两小列——右小列书名，左小列卷次、篇名、页码（版心宽要自己加宽，
///     见 `guji-book` 的 `banxin-width`）。
/// - `band-ratio`：`"split"` 时书名那一段占中段的比例（默认 0.5）。
///
/// 名称：`"xiangbi"`（象鼻）、`"yuwei"`（鱼尾）、`"title"`、`"volume"`、`"pianming"`、
/// `"page-number"`。背景画静态部件、前景画随页变化的部件（卷次 / 篇名），两边共用这份定位，
/// 所以不会错开。
#let guji-banxin-plan(
  x: 0pt,
  y: 0pt,
  w: 1em,
  h: 10em,
  title: none,
  volume: none,
  pianming: none,
  page-number: none,
  layout: "single",
  band-ratio: 0.5,
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
  unit: 1em,
) = {
  // 尺寸参数可以是相对长度（em）：先按当前字号解析成绝对长度，比较 / 定位才不出错
  // （`guji-page-bg` 与前景传进来的已经是绝对长度，这里对它们是恒等变换）。
  let yh-abs = guji-abs(yuwei-height)
  let ts = guji-abs(title-size)
  let ss = guji-abs(small-size)
  let u = guji-abs(unit)
  let double = yuwei == "double"
  let yh = calc.min(yh-abs, h * 0.2)
  let y-a = y + upper-ratio * h // 上段下缘 = 上鱼尾下缘
  let y-b = y + (upper-ratio + middle-ratio) * h // 中段下缘 = 下鱼尾上缘
  let y-a-top = y-a - yh // 上鱼尾上缘
  let xw = w * xiangbi-width
  let xb = x + (w - xw) / 2
  let mid-top = y-a
  let mid-bottom = if double { y-b } else { y + h }
  let items = ()

  // 象鼻（上）：上栏到上鱼尾之间的一道黑线。
  if xiangbi and y-a-top > y {
    items.push(("xiangbi", xb, y, rect(width: xw, height: y-a-top - y, fill: black)))
  }
  // 上鱼尾：缺口朝下。
  if yuwei != none {
    items.push(("yuwei", x, y-a-top, guji-yuwei(w, yh, notch: "bottom")))
  }

  // 书名（竖排）与其沿行长度。
  let t = if title != none { guji-vtext(title, size: ts) } else { none }
  let t-h = if t != none { measure(t).height } else { 0pt }
  // 中段：按版式分段 / 分列。黑口时上段被象鼻占满、上段放不下书名时，`"upper"` 退回 `"single"`；
  // `"lower"` 要两个鱼尾 + 白口（下鱼尾以下放卷次 / 篇名 / 页码），否则同样退回 `"single"`。
  let lay = if layout == "upper" and (xiangbi or y-a-top - y < t-h) {
    "single"
  } else if layout == "lower" and (xiangbi or not double) {
    "single"
  } else {
    layout
  }
  let mid-mid = mid-top + band-ratio * (mid-bottom - mid-top)
  // 书名一列 `(t-cx, t-cw)`，卷次 / 篇名 / 页码一列 `(r-cx, r-cw)`；`"columns"` 时各占半宽。
  let (t-cx, t-cw, r-cx, r-cw) = if lay == "columns" {
    (x + w / 2, w / 2, x, w / 2)
  } else {
    (x, w, x, w)
  }
  // 书名：不上夹紧（与旧行为一致），位置由版式决定。
  if t != none {
    let ty = if lay == "upper" {
      y + (y-a-top - y - t-h) / 2 // 上鱼尾之上的空白段里居中
    } else if lay == "lower" {
      mid-top + (y-b - mid-top - t-h) / 2 // 两个鱼尾之间居中
    } else if lay == "split" {
      mid-top + (mid-mid - mid-top - t-h) / 2 // 中段上半里居中
    } else {
      mid-top + 0.15 * u
    }
    items.push(("title", t-cx + (t-cw - ts) / 2, ty, t))
  }
  // 卷次、篇名：从 `r-top` 起依次往下（每项不越过中段下缘）；页码贴中段下缘。
  let r-top = if lay == "split" {
    mid-mid + 0.3 * u
  } else if lay == "lower" {
    y-b + yh + 0.3 * u // 下鱼尾下缘起
  } else if lay == "upper" or lay == "columns" {
    // 书名不占这一列（`"upper"` 在上段、`"columns"` 在右小列）：卷次从中段上缘起。
    mid-top + 0.3 * u
  } else if t != none {
    mid-top + 0.15 * u + t-h + 0.5 * u
  } else {
    mid-top + 0.3 * u
  }
  // 卷次 / 篇名 / 页码这一块的下缘：`"lower"` 一直到版心下缘，其余到中段下缘。
  let r-bottom = if lay == "lower" { y + h } else { mid-bottom }
  let cur = r-top
  if volume != none {
    let v = guji-vtext(volume, size: ss)
    let vh = measure(v).height
    let vy = calc.min(cur, r-bottom - vh - 0.2 * u)
    items.push(("volume", r-cx + (r-cw - ss) / 2, vy, v))
    cur = vy + vh + 0.5 * u
  }
  if pianming != none {
    let p = guji-vtext(pianming, size: ss)
    let ph = measure(p).height
    let py = calc.min(cur, r-bottom - ph - 0.2 * u)
    items.push(("pianming", r-cx + (r-cw - ss) / 2, py, p))
  }
  if page-number != none {
    let pn = guji-vtext(page-number, size: ss)
    let pnh = measure(pn).height
    items.push(("page-number", r-cx + (r-cw - ss) / 2, r-bottom - pnh - 0.25 * u, pn))
  }

  // 下鱼尾：缺口朝上；象鼻（下）：下鱼尾到下栏之间。
  if double {
    items.push(("yuwei", x, y-b, guji-yuwei(w, yh, notch: "top")))
    if xiangbi and y + h > y-b + yh {
      items.push(("xiangbi", xb, y-b + yh, rect(width: xw, height: y + h - (y-b + yh), fill: black)))
    }
  } else if xiangbi and y + h > y-b {
    items.push(("xiangbi", xb, y-b, rect(width: xw, height: y + h - y-b, fill: black)))
  }
  items
}

/// 当前页生效的**某一级**标题文字（`1` = 卷题 / 章节，`2` = 篇题）；没有则返回 `""`。
///
/// 只认同一层级：`current-heading(level:)` 会退到更浅的层级，用在版心里会把卷题当成篇名。
/// **只能在 `context` 里调用**；在**页面前景**里调用能读到本页的标题（前景排在正文之后），
/// 所以版心的卷次 / 篇名可以按页取当前值——背景在正文之前排版，读不到。
#let guji-heading-at(level) = {
  let hits = query(selector(heading).before(here()))
  let out = ""
  for h in hits {
    if h.at("depth", default: 1) == level { out = title-text(h.at("body")) }
  }
  out
}

/// 版心：书口侧的一列，含象鼻、鱼尾、书名、卷次、篇名、页码。
///
/// - `x` / `y`：版心列的左上角（页面坐标）。
/// - `w` / `h`：版心列的宽高。
/// - `title` / `volume` / `pianming`：书名、卷次（章节）与篇名（竖排小字）。
/// - `page-number`：页码内容（已经格式化好的字符串或内容）。
/// - `layout` / `band-ratio`：中段排法与 `"split"` 的分段比例（见 `guji-banxin-plan`）。
/// - `xiangbi` / `xiangbi-width`：象鼻（黑口）与它的宽度（占版心宽的比例）。
///   白口传 `xiangbi: false`；细黑口 `0.22`；大黑口 `0.7`。
/// - `yuwei`：`"single"`（或 `"upper"`）单鱼尾、`"double"` 双鱼尾、`none` 无鱼尾。
/// - `yuwei-height`：鱼尾高。
/// - `upper-ratio` / `middle-ratio`：版心上比 / 中比（占版心高的比例）。
/// - `title-size` / `small-size`：书名与卷次、篇名、页码的字号。
/// - `parts`：`none`（默认）全画；给名称数组时只画这些部件（背景画静态的、前景画随页变化的）。
#let guji-banxin(
  x: 0pt,
  y: 0pt,
  w: 1em,
  h: 10em,
  title: none,
  volume: none,
  pianming: none,
  page-number: none,
  layout: "single",
  band-ratio: 0.5,
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
  unit: 1em,
  parts: none,
) = {
  let items = guji-banxin-plan(
    x: x,
    y: y,
    w: w,
    h: h,
    title: title,
    volume: volume,
    pianming: pianming,
    page-number: page-number,
    layout: layout,
    band-ratio: band-ratio,
    xiangbi: xiangbi,
    xiangbi-width: xiangbi-width,
    yuwei: yuwei,
    yuwei-height: yuwei-height,
    upper-ratio: upper-ratio,
    middle-ratio: middle-ratio,
    title-size: title-size,
    small-size: small-size,
    unit: unit,
  )
  let keep = if parts == none { items } else { items.filter(it => parts.contains(it.at(0))) }
  let out = keep.map(it => place(alignment.top + alignment.left, dx: it.at(1), dy: it.at(2), it.at(3)))
  if out.len() == 0 { [] } else { out.join() }
}

/// 书耳的盒子（横排坐标系，直接 `place` 到页面前景）。
///
/// 竖排小字 + 边框，宽 = `width`（`auto` 时 1.5 倍字号 + 两侧留白），
/// 高 = 文字长度 + 上下留白。**只能在 `context` 里调用**（要 `measure`）。
/// `size` / `pad` / `stroke` 请传**绝对长度**（前景里的 `em` 不是正文字号）。
#let guji-shuer-face(body, size: 6pt, stroke: 0.4pt, pad: 1.5pt, fill: black, width: auto) = {
  let t = guji-vtext(body, size: size, fill: fill)
  let w = if width == auto { size * 1.5 + 2 * pad } else { width }
  let len = measure(t).height
  box(width: w, height: len + 2 * pad, stroke: stroke + fill, inset: pad, align(center + horizon, t))
}

/// 在页面前景里按版框几何画一个书耳。
///
/// - `f`：`guji-frame-now` 的结果。
/// - `g`：`guji-geometry` 的结果（取 `gap`）。
/// - `side`：`"left"` / `"right"`——书耳贴版框的哪一侧上角。
#let guji-shuer-at(f, g, body, side: "right", size: 6pt, stroke: 0.4pt, pad: 1.5pt, fill: black, width: auto) = {
  let face = guji-shuer-face(body, size: size, stroke: stroke, pad: pad, fill: fill, width: width)
  let w = measure(face).width
  let h = measure(face).height
  let x = if side == "left" { f.fx0 - g.gap } else { f.fx1 + g.gap - w }
  let y = f.fy0 - g.gap - h
  place(top + left, dx: x, dy: y, face)
}

// ───────────────────────── 页面背景 ─────────────────────────

/// 页面背景：版框（四周双边／单边／左右双边）、界行（乌丝栏／朱丝栏）、版心。
///
/// 全部用 `place` 画在铺满整页的 `block` 里，坐标系 = 页面坐标（左上角为原点）。
/// 位置按行送从版心右缘向左推：`x_k = 正文区右缘 + 行间空隙/2 − k × 行送`，
/// 与内核实际排出的列位逐列对齐（格心 = 列心，见 `guji-frame-now`）。
///
/// - `g`：`guji-geometry` 的结果。
/// - `margin`：实际使用的页边距 `(top:, bottom:, inside:, outside:)`；`none` 时取 `g.margin`。
/// - `frame`：`"double"` 四周双边、`"single"` 单边、`"left-right"` 左右双边、`none` 不画。
/// - `rules` / `rule-stroke` / `rule-color`：界行开关、线型、颜色（红 = 朱丝栏）。
/// - `banxin` / `banxin-side`：版心开关与位置（`"auto"` 奇偶页镜像到书口侧）。
/// - 其余参数透传给 `guji-banxin`。
///
/// 书耳、题签、印章画在**页面前景**（`guji-book` 里），不在这里：背景在正文之前
/// 排版，读不到正文里登记的状态。
#let guji-page-bg(
  g,
  margin: none,
  frame: "double",
  frame-stroke: 1pt,
  frame-inner-stroke: 0.4pt,
  rules: true,
  rule-stroke: 0.4pt,
  rule-color: black,
  banxin: true,
  banxin-side: "auto",
  banxin-layout: "single",
  banxin-band-ratio: 0.5,
  title: none,
  volume: none,
  pianming: none,
  page-numbering: "一",
  page-offset: 0,
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
) = context {
  let m = if margin == none { g.margin } else { margin }
  let f = guji-frame-now(g, margin: m, banxin: banxin, banxin-side: banxin-side)
  let gap = g.gap
  let pitch = g.pitch

  block(width: 100%, height: 100%, {
    // 版框。
    if frame != none {
      let outer = frame-stroke + black
      let fw = f.fx1 - f.fx0 + 2 * gap
      let fh = f.fy1 - f.fy0 + 2 * gap
      if frame == "single" {
        // 单边：一条线（几何里 gap = 0，所以与内缘重合）。
        place(top + left, dx: f.fx0 - gap, dy: f.fy0 - gap, rect(width: fw, height: fh, stroke: outer))
      } else if frame == "left-right" {
        // 左右双边：外框一圈 + 左右各一条内线（上下是单线）。
        place(top + left, dx: f.fx0 - gap, dy: f.fy0 - gap, rect(width: fw, height: fh, stroke: outer))
        place(top + left, dx: f.fx0, dy: f.fy0 - gap, line(angle: 90deg, length: fh, stroke: frame-inner-stroke + black))
        place(top + left, dx: f.fx1, dy: f.fy0 - gap, line(angle: 90deg, length: fh, stroke: frame-inner-stroke + black))
      } else {
        // 四周双边：外粗内细。
        place(top + left, dx: f.fx0 - gap, dy: f.fy0 - gap, rect(width: fw, height: fh, stroke: outer))
        place(top + left, dx: f.fx0, dy: f.fy0, rect(width: f.fx1 - f.fx0, height: f.fy1 - f.fy0, stroke: frame-inner-stroke + black))
      }
    }
    // 界行：列与列之间的细竖线（含正文区两条边线）。
    // 左右双边时上下是外框单线，界行要接到外框上。
    if rules {
      let ry0 = if frame == "left-right" { f.fy0 - gap } else { f.fy0 }
      let ry1 = if frame == "left-right" { f.fy1 + gap } else { f.fy1 }
      for k in range(0, f.n + 1) {
        place(
          top + left,
          dx: f.xr - k * pitch,
          dy: ry0,
          line(angle: 90deg, length: ry1 - ry0, stroke: rule-stroke + rule-color),
        )
      }
    }
    // 版心：书口侧一列。
    if banxin {
      let bx = if f.side == "left" { f.xl - f.bw } else { f.xr }
      // 背景里的 `em` 是页面默认字号；版心的尺寸参数要按正文字号解析。
      let em-abs = l => l / 1em * g.size
      guji-banxin(
        x: bx,
        y: f.fy0,
        w: f.bw,
        h: f.fy1 - f.fy0,
        title: title,
        volume: volume,
        pianming: pianming,
        layout: banxin-layout,
        band-ratio: banxin-band-ratio,
        page-number: {
          // 正文页码可以从「一」起而不动 `counter(page)`：计数器一改，奇偶页的
          // 版心侧 / 订口侧就跟着翻，版框和正文会错位（实测正文压到版心上）。
          // 只改**显示**的数：显示值 = 页码 − page-offset，≤0 时不显示。
          let p = counter(page).get().first()
          // `auto`：前置页结束处有 `front-end` 标记，正文页码从 1 起。
          let off = if page-offset == auto {
            let hits = query(<tategaki-front-end>)
            if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
          } else {
            page-offset
          }
          if off == 0 {
            counter(page).display(page-numbering)
          } else if p <= off {
            none
          } else {
            numbering(page-numbering, p - off)
          }
        },
        xiangbi: xiangbi,
        xiangbi-width: xiangbi-width,
        yuwei: yuwei,
        yuwei-height: em-abs(yuwei-height),
        upper-ratio: upper-ratio,
        middle-ratio: middle-ratio,
        title-size: em-abs(title-size),
        small-size: em-abs(small-size),
        unit: g.size,
      )
    }
  })
}

// ───────────────────────── 句读 ─────────────────────────

/// 白文 / 句读模式下变成零宽（句读号）或被丢掉的标点。夹注切段时它们**不占格**：
/// `inline-note` 用它判断「末段是不是整段零宽」——那种末段单排出来就是一个悬在空列里的圈点，
/// 要并回上一段。`punctuation: "modern"`（标点保留整格）时不要用它。
#let guji-punct-chars = (
  "。",
  "，",
  "、",
  "；",
  "：",
  "？",
  "！",
  "「",
  "」",
  "『",
  "』",
  "《",
  "》",
  "〈",
  "〉",
  "（",
  "）",
  "【",
  "】",
  "〔",
  "〕",
  "〖",
  "〗",
  "﹁",
  "﹂",
  "﹃",
  "﹄",
  "︽",
  "︾",
  "︵",
  "︶",
  "︻",
  "︼",
  "“",
  "”",
  "‘",
  "’",
  "—",
  "…",
  "·",
)

/// 句读标记：一个小圈（句）或一个小点（读），零宽，落在上一字的右下。
///
/// 竖排里「上一字的右下」在转置坐标系里是：沿行**往上** 1/6 em（回到上一格的底部，整个圈留在
/// 上一格内，**不盖住下一个字**），跨行方向从列的**右格线**往左 1/6 em（还在本格内，不挤进栏间）。
/// 圈心落在上一格底边上方 1/6 em、列右格线内侧 1/6 em，正是刻本句读的位置。
///
/// 盒宽为 0，所以不占整格，也不影响列内的字数；顶层就是零宽盒，`guji-atoms` 认得它是
/// **附件**（夹注切块时不占字数、跟着前一个字走）。
///
/// - `kind`：`"circle"` 句号（小圈）／`"dot"` 读号（小点）。
/// - `size`：圈的外径（默认 0.32em）；读号的半径是它的 0.34 倍。
/// - `color` / `stroke`：颜色与圈线粗。`color: auto` 时读 `guji-book` 的朱色。
#let guji-judou-mark(
  kind: "circle",
  size: 0.32em,
  color: auto,
  stroke: 0.045em,
  cell: 9,
  box: "inner",
  shift: -1,
) = context {
  let c = guji-resolve-zhu(color)
  let g = guji-geom.get()
  // 夹注里两小列紧挨着、没有行间空白：按九宫定位放在格内。
  let in-note = g != none and text.size < g.size * 0.9
  let lead = if g == none { 0.64em } else { g.lead }
  // 标记的**外径**（圈含线粗；读号的实际外径是 `size × 0.68`）。正文里封顶到行间空白装得下的
  // 宽度——圈带线粗比行间（行送的一半）略宽，不封顶就会压到字。
  let m0 = guji-abs(if kind == "dot" { size * 0.68 } else { size + stroke })
  let m = if in-note { m0 } else { calc.min(m0, guji-abs(lead / 2 - 0.4pt)) }
  let mark = if kind == "dot" {
    circle(radius: m / 2, fill: c)
  } else {
    circle(radius: m / 2 - guji-abs(stroke) / 2, stroke: stroke + c)
  }
  if in-note {
    gong(mark, cell: cell, box: box, size: m, shift: shift)
  } else {
    // 正文：标记放在**字面框右侧的行间空白里**（居中），不压字；底缘贴在上一格底边上方 0.1pt，
    // 行尾的句读不会掉到栏外。
    gong(mark, cell: cell, box: box, size: m, dx: -(m + 0.1pt), dy: -((lead / 2 - m) / 2 + m))
  }
}

/// 句读：把现代标点换成传统句读号（句＝小圈，读＝小点），落在上一字右下，不占整格。
///
/// 可以直接包住一段文字，也可以当 show 规则用：
///
/// ```typst
/// #guji-judou[如是我聞。一時，佛在舍衛國。]
/// #show: guji-judou.with(color: black)
/// ```
///
/// - `body`：要处理的正文。
/// - `color`：句读颜色，默认 `auto`（读 `guji-book` 的朱色，没有就是 `red`）。
/// - `size`：标记大小。
/// - `drop`：成对标点（引号、书名号、括号）在句读模式下丢弃（传统句读不用引号）。
///
/// 注意：`show` 规则只作用于**同一个块内**后续的内容，所以用**一条**正则装全部标点、
/// 配方里按字符分派（旧实现把「丢弃成对标点」那条规则装在 `if drop { … }` 里，规则不会外泄）。
#let guji-judou(body, color: auto, size: 0.32em, drop: true) = {
  // 句读号必须**贴着上一个字**：typst 在「文字 ↔ 零宽盒」之间也允许断行，不粘的话
  // 句读圈会被甩到下一列的列首（刻本里句读绝不能出现在行首）。`U+2060`（WORD JOINER）
  // 零宽且禁止在此处断行，正好当胶水。
  let glue = "\u{2060}"
  show regex("[。，、；：？！「」『』《》〈〉（）【】﹁﹂﹃﹄︽︾︵︶︻︼“”‘’—…·]"): it => {
    let c = it.text
    if "。？！".contains(c) {
      glue + guji-judou-mark(kind: "circle", size: size, color: color)
    } else if "，、；：".contains(c) {
      glue + guji-judou-mark(kind: "dot", size: size, color: color)
    } else if drop {
      none
    } else {
      it
    }
  }
  body
}

// ───────────────────────── 夹注 ─────────────────────────

/// 夹注：行内双行小注（两小列各 1/2 字号，并排于一行之内），带小括号。
///
/// 构造：两小列用 `place` 定位在 1em 厚的盒子里——右小列占页面上半（`dy: 0`），
/// 左小列占下半（`dy: size`），两列**齐头**（同时起头、短列早收）；首尾各一个 2 倍
/// 注文字号的括弧（（ ），落到页面上是 ︵ ︶，占满 1em 厚度）。整块是一个不可断的
/// 行内盒，`height: 1em` + `baseline: 50%` 让它与正文字面框完全重合，**不撑厚行**。
///
/// （旧实现用 `box(baseline: 50%, …)` 包 `stack(dir: ttb, 列1, 列2)`：盒高变成内容的厚度、
/// A = D = 高度/2，夹注盒变成 1.5em 厚、整行撑厚 0.5em，其后所有列相对界行左移半格。
/// 改用 `place` + 固定尺寸盒后实测不再位移，见 `docs/wip/guji-full.md`。）
///
/// - `right`：右小列（先读）。给**字符串**（或单个 `text` 元素的 content，`[…]` 也算）
///   时按禁则在最接近一半处拆成两小列；给带行内标记的 content（句读圈、着重号…）时
///   按 `guji-atoms` 的原子在最接近一半处拆开（带样式的 `text(…)` / `emph` 整体算一个原子，
///   不会被拆开）；只有一个原子时整段放右小列。
/// - 第二个位置参数（可选）：左小列（后读）。给了就不再自动拆。
/// - `size`：小注字号，默认正文的一半。
/// - `bracket`：是否加小括号。`true` 两头都加、`false` / `none` 不加（传统双行夹注
///   本来不带括号，括号是后来排印加的，见严耕望《治史经验谈》）、`"open"` 只加前括、
///   `"close"` 只加后括、`(open: bool, close: bool)` 精确控制。
/// - `fill`：小注颜色。
/// - `breakable`：默认 `false`——夹注是一个**不可断**的行内盒：一列排不下时会整体移到
///   下一列，行末留白（需要「跨列续注」用 `guji-jiazhu-xu` 显式拆成两块）。
///   `true` 时转调 `core.typ` 的 `inline-note(..., row-align: "start", breakable: true)`：
///   注按列切段——每段（本列放得下的那一段）用 `split-2` **对半拆成两小列**：前一半进右小列、
///   后一半进左小列；段与段之间不加粘连，由行分割器断行续到下一列（下一列同样先右后左），
///   跨页由流式布局自然处理。**只对 `str` / `(str, str)` 生效**（带格式的 content 退化成
///   不可断）。第一段按「到列尾的剩余长度」切，所以注会紧跟前一个字排在本列。
///
/// 夹注的长度不是整数格（两小列各 n 字时长度 = 2 + ⌈n/2⌉ × 0.5 格），夹注之后的正文会
/// 跟着偏移——这是刻本夹注的真实样子。
#let guji-jiazhu(right, ..rest) = {
  let left-col = rest.pos().at(0, default: none)
  let named = rest.named()
  let size = named.at("size", default: 0.5em)
  let fill = named.at("fill", default: black)
  let bracket = named.at("bracket", default: true)
  let breakable = named.at("breakable", default: false)
  // content → str：只有单个 text 元素才有 `.text` 字段（`guji-as-str`）。
  let (c1, c2) = if left-col != none {
    (right, left-col)
  } else {
    let s = guji-as-str(right)
    if s != none {
      let (a, b) = split-2(s)
      (a, if b == "" { none } else { b })
    } else {
      // 带行内标记的 content：按原子在最接近一半处拆开（禁则只对 str 生效）。
      let at = guji-atoms(right)
      if at.len() <= 1 {
        (right, none)
      } else {
        let mid = int(calc.ceil(at.len() / 2))
        (guji-atoms-join(at, a: 0, b: mid), guji-atoms-join(at, a: mid))
      }
    }
  }
  let open = bracket == true or bracket == "open" or (type(bracket) == dictionary and bracket.at("open", default: false))
  let close = bracket == true or bracket == "close" or (type(bracket) == dictionary and bracket.at("close", default: false))
  if breakable {
    // 可断：交给 core.typ 的 inline-note（两小列齐头 row-align: "start"）。
    // 尽量转成字符串——`breakable` 只对 str / (str, str) 生效。
    let s1 = guji-as-str(c1)
    let s2 = if c2 == none { none } else { guji-as-str(c2) }
    let body = if c2 == none {
      if s1 != none { s1 } else { c1 }
    } else if s1 != none and s2 != none {
      (s1, s2)
    } else {
      (c1, c2)
    }
    text(
      fill: fill,
      inline-note(
        body,
        size: size,
        bracket: if open or close { ("（", "）") } else { none },
        breakable: true,
        row-align: "start",
        bracket-box: true,
        open: open,
        close: close,
      ),
    )
  } else {
    context {
      let bs = 2 * size // 括弧字号 = 注文字号 × 2
      // 夹注在 `context` 里排，`guji-book(punctuation: "judou")` 装的 `show regex` 规则挂不到
      // 这里的 text（show 规则只作用于同一个块内后续的内容），所以夹注里的现代标点自己转一次。
      // 已经是句读圈（`guji-judou-mark`）的 content 不受影响：正则只匹配标点字符。
      let jd = guji-punct-judou.get()
      let fix(c) = if guji-punct-mode.get() == "judou" { guji-judou(c, color: jd.color, size: jd.size) } else { c }
      let c1 = fix(c1)
      let c2 = if c2 == none { none } else { fix(c2) }
      let col = c => {
        let t = text(size: size, fill: fill, c)
        box(width: measure(t).width, height: size, t)
      }
      let face = c => {
        let t = text(size: bs, fill: fill, c)
        box(width: bs, height: 1em, t)
      }
      let w1 = measure(text(size: size, fill: fill, c1)).width
      let w2 = if c2 == none { 0pt } else { measure(text(size: size, fill: fill, c2)).width }
      let w = calc.max(w1, w2)
      let bw = if open { bs } else { 0pt }
      let cw = if close { bs } else { 0pt }
      box(width: bw + w + cw, height: 1em, baseline: 50%, {
        if open { place(top + left, dx: 0pt, dy: 0pt, face("（")) }
        place(top + left, dx: bw, dy: 0pt, col(c1))
        if c2 != none { place(top + left, dx: bw, dy: size, col(c2)) }
        if close { place(top + left, dx: bw + w, dy: 0pt, face("）")) }
      })
    }
  }
}

/// 跨列续注：把一条长夹注拆成**若干段**，每段是一个内部平衡的双行小注块（右小列 = 前一半、
/// 左小列 = 后一半）。
///
/// **为什么不让内核在行与行之间断**：两小列的读法是「右列自上而下、再左列」，所以**每一段
/// 必须内部平衡**。如果把注拆成一行一个盒、让内核在行间断，一段里右列是第 0、2、4… 个字、
/// 左列是第 1、3、5… 个字，读出来是乱的（实测《大学章句》样张的续注读成
/// 「能是親樂各其而下矣如則賢利得所天平」）。所以段界由本函数定，段内交给 `guji-jiazhu`
/// （它按 `split-2` 在最接近一半处拆两小列，带禁则）。
///
/// **列尾留白的根因**：旧实现每段固定 16 行（= 8 格），而一列有 20 格，于是每段只填满一列
/// 的四成、下一段又从新一列**列首**开始——一列接一列空掉六成（实测《大學章句》p7：注每列
/// 14 字、下面 26 格全空，而页上还写着「后面空的太多」）。段长必须等于**本列还能放几格**。
///
/// 这里不猜：`cells` / `first-cells` 由调用方按版面格子算好（`guji-book` 的
/// `chars-per-line` 与本列已用格数），本函数只负责按格子切：
///
/// - `first-cells`：第一段最多占几格（= 本列剩余格数）。排满即到列底，后面的段从下一列
///   列首接着排；`cells` 模式下**段间不再强制换列**（旧版的 `linebreak` 会在排满的列后
///   多空出一列）。
/// - `cells`：之后每段占几格，一般 = 每列格数（一整列）。
///
/// 一段占 `c` 格 = 两小列各 `2c` 字 = `4c` 个原子（1 格 = 1em = 2 行 = 4 个半角小字）。
/// 末段不足时按实际字数排，排到哪算哪（正文接着往下排）。
///
/// - `body`：整条注。字符串或**带行内标记的 content**（句读圈、着重号…）都可以：按
///   `guji-atoms` 的字组切，零宽附件（句读圈）不占字数、跟着前一个字走；带样式的
///   `text(…)` / `emph` 之类整体算一个字组、不会被拆开。
/// - `rows`：旧接口：每段 `rows` 行（1 行 = 2 字 = 0.5 格）。给 `rows` 时按老办法在段间
///   强制换列（不知道本列剩余格数，只能整段挪走）。新代码用 `cells` / `first-cells`。
/// - `size` / `bracket` / `fill`：同 `guji-jiazhu`。前括只在第一段、后括只在末段。
#let guji-jiazhu-xu(
  body,
  rows: auto,
  cells: auto,
  first-cells: auto,
  size: 0.5em,
  bracket: true,
  fill: black,
) = {
  let at = guji-atoms(body)
  if at.len() == 0 {
    return guji-jiazhu(body, size: size, fill: fill, bracket: bracket)
  }
  let open = bracket == true or bracket == "open" or (type(bracket) == dictionary and bracket.at("open", default: false))
  let close = bracket == true or bracket == "close" or (type(bracket) == dictionary and bracket.at("close", default: false))
  // 一段占 cell 格 = 4 个原子（1 格 = 两小列各 2 字）。
  let cap0 = if cells != auto { 4 * cells } else if rows != auto { 2 * rows } else { 32 }
  let cap1 = if first-cells != auto { 4 * first-cells } else { cap0 }
  let atom-str(g) = {
    let a = g.first()
    if type(a) == str { a } else { "" }
  }
  // 段界：下一段首字 / 本段末字落在禁则上时往前挪一个字。
  let bounds = ()
  let i = 0
  while i < at.len() {
    let cap = if bounds.len() == 0 { cap1 } else { cap0 }
    let end = calc.min(i + cap, at.len())
    if end < at.len() and end - 1 > i {
      if kinsoku-no-start.contains(atom-str(at.at(end))) or kinsoku-no-end.contains(atom-str(at.at(end - 1))) {
        end = end - 1
      }
    }
    bounds.push((i, end))
    i = end
  }
  let pieces = ()
  for (n, b) in bounds.enumerate() {
    let k = b.at(1) - b.at(0)
    let half = int(calc.ceil(k / 2))
    // 显式给两小列：右列 = 前一半，左列 = 后一半（guji-jiazhu 收到第二参数就不再自动拆）。
    let right = guji-atoms-join(at, a: b.at(0), b: b.at(0) + half)
    let left = if k > half { guji-atoms-join(at, a: b.at(0) + half, b: b.at(1)) } else { none }
    // `cells` 模式：段长按格子算好，排满即到列底，**不能**再插 `linebreak`（会在刚好排满的
    // 列后面多出一列空白）。旧 `rows` 模式不知道本列剩余格数，只能强制换列。
    if n > 0 and cells == auto { pieces.push(linebreak()) }
    pieces.push(guji-jiazhu(
      right,
      left,
      size: size,
      fill: fill,
      bracket: (open: open and n == 0, close: close and n == bounds.len() - 1),
    ))
  }
  pieces.join()
}

// ───────────────────────── 圈点 ─────────────────────────

/// 圈点：句圈 ○ / 读点 、 / 朱笔圈点 / 着重圈 ◎。
///
/// - `body`：要圈点的文字；`none`（或 `[]`）时只出标记。
/// - `kind`：
///   - `"ju"` 句圈 ○（句末），落在末字右下，不占整格；
///   - `"dou"` 读点 、（句中停顿），落在末字右下；
///   - `"zhu"` 朱笔圈点：形状同句圈，但**强制朱色**（`color` 被忽略）；
///   - `"zhuozhong"` 着重圈 ◎：逐字排在字的**右侧行间**（不占行内位置、不改变列位）。
/// - `color`：颜色，`auto` 时读 `guji-book` 的朱色（没有就是 `red`）。
/// - `size`：标记外径。
///
/// 依据：元明刻本「句读符号…均加于正文右侧」；清人归有光「朱圈点处…黄圈点处…」
/// （朱、黄、黑、青四色圈点）。见 `docs/preset-guji.md`。
#let guji-quandian(body, kind: "ju", color: auto, size: 0.32em, stroke: 0.045em) = context {
  let c = if kind == "zhu" { guji-resolve-zhu(auto) } else { guji-resolve-zhu(color) }
  let b = if body == none { [] } else { body }
  if kind == "zhuozhong" {
    let s = guji-as-str(b)
    let cs = if s == none { () } else { s.clusters() }
    if cs.len() == 0 {
      b
    } else {
      let g = guji-geom.get()
      let lead = if g == none { 0.8em } else { g.lead }
      let s = guji-abs(size)
      let mark = box(width: s, height: s, {
        place(top + left, dx: 0pt, dy: 0pt, circle(radius: s / 2, stroke: stroke + c))
        place(top + left, dx: s * 0.28, dy: s * 0.28, circle(radius: s * 0.22, fill: c))
      })
      // 标记在「字与界行线之间」的半格里居中；比半格宽时贴着字面框（会压到界行线）。
      let dy = if s < lead / 2 { -(lead / 2 - s) / 2 } else { -(guji-mark-gap + s) }
      cs.map(ch => {
        let w = measure(ch).width
        // 标记跟在字后面（零宽盒），沿行方向回到字的中央。
        ch + guji-cell(width: 0pt, dx: -(w + s) / 2, dy: dy, mark)
      }).join()
    }
  } else {
    b + guji-judou-mark(kind: if kind == "dou" { "dot" } else { "circle" }, size: size, color: c)
  }
}

// ───────────────────────── 眉批 / 旁批 ─────────────────────────

/// 眉批：天头的小字批注，与所在正文列对齐。
///
/// 写成行内零宽盒：不占行内位置，用 `here().position()` 取锚点的页面坐标，
/// 再用 `place` 把批注挪到版框上缘之上、同一列的列轴上。
///
/// - `body`：批注内容（竖排小字）。
/// - `size`：批注字号。
/// - `color`：批注颜色，`auto` 时读 `guji-book` 的朱色。
/// - `frame-top`：批注下缘的页面 y 坐标；`auto` 时读 `guji-book` 写入的版框外缘。
/// - `gap`：批注下缘与版框外缘之间再留的空白（默认 0.2em，免得贴着框线）。
///
/// 需要 `guji-book`（或显式给 `frame-top`）。批注要短：超过天头高度会压到版框上。
/// 天头里还有书耳时，两者要错开。
#let guji-meipi(body, size: 0.5em, color: auto, frame-top: auto, gap: 0.2em) = context {
  let c = guji-resolve-zhu(color)
  let ty = if frame-top == auto {
    let t = guji-frame-top.get()
    if t == none { panic("guji-meipi 需要 guji-book，或显式给出 frame-top 参数") }
    t
  } else {
    frame-top
  }
  let p = here().position()
  let note = text(size: size, fill: c, body)
  let len = measure(note).width
  let h = measure(note).height
  // place(top + left)：批注的沿行起点 = 行尾目标 − 批注长度（批注的下缘落在版框上缘之上）。
  guji-cell(width: 0pt, dx: ty - gap - len - p.y, dy: (1em - h) / 2, box(width: len, height: h, note))
}

/// 旁批（行间批）：朱笔小字排在所批之列的**右侧行间**，与所批文字对齐，
/// 不撑厚行、不改变列位。
///
/// 刻本里旁批写在行间（「旁批位于正文行间，有旁批的评点本一般会取消栏线」，
/// 华东师大《论小说评点的「物质文化」》），所以它落在界行之间的空白里，
/// 不占行内位置。
///
/// - `body`：批注内容（竖排小字）。
/// - `size`：批注字号，默认 0.5em。**行间宽度是 `行送 − 字号`**（默认 0.8em），
///   字号超过行间宽度时会被压到行间宽度（再大就会压到邻列）。
/// - `color`：批注颜色，`auto` 时读 `guji-book` 的朱色。
/// - `side`：`"right"`（默认，页面右侧行间）或 `"left"`（页面左侧行间）。
/// - `shift`：沿行方向再挪多少（`> 0` 向行尾）。
///
/// 不在 `guji-book` 里时行间宽度按 0.8em 算。旁批写在第 0 列右侧会压到版框线上。
#let guji-pangpi(body, size: 0.5em, color: auto, side: "right", shift: 0pt) = context {
  let g = guji-geom.get()
  let lead = if g == none { 0.8em } else { g.lead }
  let c = guji-resolve-zhu(color)
  let sz = calc.min(guji-abs(size), lead)
  let note = text(size: sz, fill: c, body)
  let len = measure(note).width
  let h = measure(note).height
  let dy = if side == "right" { -(lead + h) / 2 } else { 1em + (lead - h) / 2 }
  guji-cell(width: 0pt, dx: shift, dy: dy, box(width: len, height: h, note))
}

// ───────────────────────── 校勘符号与校语 ─────────────────────────

/// 脱文（阙文）符号：□，一格一个。
///
/// 依据：出土文献释文凡例「□ 表示未能释出的字，一字一□」（陶安あんど《嶽麓秦簡
/// 《僞獄等狀四種》釋文注釋》凡例）；刻本阙文也用空格或□。
///
/// - `n`：几个缺字。
/// - `size`：格子边长，默认 1em（正文一格）。
/// - `stroke` / `color`：框线。
#let guji-jiaochou-tuowen(n: 1, size: 1em, stroke: 0.5pt, color: auto) = context {
  let c = guji-resolve-zhu(color)
  let s = guji-abs(size)
  let inner = s * 0.78
  range(n).map(_ => guji-cell(
    width: s,
    dx: (s - inner) / 2,
    dy: (s - inner) / 2,
    rect(width: inner, height: inner, stroke: stroke + c),
  )).join()
}

/// 衍文符号：旁点（字旁三点）。
///
/// 依据：《爱日斋丛抄》「於误字旁注三点」；馆中校书「或衍字，以雌黄圈」。
/// 刻本里衍文在字旁点三点（或圈），表示该字应删。
///
/// - `body`：衍文（字符串，逐字加旁点）。
/// - `dots`：每字旁几个点（默认 3）。
/// - `size`：点的大小。
/// - `color`：点的颜色。
#let guji-jiaochou-yanwen(body, color: auto, dots: 3, size: 0.09em) = context {
  let c = guji-resolve-zhu(color)
  let s0 = guji-as-str(body)
  let cs = if s0 == none { () } else { s0.clusters() }
  if cs.len() == 0 {
    body
  } else {
    let g = guji-geom.get()
    let lead = if g == none { 0.8em } else { g.lead }
    let s = guji-abs(size)
    // 点在「字与界行线之间」的半格里居中；比半格宽时贴着字面框。
    let dy = if s < lead / 2 { -(lead / 2 - s) / 2 } else { -(guji-mark-gap + s) }
    cs.map(ch => {
      let w = measure(ch).width
      // 点跟在字后面（零宽盒），沿行方向回到字宽内均分。
      let marks = range(dots).map(i => place(
        top + left,
        dx: -w + w * (i + 1) / (dots + 1) - s / 2,
        dy: dy,
        circle(radius: s / 2, fill: c),
      )).join()
      ch + guji-cell(width: 0pt, marks)
    }).join()
  }
}

/// 倒文符号：乙（两字之间），表示两字应互倒。
///
/// 依据：《爱日斋丛抄》「倒者，於两字间书『乙』字…先自右勾上一字而使之下，
/// 复自左勾下一字而使之上，明其字当两易也」。
///
/// - `body`：要倒的两个字（取前两个字符）。
/// - `size` / `color`：乙字的大小与颜色。
#let guji-jiaochou-daowen(body, color: auto, size: 0.45em) = context {
  let c = guji-resolve-zhu(color)
  let s0 = guji-as-str(body)
  let cs = if s0 == none { () } else { s0.clusters() }
  if cs.len() < 2 {
    body
  } else {
    let g = guji-geom.get()
    let lead = if g == none { 0.8em } else { g.lead }
    let s = guji-abs(size)
    let a = cs.at(0)
    let b = cs.slice(1).join()
    let t = text(size: s, fill: c, "乙")
    let m = box(width: s, height: s, t)
    a + guji-cell(width: 0pt, dx: -s / 2, dy: -(guji-mark-gap + s), m) + b
  }
}

/// 误字符号：圈（把字圈起来）。
///
/// 依据：馆中校书「或衍字，以雌黄圈」；刻本批校里误字、衍字常用朱圈标出。
///
/// - `body`：被圈的字。
/// - `stroke` / `color`：圈的线型与颜色。
/// - `grow`：圈比字面框大多少（默认 0.12em）。
#let guji-jiaochou-wuzi(body, color: auto, stroke: 0.045em, grow: 0.12em) = context {
  let c = guji-resolve-zhu(color)
  let w = measure(body).width
  let s = 1em + 2 * grow
  body + guji-cell(width: w, dx: (w - s) / 2, dy: -(s - 1em) / 2, circle(radius: s / 2, stroke: stroke + c))
}

/// 插入符号：∧（在插入点）+ 插入的小字（右侧行间）。
///
/// 依据：馆中校书「少者，於字侧添入；或字侧不容注者，即用朱圈，仍於本行上下空纸标写」
/// （《爱日斋丛抄》）。∧ 是后来的插入号，位置与传统「字侧添入」一致。
///
/// - `body`：要插入的文字（小字，排在右侧行间）。
/// - `mark`：插入号，默认 `∧`。
/// - `size` / `color`：小字与符号的大小、颜色。
#let guji-jiaochou-charu(body, color: auto, size: 0.5em, mark: "∧") = context {
  let c = guji-resolve-zhu(color)
  let g = guji-geom.get()
  let lead = if g == none { 0.8em } else { g.lead }
  let s = guji-abs(size)
  let t = text(size: s, fill: c, body)
  let len = measure(t).width
  let h = measure(t).height
  let caret = box(width: s, height: h, text(size: s, fill: c, mark))
  (
    guji-cell(width: 0pt, dx: -s / 2, dy: -(guji-mark-gap + h), caret)
      + guji-cell(width: 0pt, dx: s / 2, dy: -(guji-mark-gap + h), box(width: len, height: h, t))
  )
}

/// 校语：校勘记的文字，三种位置。
///
/// - `where`：
///   - `"lanwai"` 栏外（默认）：写在版框之外，与所校之列对齐；`pos` 选位置——
///     `"tiantou"` 天头（默认，同眉批）、`"dijiao"` 地脚、`"bianlan"` 边栏（书口侧版框外）；
///   - `"juanmo"` 卷末：另起一列的小字校记（可带 `heading` 标题）；
///   - `"jiazhu"` 夹注：行内双行小注（`bracket: false` 不带括号）。
/// - `size`：校语字号。
/// - `color`：校语颜色，`auto` 时读 `guji-book` 的朱色。
/// - `heading`：卷末校语的标题（如 `[校勘記]`），`none` 不加。
/// - `new-column`：卷末校语是否先换一列。
///
/// 栏外校语需要 `guji-book`（要读版框位置）。
#let guji-jiaochou(
  body,
  where: "lanwai",
  pos: "tiantou",
  size: 0.5em,
  color: auto,
  heading: none,
  new-column: true,
  bracket: false,
) = context {
  let c = guji-resolve-zhu(color)
  if where == "jiazhu" {
    guji-jiazhu(body, size: size, fill: c, bracket: bracket)
  } else if where == "juanmo" {
    let head = if heading == none { none } else { text(size: 1em, fill: c, heading) + linebreak() }
    (if new-column { linebreak() } else { none }) + head + text(size: size, fill: c, body)
  } else {
    let g = guji-geom-now()
    let f = guji-frame-now(g)
    let p = here().position()
    let note = text(size: size, fill: c, body)
    let len = measure(note).width
    let h = measure(note).height
    if pos == "dijiao" {
      let by = guji-frame-bottom.get()
      guji-cell(width: 0pt, dx: by + 0.2em - p.y, dy: (1em - h) / 2, box(width: len, height: h, note))
    } else if pos == "bianlan" {
      // 边栏：书口侧版框外缘之外 0.2em，与锚点同高。
      let x = if f.side == "left" { f.fx0 - g.gap - 0.2em } else { f.fx1 + g.gap + 0.2em }
      let dy = if f.side == "left" { x - f.text-right } else { x + h - f.text-right }
      guji-cell(width: 0pt, dx: 0pt, dy: dy, box(width: len, height: h, note))
    } else {
      let ty = guji-frame-top.get()
      guji-cell(width: 0pt, dx: ty - 0.2em - len - p.y, dy: (1em - h) / 2, box(width: len, height: h, note))
    }
  }
}

// ───────────────────────── 抬頭 ─────────────────────────

/// 抬頭：遇尊长字样（圣旨、皇上、孔子、天、祖、宗…）时的书写格式。
///
/// - `kind`：
///   - `"line"` 平抬：另起一行、顶格书写（《國語辭典》「换行顶格再写，称为平抬」）；
///   - `"space"` 空格：行内空 `n` 格；
///   - `"shift"` 挪抬：行内上移 `n` 格（把应抬的字在原行内往上挪）。
///     按教育部《重編國語辭典修訂本》，挪抬是「原行空一格再写」——与 `"space"` 同义；
///     版刻术语里另有「行内上移」的读法，这里按字面实现，**只用在行首或前面字数
///     少于 `n` 的地方**，否则会压到前面的字；
///   - `"single"` / `"double"` / `"triple"` 单抬 / 双抬 / 三抬：另起一行并提高 1 / 2 / 3 格
///     （道光二十九年《科场条例》的三抬、双抬、单抬字样）。
/// - `n`：格数。
#let guji-taitou(kind: "line", n: 1) = {
  if kind == "line" {
    linebreak()
  } else if kind == "space" {
    h(n * 1em, weak: false)
  } else if kind == "shift" {
    h(-n * 1em, weak: false)
  } else if kind == "single" {
    linebreak()
    h(-1em, weak: false)
  } else if kind == "double" {
    linebreak()
    h(-2em, weak: false)
  } else if kind == "triple" {
    linebreak()
    h(-3em, weak: false)
  } else {
    panic("guji-taitou: kind 只能是 line / space / shift / single / double / triple")
  }
}

/// 行内文字（字号与正文不同时用）：**列厚固定、字形在列内居中**。
///
/// 竖排里一列的厚度由该列最高的行内元素决定。直接写 `text(size: 0.85em, …)` 会让那一列
/// 只剩 0.85em 厚、后面的列整体左移 0.15em（实测：章旨后每一列都偏 2.7pt，界行对不上）；
/// 写 `text(size: 1.3em, …)` 则是字面框左齐溢出、全挤向版心一侧。
///
/// 这里把字逐字装进厚度固定的盒子，字形在盒内居中：
///
/// - `size ≤ 正文字号 + 行间`（行间那半格两边本来是空的）→ 列厚仍是 1 格，字形左右对称
///   地压进行间，列距完全不变；
/// - 更大时 → 列厚扩成 **k 个整列**（`k = ⌈(size + lead) / (1em + lead)⌉`，
///   厚度 = `k × 行送 − 行间`），所以列距仍是 `行送` 的整数倍，不会出现半格漂移。
///
/// - `body`：文字（`str` 或 content；content 取其中的文本）。
/// - `size`：字号（相对正文），默认 1em。
/// - `fill`：颜色，`auto` = 继承。
#let guji-text(body, size: 1em, fill: auto) = context {
  let g = guji-geom.get()
  let em = text.size
  let ink = if fill == auto { text.fill } else { fill }
  let lead = if g == none { 0.6 * em } else { g.lead }
  let pitch = em + lead
  // em 是相对长度，不能直接和 pt 比/除；先 `to-absolute()` 再算。
  let sz = size.to-absolute()
  let k = if sz <= pitch {
    1
  } else {
    int(calc.ceil((sz + lead) / pitch))
  }
  let thick = k * pitch - lead
  let size = sz
  let s = if type(body) == str {
    body
  } else {
    none
  }
  let one(c) = box(
    width: measure(text(size: size, c)).width,
    height: thick,
    baseline: 50%,
    place(top + left, dx: 0pt, dy: (thick - size) / 2, text(size: size, fill: ink, c)),
  )
  if s != none {
    // 纯字符串：逐字装盒，字形在每格里居中。
    let cells = s.clusters().map(one)
    if cells.len() == 0 { [] } else { cells.join() }
  } else {
    // 带行内标记的 content（句读圈…）：整段一个盒子，标记位置不动。
    box(
      width: measure(text(size: size, body)).width,
      height: thick,
      baseline: 50%,
      place(top + left, dx: 0pt, dy: (thick - size) / 2, text(size: size, fill: ink, body)),
    )
  }
}

/// 卷端题名 / 章节标题（**行内**，不换列）：字号放大、字形向两侧行间对称溢出，
/// 列厚（列距）由 `guji-text` 钉住。太长的标题请自己换列。
///
/// 返回的是行内内容，所以「标题后紧跟的夹注」可以直接接在标题下面同一列——古籍卷端
/// 就是这样：大字书名 → 双行小注 → 經文在同一列接着排。
///
/// - `body`：标题文字。
/// - `size`：字号（相对正文），默认 1.3em。
/// - `indent`：抬头空格数（默认 0 = 顶格）。
/// - `fill`：颜色，`auto` = 继承。
#let guji-heading(body, size: 1.3em, indent: 0, fill: auto) = {
  let t = guji-text(body, size: size, fill: fill)
  if indent > 0 { guji-taitou(kind: "space", n: indent) + t } else { t }
}

// ───────────────────────── 訓点（漢文訓讀） ─────────────────────────
/// 返り点的字面：按符号的通行写法处理方向。
///
/// - `一二三`（笔画数）：横画，页面上正立（不走 `vert`，否则会变成竖线）；
/// - `レ`：竖排里是横排字形顺时针转 90°（侧排 run 正好如此）；
/// - `上中下甲乙丙丁`：普通竖排小字。
#let guji-kaeri-mark(mark, size: 0.5em, color: black) = {
  if mark in ("一", "二", "三") {
    text(writing-mode: "horizontal-tb", size: size, fill: color, mark)
  } else if mark == "レ" {
    text(writing-mode: "horizontal-tb", size: size, fill: color, mark)
  } else {
    text(size: size, fill: color, mark)
  }
}

/// 返り点（漢文訓讀）：小字放在字的**左下**。
///
/// 依据：「返り点は、それぞれ返読する漢字の左下に、小くつける」（大修館漢文学習
/// ハンドブック）；『日本国語大辞典』「漢字の左下隅につける符号」。传统上レ点有
/// 写在左肩（字的左上）的做法，现代教科书统一为左下。
///
/// 页面上的「左下」= 转置空间的「沿行尾（`+x`）+ 页面左（`+y`）」：符号的沿行终点
/// 与字的终点对齐，厚度方向落在字面框左侧之外（左侧行间）。
///
/// - `base`：被标的字。
/// - `mark`：`レ` / `一` `二` `三` / `上` `中` `下` / `甲` `乙` `丙` `丁`。
/// - `size`：符号字号（默认 0.5em）。**行间宽度要容得下**（默认行送 1.8zw 时行间 0.8em）。
/// - `color` / `gap`：颜色与符号到字面框的间距。
#let guji-kaeri(base, mark: "レ", size: 0.5em, color: black, gap: 0.05em) = context {
  let s = guji-abs(size)
  let m = guji-kaeri-mark(mark, size: s, color: color)
  let mw = measure(m).width
  let mh = measure(m).height
  base + guji-cell(width: 0pt, dx: -mw, dy: 1em + gap, box(width: mw, height: mh, m))
}

/// 送り仮名（漢文訓讀）：小字放在字的**右下**。
///
/// 依据：Wikipedia「送りがな」——「漢文訓読において、漢字の右下に小さく付した
/// カタカナも送りがな」。
///
/// 页面上的「右下」= 转置空间的「沿行尾（`+x`）+ 页面右（`−y`）」：假名的沿行终点
/// 与字的终点对齐，厚度方向落在字面框右侧之外（右侧行间）。假名比字长时向上延伸
/// （压到前一字的右侧行间，这是刻本训点的真实样子）。
///
/// - `base`：被标的字。
/// - `kana`：送り仮名（平假名 / 片假名）。
/// - `size` / `color` / `gap`：同 `guji-kaeri`。
#let guji-okuri(base, kana, size: 0.5em, color: black, gap: 0.05em) = context {
  let s = guji-abs(size)
  let t = text(size: s, fill: color, kana)
  let wk = measure(t).width
  let hk = measure(t).height
  base + guji-cell(width: 0pt, dx: -wk, dy: -(hk + gap), box(width: wk, height: hk, t))
}

/// 訓点（漢文訓讀）：给一个字同时加返り点（左下）与送り仮名（右下）。
///
/// `kana` 与 `mark` 至少给一个；两个都给时送り仮名在右、返り点在左，互不干扰。
///
/// - `base`：被标的字。
/// - `kana`：送り仮名（平假名 / 片假名）。
/// - `mark`：返り点（`レ` / `一` `二` `三` / `上` `中` `下` / `甲` `乙` `丙` `丁`）。
/// - `size` / `color` / `gap`：同 `guji-kaeri` / `guji-okuri`。
///
/// 训读文的句读点（、。）用内核的竖排位置（字面框右上），`guji-book(punctuation: "modern")`
/// 保留即可。
#let guji-kunten(base, kana: none, mark: none, size: 0.5em, color: black, gap: 0.05em) = {
  let b = if kana == none { base } else { guji-okuri(base, kana, size: size, color: color, gap: gap) }
  if mark == none { b } else { guji-kaeri(b, mark: mark, size: size, color: color, gap: gap) }
}

// ───────────────────────── 书耳 ─────────────────────────

/// 书耳：版框上角（天头、**版心对侧**）的小方框，内刻书名 / 篇名。
///
/// 依据：术语在线（图书馆·情报与文献学名词）「古籍版框外边左上方或右上方的小方格，
/// 用以书写篇名、室名等内容」；《中国书籍装帧艺术史》「在版框左右两边栏外上角…
/// 单页码为书名，双页码为篇名。在左称左耳题，在右称右耳题」；周越然《版本与书籍》
/// 「耳之全名为耳子，附于下半叶（版外）左首上角，以识书之篇名」。书耳是宋代版刻的
/// 特征，见于蝴蝶装版面（蝴蝶装折缝在书脑，书耳在书口侧上角，便于检索）。
///
/// 版心在书口（折缝）侧，所以书耳在**版心对侧**的版框上角：奇数页（版心在左）在
/// 右上角，偶数页（版心在右）在左上角；`side` 可以固定在一侧。
///
/// - `body`：书耳内容（书名 / 篇名）。
/// - `side`：`"auto"`（默认，版心对侧）/ `"left"` / `"right"`。
/// - `size` / `stroke` / `pad` / `fill`：字号、框线、留白、墨色。
///
/// 画在**页面背景**里（不占正文位置、不影响排版），需要 `guji-book`。
/// 每页都画用 `guji-book(shuer: …)`；天头里还有眉批时两者要错开。
#let guji-shuer(body, side: "auto", size: 0.5em, stroke: 0.4pt, pad: 0.15em, fill: black) = box(
  width: 0pt,
  height: 0pt,
  baseline: 0pt,
  context {
    let sz = guji-abs(size)
    let pd = guji-abs(pad)
    // `here()` 必须在 metadata 外面算（metadata 的值不是 contextual 的）。
    let pg = here().page()
    [#metadata((
      page: pg,
      kind: "shuer",
      side: side,
      size: sz,
      stroke: stroke,
      pad: pd,
      fill: fill,
      body: body,
    )) <guji-furniture>]
  },
)

// ───────────────────────── 牌记 ─────────────────────────

/// 牌记：带边框的刻书牌记（书名、刻工、年代、堂号），可放在卷末。
///
/// 依据：故宫博物院「宋版书中印有刻书者堂号、主人姓名、刊刻时间等字样，四周围以墨框者
/// 称为牌记，亦称墨围、木记或书牌。多为长方形…一般置于封面页的后半页，也有置于序末、
/// 目录末、某卷末或书末的」。
///
/// 牌记是**块级**元素：在竖排流里独占一列（列首起），厚度方向占 `cols` 列，
/// 后面的正文从它的左侧接着排。因为是块级，它不会压到前一列。
///
/// - `body`：牌记文字。给字符串时按 `cols` 拆成几列（右列先读）；给数组时每项一列；
///   给其它 content 时整段放第一列。
/// - `width`：牌记在页面上的**横向宽度**（竖排流里的厚度）。`auto` = 列数 × 行送 + 两侧留白。
/// - `height`：牌记在页面上的**纵向高度**（竖排流里的沿行长度）。`auto` = 最长一列 + 上下留白。
/// - `cols`：列数（默认 1）。
/// - `size`：字号（默认与正文同大）。
/// - `line-pitch`：牌记内部的行送，单位是 `size` 的倍数（默认 1.6）。
/// - `stroke` / `double` / `pad` / `fill`：边框（`double: true` 内外两重框）、留白、墨色。
#let guji-paiji(
  body,
  width: auto,
  height: auto,
  cols: 1,
  size: 1em,
  line-pitch: 1.6,
  stroke: 0.5pt,
  double: false,
  pad: 0.3em,
  fill: black,
) = context {
  let sz = guji-abs(size)
  let pitch = line-pitch * sz
  let texts = if type(body) == str {
    guji-split-n(body, cols: cols)
  } else if type(body) == array {
    body
  } else {
    (body,)
  }
  let n = texts.len()
  let faces = texts.map(t => {
    let c = text(size: sz, fill: fill, t)
    box(width: measure(c).width, height: sz, c)
  })
  let len = faces.fold(0pt, (a, c) => calc.max(a, measure(c).width))
  let pad-abs = guji-abs(pad)
  let W = if width == auto { n * pitch + 2 * pad-abs } else { width } // 页面横向宽度 = 厚度
  let H = if height == auto { len + 2 * pad-abs } else { height } // 页面纵向高度 = 沿行长度
  // `breakable: false`：牌记是**整块**，绝不能被分页切开——实测块级内容放不下时 typst 会
  // 把它拆成两半，后一半落到下一页，变成一条没有内容的细框（还会多出一页空白）。
  block(width: H, height: W, stroke: stroke + fill, inset: pad-abs, breakable: false, {
    if double {
      place(
        top + left,
        dx: 0pt,
        dy: 0pt,
        rect(width: H - 2 * pad-abs, height: W - 2 * pad-abs, stroke: stroke * 0.5 + fill),
      )
    }
    for (i, c) in faces.enumerate() {
      place(top + left, dx: 0pt, dy: i * pitch, c)
    }
  })
}

// ───────────────────────── 题签 ─────────────────────────

/// 题签：封面左上角的狭长签条（竖排大字 + 边框）。
///
/// 依据：中华书局「书衣左上角，往往粘贴着一枚狭长的签条」；「签条…一般是粘在封面的
/// 左上角，离天头和前口各约8～12mm」。
///
/// - `body`：题签文字（书名）。
/// - `size`：字号（默认 1.6em，比正文大）。
/// - `width`：签条宽度；`auto` 时按文字加留白。
/// - `stroke` / `double` / `pad` / `fill`：边框（`double: true` 内外两重框）、留白、墨色。
/// - `at`：`"top-left"`（默认，封面左上角）或 `"top-right"`。
/// - `inset`：签条左上角离页面左缘 / 上缘的距离。
///
/// 在 `guji-book` 里（封面页通常 `frame: none, banxin: false, rules: false`）题签画在
/// **页面背景**的角上，不占正文位置；不在 `guji-book` 里时直接返回签条本身
/// （横排坐标系里正立）。
#let guji-tiqian(
  body,
  size: 1.6em,
  width: auto,
  stroke: 0.6pt,
  double: true,
  pad: 0.3em,
  fill: black,
  at: "top-left",
  inset: (x: 14mm, y: 12mm),
) = context {
  let sz = guji-abs(size)
  let pd = guji-abs(pad)
  let t = guji-vtext(body, size: sz, fill: fill)
  // 列宽 = 各字组在竖排里的**块向**尺寸（= 横向占位）的最大值，至少 1em。
  //
  // 不能直接 `measure(t).width`：在 `guji-book`（竖排上下文）里量整段竖排文字，
  // 量到的是**区域行长**（实测 360pt），签条会被撑到几乎整页宽；逐字组量再取最大值则稳定。
  // 横排上下文里横向占位是 `.width`，竖排上下文里是 `.height`。
  let vertical = text.writing-mode != "horizontal-tb"
  let th = guji-atoms(body)
    .map(g => {
      let m = measure(text(writing-mode: "vertical-rl", size: sz, g.join()))
      if vertical { m.height } else { m.width }
    })
    .fold(sz, calc.max)
  let core = align(center + horizon, t)
  // 宽度要显式算：前景里 `width: auto` 会铺满整页。
  let w = if width == auto { th + (if double { 3 } else { 2 }) * pd } else { width }
  let inner = if double { box(width: 100%, stroke: stroke * 0.5 + fill, inset: pd, core) } else { core }
  let face = box(width: w, stroke: stroke + fill, inset: if double { pd * 0.5 } else { pd }, inner)
  let g = guji-geom.get()
  if g == none {
    face
  } else {
    let w = measure(face).width
    let x = if at == "top-right" { g.pw - inset.x - w } else { inset.x }
    // `here()` 必须在 metadata 外面算（metadata 的值不是 contextual 的）。
    let pg = here().page()
    // 包一个零尺寸盒：题签本身不产生内容，但封面页要靠它才存在。
    box(width: 0pt, height: 0pt, baseline: 0pt, [#metadata((
      page: pg,
      kind: "tiqian",
      x: x,
      y: inset.y,
      body: face,
    )) <guji-furniture>])
  }
}

// ───────────────────────── 印章 ─────────────────────────

/// 印式预设（`guji-seal` / `guji-seal-at` 的 `preset:`）。
///
/// 尺寸依据：国家图书馆等藏书印实测（《北京图书馆藏》长方约 2.6×1.3 cm、
/// 《长乐郑振铎西谛藏书》约 2.1×2.1 cm、《长乐郑氏藏书之印》约 2.9×1.8 cm、
/// 《陶湘私印》约 1.17×1.22 cm，见 https://www.shuge.org/meet/topic/165334/ ）；
/// 「盖在书上基本就占界栏一行」。先秦古印「朱文印一般边长 1.5 厘米左右，
/// 白文印 2.5 厘米左右」（《篆刻学》）。
///
/// - `name` 姓名印：四字（姓 + 名 / 姓 + 名 + 之印），朱文，2.0 cm 见方，2 列。
/// - `zi` 字号印：二三字，朱文，长方（1 列），长边 1.6 cm。
/// - `cang` 藏书印：四到六字，白文，2.4 cm，2 列。
#let guji-seal-presets = (
  name: (kind: "zhuwen", size: 2.0cm, cols: 2),
  zi: (kind: "zhuwen", size: 1.6cm, cols: 1),
  cang: (kind: "baiwen", size: 2.4cm, cols: 2),
)

/// 印面（不含 `context`）：`paper` 是白文的字色（朱文不用）。
///
/// 格子区在印面内**四边各留 `pad`（0.12 格）**：KaiTi 一类字体的字面墨迹会略微超出 em 框，
/// 贴边排会被印面边裁掉——白文印上溢出的白字压白纸，等于消失（实测「文淵閣四庫全書」
/// 2 列 × 4 行时末行被裁一半）。印面尺寸仍是 `cols × cell` × `rows × cell`（`size` = 长边）。
#let guji-seal-face(
  content,
  kind: auto,
  size: auto,
  cols: auto,
  rows: auto,
  preset: none,
  color: "zhusha",
  paper: white,
  inline: false,
) = {
  let p = if preset == none { (kind: "zhuwen", size: 2.4cm, cols: 2) } else { guji-seal-presets.at(preset) }
  let k = if kind == auto { p.kind } else { kind }
  let sz = if size == auto { p.size } else { size }
  let ncol = if cols == auto { p.cols } else { cols }
  let chars = if type(content) == str { content.clusters() } else { () }
  let nrow = if rows == auto { int(calc.ceil(chars.len() / ncol)) } else { rows }
  let cell = sz / calc.max(ncol, nrow)
  let fw = ncol * cell
  let fh = nrow * cell
  let pad = cell * 0.12
  // 格子区：印面内缩 pad；格子宽高按格子区重新算，保证最后一行 / 最后一列不越界。
  let gw = fw - 2 * pad
  let gh = fh - 2 * pad
  let cw = gw / ncol
  let ch = gh / nrow
  let fs = calc.min(cw, ch) * 0.82
  let ink = if k == "baiwen" { paper } else { guji-ink(color) }
  let seal-color = guji-ink(color)
  let cells = ()
  for i in range(chars.len()) {
    let c = chars.at(i)
    let col = int(calc.floor(i / nrow)) // 自右向左
    let row = calc.rem(i, nrow) // 自上而下
    cells.push(place(
      top + left,
      dx: pad + gw - (col + 1) * cw,
      dy: pad + row * ch,
      // 印面是横排坐标系（页面坐标），字要正立：显式切回横排，
      // 免得页面前景继承到正文的竖排。
      box(width: cw, height: ch, align(center + horizon, text(writing-mode: "horizontal-tb", size: fs, fill: ink, c))),
    ))
  }
  // 空数组 `.join()` 会得到 `none`（typst 的坑），这里显式退回空内容。
  let marks = if cells.len() == 0 { [] } else { cells.join() }
  // `inset: 0pt` 是**必须**的：`rect` 的默认 inset 不是 0（实测 ≈ 0.4em），
  // 格子用 `place(top + left, dx: pad, …)` 定位，会被默认 inset 整体推向右下，
  // 印文看起来就不居中了（白文印尤其明显：四边留白从 34px 变成 54px / 15px）。
  let face = box(
    width: fw,
    height: fh,
    if k == "baiwen" {
      rect(width: fw, height: fh, inset: 0pt, fill: seal-color, stroke: none, marks)
    } else {
      rect(width: fw, height: fh, inset: 0pt, fill: none, stroke: calc.min(fw, fh) * 0.045 + seal-color, marks)
    },
  )
  if inline {
    // 行内盒在竖排里会被页面层顺时针转 90°，这里逆时针转回来，印面才是正的。
    box(upright(face))
  } else {
    face
  }
}

/// 方印 / 长方印：朱文（红框红字）或白文（红底白字）。
///
/// 印文按传统读法**自右向左、自上而下**排成 `cols` 列（右起直行）：第 0 字在右列
/// 第一行，第 `rows` 字在左列第一行……印面是 `cols × rows` 个格子，`size` 是**长边**
/// （方印就是边长）。
///
/// - `content`：印文（字符串）。
/// - `preset`：`"name"` 姓名印 / `"zi"` 字号印 / `"cang"` 藏书印（见 `guji-seal-presets`）；
///   给了之后 `kind` / `size` / `cols` 的 `auto` 值取预设。
/// - `kind`：`"zhuwen"` 朱文（红框红字）／`"baiwen"` 白文（红底白字）。
/// - `size`：印面长边。
/// - `cols` / `rows`：列数 / 行数；`rows: auto` 时 = ⌈字数 / 列数⌉。
/// - `color`：印泥颜色，或 `guji-seal-inks` 的键名（`"zhusha"` 朱砂、`"zhuhong"` 朱红、
///   `"yinni"` 印泥、`"nijin"` 泥金、`"qing"` 青、`"mo"` 墨）。
/// - `text-color`：白文的字色（朱文不用）。`auto` 时读 `guji-book` 写入的纸色。
/// - `inline`：`true` 时包成行内可用的正立盒（竖排正文里内联用）。
#let guji-seal(
  content,
  kind: auto,
  size: auto,
  cols: auto,
  rows: auto,
  preset: none,
  color: "zhusha",
  text-color: auto,
  inline: false,
) = context {
  let tc = if text-color == auto { guji-paper.get() } else { text-color }
  guji-seal-face(
    content,
    kind: kind,
    size: size,
    cols: cols,
    rows: rows,
    preset: preset,
    color: color,
    paper: tc,
    inline: inline,
  )
}

/// 在页面任意位置钤印（绝对定位，不占正文位置）。
///
/// - `content` / `kind` / `size` / `cols` / `rows` / `preset` / `color` / `text-color`：同 `guji-seal`。
/// - `page`：钤在哪一页；`auto` 时取调用处所在页；`"last"` 时钤在**全书最后一页**
///   （在页面前景里用 `counter(page).final()` 解析，所以写在哪都行、不用写死页码）。
///   **可以写「还没排到的页」**（例如卷末那方印登记在卷首），登记用 `metadata` + `query`，
///   与文档顺序无关。
/// - `x` / `y`：印面左上角相对**版框内缘左上角**的偏移（`x` 向页面右、`y` 向页面下）。
/// - `dx` / `dy`：额外偏移，沿用转置坐标系的习惯：`dx` 向页面**下**、`dy` 向页面**左**。
///
/// 需要 `guji-book`（它把印章画在页面前景）。写在正文里即可，位置不影响排版。
#let guji-seal-at(
  content,
  kind: auto,
  size: auto,
  cols: auto,
  rows: auto,
  preset: none,
  color: "zhusha",
  text-color: auto,
  page: auto,
  x: 0pt,
  y: 0pt,
  dx: 0pt,
  dy: 0pt,
) = box(width: 0pt, height: 0pt, baseline: 0pt, context {
  let pg = if page == auto { here().page() } else { page }
  [#metadata((
    page: pg,
    x: x,
    y: y,
    dx: dx,
    dy: dy,
    content: content,
    kind: kind,
    size: size,
    cols: cols,
    rows: rows,
    preset: preset,
    color: color,
    text-color: text-color,
  )) <guji-seal>]
})

// ───────────────────────── 侧线 / 书影 / 阙文 ─────────────────────────

/// 侧线（书名号 / 私名号）：线在字的右侧或左侧行间，可跨列断开。
///
/// 依据：1919 年国语统一筹备会《请颁行新式标点符号议案（修正案）》——私名号「于名字的
/// 左边加一条直线。向来我们都用在右边，后来觉得不方便，故改到左边」；明刻套印本
/// 「句读符号…均加于正文右侧」。所以古籍的侧线默认在**右**（`side: "right"`），
/// 现代私名号在**左**（`side: "left"`）。
///
/// 走 `core.typ` 的 `side-line`（内核的 `underline` / `overline`）：竖排下 `underline`
/// 画在列的右、`overline` 画在列的左，线可以跨列断开，也不撑厚行。
///
/// - `body`：要标线的文字。
/// - `side`：`"right"`（默认）/ `"left"`。
/// - `double`：双线（书名号常用双线，私名号单线）。
/// - `color`：线的颜色，`auto` 时读 `guji-book` 的朱色。
/// - `stroke`：线型。
/// - `gap`：线到字的距离；`auto` 用内核默认值。双线时外侧那条再远 `0.2em`。
#let guji-xian(body, side: "right", double: false, color: auto, stroke: 0.5pt, gap: auto) = context {
  let c = guji-resolve-zhu(color)
  let st = stroke + c
  let one = side-line(body, side: side, stroke: st, offset: gap)
  if double {
    side-line(one, side: side, stroke: st, offset: if gap == auto { 0.2em } else { gap + 2 * stroke })
  } else {
    one
  }
}

/// 书影 / 版画：在竖排流里**正立**放置。
///
/// 竖排流里的行内盒会被页面层顺时针转 90°（图片会侧躺），`rotate(-90deg, reflow: true)`
/// 抵消这一层旋转，图片在页面上正立。`width` / `height` 是图片**在页面上**的宽 / 高。
///
/// - `path`：图片路径，或任意 content（画一张示意图时直接给 content）。
/// - `width` / `height` / `fit` / `alt`：透传给 `image`。
/// - `block`：`true` 时做成块级元素（独占一列，不压邻列）；`false`（默认）时是行内盒，
///   图片比 1em 宽时会撑厚行。
#let guji-image(path, width: auto, height: auto, fit: "cover", alt: none, block: false) = context {
  let face = if type(path) == str { image(path, width: width, height: height, fit: fit, alt: alt) } else { path }
  if block {
    let m = measure(face)
    block(width: m.height, height: m.width, upright(face))
  } else {
    box(upright(face))
  }
}

/// 阙文（缺字）：`n` 个 □ 格。与 `guji-jiaochou-tuowen` 同形，但固定墨色
/// （正文里的缺字，不是校勘符号）。
///
/// 字体链里所有字体都缺某个字时，typst 会留空或回退到别的字体；刻本里缺字照例刻一个
/// □，这里给一个手动标记的办法。
///
/// - `n`：几个缺字。
/// - `size`：格子边长（默认 1em）。
/// - `stroke` / `color`：框线。
#let guji-que(n: 1, size: 1em, stroke: 0.5pt, color: black) = context {
  let s = guji-abs(size)
  let inner = s * 0.78
  range(n).map(_ => guji-cell(
    width: s,
    dx: (s - inner) / 2,
    dy: (s - inner) / 2,
    rect(width: inner, height: inner, stroke: stroke + color),
  )).join()
}

// ───────────────────────── 书籍模板 ─────────────────────────

/// 古籍（线装书）版式：竖排大字正文 + 版框 + 界行 + 版心。
///
/// 用 `#show: guji-book.with(...)` 套在整篇文档上。
///
/// ## 版框 / 版心各型
///
/// - `frame`：`"double"` 四周双边（外粗内细，默认）、`"single"` 单边（版框贴着正文区，
///   几何里 `frame-gap` 自动取 0）、`"left-right"` 左右双边（上下单线、左右双线）、`none` 不画。
/// - `banxin`：`true`（默认，画版心并按 `xiangbi` 画象鼻）、`false` 不画版心、
///   `"baikou"` 白口（无象鼻）、`"xiheikou"` 细黑口（象鼻宽 0.22 版心宽）、
///   `"daheikou"` 大黑口（象鼻宽 0.7 版心宽）。字符串值优先于 `xiangbi` / `xiangbi-width`。
/// - `yuwei`：`"single"`（或 `"upper"`）单鱼尾、`"double"` 双鱼尾（默认）、`none` 无鱼尾。
/// - `jiehang`：`"wu"` 乌丝栏（墨线界行）、`"zhu"` 朱丝栏（朱线界行）、`none` 无界行；
///   `auto`（默认）时用 `rules` / `rule-color`。
///
/// 依据：北大《古籍版式》、蔺德生等《古今图书收藏指南》、泉州市图书馆《古籍版式与结构》，
/// 见 `docs/preset-guji.md`。
///
/// ## 其余参数
///
/// - `paper`：纸张，`papers` 里的名字（`"a5"` 等）或 `(宽, 高)` 毫米。
/// - `font-size`：正文大字字号（1zw）。
/// - `chars-per-line`：行款「每列字数」。
/// - `lines`：行款「每半叶列数」（不含版心）。
/// - `line-pitch`：行送，单位 zw；古籍行距较大，默认 1.8。
/// - `font`：字体候选链，默认 `guji-fonts`（楷体优先）；另有 `guji-fonts-kai` /
///   `guji-fonts-song` / `guji-fonts-fangsong`。
/// - `lang` / `region`：语言与地区。
/// - `punctuation`：标点模式。`"none"`（默认，白文：去掉全部标点）、`"modern"`
///   （保留现代标点）、`"judou"`（转成句读号）。
/// - `judou-color`：句读颜色（`auto` = 朱色 `zhu`）。
/// - `frame-stroke` / `frame-inner-stroke` / `frame-gap` / `frame-pad`：版框线型与留白。
/// - `rules` / `rule-stroke` / `rule-color`：界行开关、线型与颜色。
/// - `banxin-side`：版心位置。`"auto"`（默认）按奇偶页镜像到书口侧，`"left"` / `"right"` 固定。
/// - `banxin-width`：版心宽，单位 zw。
/// - `banxin-layout`：版心中段的排法。`"single"`（默认）一列到底；`"upper"` 书名在上鱼尾之上；
///   `"lower"` 两个鱼尾之间放书名、下鱼尾以下放卷次篇名页码（要 `yuwei: "double"` 且白口）；
///   `"split"` 鱼尾以下对半（上书名、下卷次篇名页码）；`"columns"` 并排两小列（右书名、左卷次
///   篇名页码，版心宽要自己加宽）。`banxin-band-ratio` 是 `"split"` 的分段比例（默认 0.5）。
/// - `title` / `volume` / `pianming`：版心书名、卷次（章节）与篇名。`juan:` 给数字时卷次自动
///   写成「卷 + 汉数字」（`volume` 优先）。`volume: auto` / `juan: auto` 按当前卷题（`=` 级标题）
///   取——前者用标题全文，后者只取标题里的「卷N」；`pianming: auto` 取当前篇题（`==` 级标题）。
///   `auto` 的项按页画在**前景**（背景在正文之前排版，读不到本页标题）。
/// - `page-numbering`：版心页码格式，默认汉字数字 `"一"`。
/// - `xiangbi` / `xiangbi-width`：象鼻（黑口）与宽度比例。
/// - `yuwei-height` / `upper-ratio` / `middle-ratio` / `title-size` / `small-size`：版心细节。
/// - `shuer` / `shuer-side` / `shuer-size`：每页都画的书耳（`guji-shuer` 只画本页）。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`；`inside` 是订口。
///   **必须传 `auto`**（或与 `guji-geometry` 算出的值一致），否则版框与正文会错位。
/// - `ink` / `zhu` / `paper-color`：墨色、朱色（批注 / 圈点 / 句读 / 校勘 / 侧线的默认色）、
///   纸色。`paper-color` 设成 `none` 时页面透明（叠在别的稿子上用），但 PNG 预览会整页发黑。
/// 标题规则（刻本）：标题走 `guji-text` 装盒，**列厚是行送的整数倍**，字格不错位。
#let guji-heading-rule(it, base: 12pt, size: 1.3em, sub-size: 1.15em, after: 0.5em, indent: 0) = {
  let (t, rest) = split-heading(it.body)
  let d = it.at("depth", default: 1)
  let sz = if d <= 1 { size } else { sub-size }
  text(size: base, {
    if indent > 0 { guji-taitou(kind: "space", n: indent) }
    guji-text(t, size: sz)
    box(width: after, height: 0pt)
    in-heading.update(true)
    rest
    in-heading.update(false)
  })
}

#let guji-book(
  paper: "a5",
  font-size: 12pt,
  chars-per-line: 20,
  lines: 8,
  line-pitch: 1.8,
  font: guji-fonts,
  lang: "zh",
  region: "TW",
  punctuation: "none",
  judou-color: auto,
  frame: "double",
  frame-stroke: 1pt,
  frame-inner-stroke: 0.4pt,
  frame-gap: 1.5pt,
  frame-pad: 0pt,
  rules: true,
  rule-stroke: 0.4pt,
  rule-color: black,
  jiehang: auto,
  banxin: true,
  banxin-side: "auto",
  banxin-width: 1.5,
  banxin-layout: "single",
  banxin-band-ratio: 0.5,
  title: none,
  volume: none,
  pianming: none,
  juan: none,
  page-numbering: "一",
  page-offset: 0,
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
  shuer: none,
  shuer-side: "auto",
  shuer-size: 0.5em,
  margin: auto,
  ink: black,
  zhu: guji-zhu-default,
  paper-color: white,
  body,
) = {
  let page-size = if type(paper) == str {
    let (w, h) = papers.at(paper)
    (w * 1mm, h * 1mm)
  } else {
    paper
  }
  // 版框各型：单边时内外线重合（gap = 0）。
  let gap = if frame == "single" { 0pt } else { frame-gap }
  // 版心：字符串值决定象鼻（黑口 / 白口）。
  let has-bx = banxin != false and banxin != none
  let (xb, xbw) = if type(banxin) == str {
    if banxin == "baikou" {
      (false, 0)
    } else if banxin == "xiheikou" {
      (true, 0.22)
    } else if banxin == "daheikou" {
      (true, 0.7)
    } else {
      panic("guji-book: banxin 只能是 true / false / \"baikou\" / \"xiheikou\" / \"daheikou\"")
    }
  } else {
    (xiangbi, xiangbi-width)
  }
  // 界行：乌丝栏 / 朱丝栏 / 无界行。
  let (has-rules, rc) = if jiehang == auto {
    (rules, rule-color)
  } else if jiehang == "wu" {
    (true, black)
  } else if jiehang == "zhu" {
    (true, zhu)
  } else if jiehang == none {
    (false, rule-color)
  } else {
    panic("guji-book: jiehang 只能是 auto / \"wu\" / \"zhu\" / none")
  }
  // 卷次（章节）：给了内容就用内容；`juan:` 给数字写成「卷N」；`auto` 按当前卷题（`=` 级标题）
  // 取——`volume: auto` 用标题全文，`juan: auto` 只取标题里的「卷N」（取不到就用全文）。
  // 篇名同理：`pianming: auto` 取当前篇题（`==` 级标题）。`auto` 的两项画在**前景**（见下）。
  let vol-static = if volume != none and volume != auto {
    volume
  } else if juan != none and juan != auto {
    [卷#guji-hansu(juan)]
  } else {
    none
  }
  let vol-auto = if vol-static != none {
    none
  } else if volume == auto {
    "heading"
  } else if juan == auto {
    "juan"
  } else {
    none
  }
  let pm-static = if pianming != none and pianming != auto { pianming } else { none }
  let pm-auto = pianming == auto
  let g = guji-geometry(
    size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    banxin-width: banxin-width,
    frame-pad: frame-pad,
    frame-gap: gap,
    page: page-size,
    banxin: has-bx,
    banxin-side: banxin-side,
  )
  let m = if margin == auto { g.margin } else { margin }
  let gg = g + (margin: m)

  // 眉批的下缘落在**外粗框的外缘**上（内缘 + 双边间距 + 外框线宽）。
  guji-frame-top.update(m.top - frame-pad - gap - frame-stroke)
  guji-frame-bottom.update(m.top + g.h + frame-pad + gap + frame-stroke)
  // 白文印的字色跟着纸色走（透明纸按白算）。
  guji-paper.update(if paper-color == none { white } else { paper-color })
  // 朱色（批注 / 圈点 / 句读 / 校勘 / 侧线的默认色）。
  guji-zhu.update(zhu)
  // 标点模式与夹注句读样式（`guji-jiazhu` 要读：夹注在 context 里排，外层 show 规则够不到）。
  guji-punct-mode.update(punctuation)
  guji-punct-judou.update((color: judou-color, size: 0.32em))
  // 版面几何（旁批、跨列续注、书耳、题签、栏外校语要读）。
  guji-geom.update(gg)
  // 行长边界（可断夹注要读：古籍版心不等于「页面减页边距」）。
  line-box.update((top: m.top, bottom: m.top + g.h))

  set page(
    width: page-size.at(0),
    height: page-size.at(1),
    margin: m,
    binding: right,
    fill: paper-color,
    background: guji-page-bg(
      g,
      margin: m,
      frame: frame,
      frame-stroke: frame-stroke,
      frame-inner-stroke: frame-inner-stroke,
      rules: has-rules,
      rule-stroke: rule-stroke,
      rule-color: rc,
      banxin: has-bx,
      banxin-side: banxin-side,
      banxin-layout: banxin-layout,
      banxin-band-ratio: banxin-band-ratio,
      title: title,
      volume: vol-static,
      pianming: pm-static,
      page-numbering: page-numbering,
      page-offset: page-offset,
      xiangbi: xb,
      xiangbi-width: xbw,
      yuwei: yuwei,
      yuwei-height: yuwei-height,
      upper-ratio: upper-ratio,
      middle-ratio: middle-ratio,
      title-size: title-size,
      small-size: small-size,
    ),
    foreground: context {
      // 钤印、书耳、题签画在正文之上（印泥压字；书耳、题签在版框之外）。前景是横排坐标系。
      // （背景在正文之前排版，读不到正文里登记的东西，所以这些都放前景。）
      //
      // 登记项用 `query` 取（`metadata` + 标签）：与文档顺序无关，正文里任意位置登记都出印。
      let pg = here().page()
      let seals = query(<guji-seal>).map(e => e.value)
      // `page: "last"` 在**前景里**解析：登记处解析不到 `counter(page).final()`。
      // 注意 `final()` 返回的是**数组**（页码计数器的各层），要取第一层。
      let last = if seals.filter(s => s.page == "last").len() > 0 { counter(page).final().first() } else { none }
      let mine = seals.filter(s => (if s.page == "last" { last } else { s.page }) == pg)
      let furn = query(<guji-furniture>).map(e => e.value).filter(it => it.page == pg)
      // 目录两带之间的分隔线：本页各条目起点的纵坐标（同一带内相同，两带各一个值），
      // 取下栏起点减去半个栏间距。`toc` 把条目起点与栏间距登记成 `<tategaki-toc-entry>` /
      // `<tategaki-toc-info>`。
      let toc-ys = query(<tategaki-toc-entry>)
        .map(e => e.location())
        .filter(l => l.page() == pg)
        .map(l => l.position().y)
      let toc-info = query(<tategaki-toc-info>).map(e => e.value)
      let has-toc = toc-ys.len() > 0 and toc-info.len() > 0
      // 版心里随页变化的部分（卷次 / 篇名）：背景在正文之前排版，读不到本页的标题，所以这两项
      // 画在前景；定位与背景共用 `guji-banxin-plan`，不会错开。
      let (bx-vol, bx-pm, bx-parts) = if has-bx and (vol-auto != none or pm-auto) {
        let h1 = if vol-auto != none { guji-heading-at(1) } else { "" }
        let h2 = if pm-auto { guji-heading-at(2) } else { "" }
        let v = if h1 == "" {
          none
        } else if vol-auto == "juan" {
          let hit = h1.match(regex("卷[〇零一二三四五六七八九十百千]+"))
          if hit != none { hit.text } else { h1 }
        } else {
          h1
        }
        let parts = ()
        if vol-auto != none and v != none { parts.push("volume") }
        if pm-auto and h2 != "" { parts.push("pianming") }
        (v, if h2 == "" { none } else { h2 }, parts)
      } else {
        (none, none, ())
      }
      let dyn-bx = bx-parts.len() > 0
      if mine.len() > 0 or furn.len() > 0 or shuer != none or has-toc or dyn-bx {
        let f = guji-frame-now(g, margin: m, banxin: has-bx, banxin-side: banxin-side)
        block(width: 100%, height: 100%, {
          set text(writing-mode: "horizontal-tb")
          if dyn-bx {
            // 背景里的 `em` 是页面默认字号；版心的尺寸参数要按正文字号解析。
            let em-abs = l => l / 1em * g.size
            let bx = if f.side == "left" { f.xl - f.bw } else { f.xr }
            guji-banxin(
              x: bx,
              y: f.fy0,
              w: f.bw,
              h: f.fy1 - f.fy0,
              title: title,
              volume: if vol-static != none { vol-static } else { bx-vol },
              pianming: if pm-static != none { pm-static } else { bx-pm },
              page-number: none,
              layout: banxin-layout,
              band-ratio: banxin-band-ratio,
              xiangbi: xb,
              xiangbi-width: xbw,
              yuwei: yuwei,
              yuwei-height: em-abs(yuwei-height),
              upper-ratio: upper-ratio,
              middle-ratio: middle-ratio,
              title-size: em-abs(title-size),
              small-size: em-abs(small-size),
              unit: g.size,
              parts: bx-parts,
            )
          }
          if shuer != none {
            let sd = if shuer-side == "auto" {
              if f.side == "left" { "right" } else { "left" }
            } else {
              shuer-side
            }
            guji-shuer-at(f, g, shuer, side: sd, size: guji-abs(shuer-size), pad: guji-abs(0.15em))
          }
          for it in furn {
            if it.kind == "shuer" {
              let sd = if it.side == "auto" {
                if f.side == "left" { "right" } else { "left" }
              } else {
                it.side
              }
              guji-shuer-at(f, g, it.body, side: sd, size: it.size, stroke: it.stroke, pad: it.pad, fill: it.fill)
            } else {
              place(top + left, dx: it.x, dy: it.y, it.body)
            }
          }
          // 目录两带之间的分隔线：按**版框内缘**画满（与界行一样顶格），不按两带内容的范围。
          // 位置 = 各带的行首（`toc` 登记的 `<tategaki-toc-entry>`，同一带内相同）减去半个栏间距。
          // 只在相邻两带**都排了条目**时画：目录末页只排了一带，`calc.max` 会把线画进上栏里
          // （实测末页线在 70.5pt，上栏标题从 66.7pt 起）。
          if has-toc {
            let bands = toc-ys.sorted().fold((), (acc, y) => {
              if acc.len() == 0 { acc + (y,) } else if y - acc.last() > 1pt { acc + (y,) } else { acc }
            })
            for i in range(1, bands.len()) {
              place(
                top + left,
                dx: f.fx0,
                dy: bands.at(i) - toc-info.first().gutter / 2,
                line(length: f.fx1 - f.fx0, stroke: 0.4pt + black),
              )
            }
          }
          for s in mine {
            place(
              top + left,
              dx: f.fx0 + s.x - s.dy,
              dy: f.fy0 + s.y + s.dx,
              guji-seal-face(
                s.content,
                kind: s.kind,
                size: s.size,
                cols: s.cols,
                rows: s.rows,
                preset: s.preset,
                color: s.color,
                paper: if s.text-color == auto { guji-paper.get() } else { s.text-color },
              ),
            )
          }
        })
      }
    },
  )

  set text(
    font: font,
    lang: lang,
    region: region,
    size: font-size,
    writing-mode: "vertical-rl",
    // 刻本没有标点挤压：全角标点一律整格。
    punct-adjust: "solid",
    fill: ink,
  )
  // par(spacing) 是段间「总」间距，设成与 leading 相等即「段间也是同样的行送」。
  // justify 关掉：古籍按字格排，列排不满时留白，不拉伸字距（否则夹注把列挤短时，
  // 内核会把剩下的字拉开，字格就乱了）。
  set par(
    leading: g.lead,
    justify: false,
    spacing: g.lead,
    first-line-indent: 0pt,
  )

  // 标题（`= ` 卷题 / `== ` 篇题）与圈号：装在标点模式之前。
  show heading: it => guji-heading-rule(it, base: font-size)
  show: circle-rule.with(color: zhu)

  // 中西文之间的空格按**半角**（0.5em）排：竖排里 ASCII 空格的沿行推进量是整格（实测 1em），
  // 中西文之间留整格太宽。只动「汉字 ↔ 西文」两侧的空格，西文词与词之间的空格不变。
  show regex("[\u{4E00}-\u{9FFF}\u{3400}-\u{4DBF}] [\u{0021}-\u{007E}]|[\u{0021}-\u{007E}] [\u{4E00}-\u{9FFF}\u{3400}-\u{4DBF}]"): it => {
    let cs = it.text.clusters()
    cs.at(0) + h(0.5em) + cs.at(2)
  }

  // 标点模式。`show` 规则只作用于**同一个块内**后续的内容：装在 `if` 块里（块内没有后续
  // 内容）不会外泄——旧实现就是这样写的，三个模式全都没生效。所以 `body` 要放在各自的块里。
  //
  // 书名号规则必须装在标点模式**之后**：同一条文本上有多条正则 show 规则时，后定义的规则
  // 先匹配（实测），句读模式会把 `《》` 丢掉，书名号就换不成波浪线了。
  if punctuation == "none" {
    show regex("[。，、；：？！「」『』《》〈〉（）【】〔〕〖〗﹁﹂﹃﹄︽︾︵︶︻︼“”‘’—…·]"): it => none
    show: shuming-rule.with(enable: true, color: zhu)
    body
  } else if punctuation == "judou" {
    show: guji-judou.with(color: judou-color)
    show: shuming-rule.with(enable: true, color: zhu)
    body
  } else {
    show: shuming-rule.with(enable: true, color: zhu)
    body
  }
}

// ───────────────────────── 源文档标记 ─────────────────────────

/// 源文档标记（见 `source-marks`）。
///
/// - `note-size`：夹注字号（两小列各占半格）。
/// - `note-bracket`：夹注首尾括弧；刻本默认不加。
/// - 夹注两小列**齐头**（`row-align: "start"`，古籍夹注体例）；放不下时按「本列剩余」切段
///   （`inline-note` 按列切段、段间由行分割器断行），每段内先右小列、后左小列。
/// - `xian-color`：专名号颜色，默认与句读同色（朱）。
/// - `colors`：五类标记的设色（见 `siku-colors`），`none` 保持单色。
#let guji-marks(
  note-size: 0.5em,
  note-bracket: none,
  quote-cells: 3,
  xian-color: guji-zhu-default,
  colors: none,
) = source-marks(
  note: (b) => as-note({
    // 纯文字注：两小列**居中**；放不下时按本列剩余切段、段间由行分割器换列（不另起一列）。
    // 带行内标记（专名号等）的注：按字组切段，标记跟着它所属的字走。
    let s = if type(b) == str {
      b
    } else if type(b) == content and b.has("text") {
      b.text
    } else {
      none
    }
    if s != none {
      inline-note(
        s,
        size: note-size,
        bracket: note-bracket,
        breakable: true,
        row-align: "start",
        zero-width: guji-punct-chars,
      )
    } else {
      // 带行内标记（专名号等）的注：按字组切分，既可断到下一列，又保留标记。
      inline-note(
        b,
        size: note-size,
        bracket: note-bracket,
        breakable: true,
        row-align: "start",
        units: guji-atoms(b).map(g => g.join()),
        zero-width: guji-punct-chars,
      )
    }
  }),
  quote: (b) => quote-block(b, cells: quote-cells),
  xian: (b) => xian-mark(b, color: xian-color),
  colors: colors,
)
