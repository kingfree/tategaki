//! 古籍（线装书）版式预设。
//!
//! 在 `tategaki` 的竖排内核之上，用**纯用户态**原语复刻线装书版式：
//!
//! - `guji-book`：竖排大字正文模板（版框、界行/乌丝栏、版心、天头地脚、句读模式）
//! - `guji-jiazhu`：夹注（行内双行小注，带小括号）
//! - `guji-judou`：句读（句读号做成小字，落在上一字右下，不占整格）
//! - `guji-meipi`：眉批（天头小字批注，与正文列对齐）
//! - `guji-seal` / `guji-seal-at`：朱文 / 白文方印（可钤在页面任意位置）
//!
//! 几何模型（内核在转置坐标系里排版，页面层把整个区域顺时针转 90°）：
//! 正文区在页面上的宽 = `列数 × 行送 − (行送 − 字号)`（第 0 列贴右缘，最后一列的
//! 行间空隙落在左缘外），高 = `每列字数 × 字号`。版框、界行、版心都按这个模型
//! 画在**页面背景**里（背景是横排坐标系，原点 = 页面左上角），所以界行与实际列位
//! 严格对齐。
//!
//! ```typst
//! #import "@preview/tategaki:0.1.0": guji-book, guji-jiazhu, guji-judou
//! #show: guji-book.with(chars-per-line: 20, lines: 8, title: [金剛經], volume: [卷一])
//! 如是我聞#guji-jiazhu[一時佛在舍衛國祇樹給孤獨園][與大比丘眾千二百五十人俱]一時佛在舍衛國。
//! ```

// 说明：这里**不**导入 `core.typ` 的 `punct-shift` 与 `inline-note`：
//
// - `punct-shift` 用了 typst 没有的 `regex-escape`，一调用就报错（见 `guji-punct-shift`）。
// - `inline-note` 把两小列各自 `align(center + top, …)`，两列不等长时短列会**居中**；
//   古籍夹注要**齐头**（两小列同时起头），所以夹注在本地重排（见 `guji-jiazhu`）。
#import "../core.typ": papers, split-2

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

// ───────────────────────── 几何 ─────────────────────────

/// 版面几何：由字号、行款、版心宽、纸张算出正文区、版框与页边距。
///
/// - `size`：正文字号（1zw）。
/// - `chars-per-line`：行款「每列字数」。
/// - `lines`：行款「每半叶列数」（不含版心）。
/// - `line-pitch`：行送，单位 zw（列距 = 行送 × 字号）。
/// - `banxin-width`：版心宽，单位 zw。
/// - `frame-pad`：版框上下留白。
/// - `frame-gap`：四周双边的内外线间距。
/// - `page`：`(宽, 高)`。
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
) = {
  let (pw, ph) = page
  let pitch = line-pitch * size
  let lead = pitch - size
  let w = lines * pitch - lead // 正文区宽（页面 x 方向）
  let h = chars-per-line * size // 正文区高（页面 y 方向）
  let bw = banxin-width * size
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
    margin: (top: top, bottom: bottom, inside: inside, outside: outside),
  )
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

/// 在（横排的）页面背景里画一小段竖排文字。
///
/// 背景/前景是横排坐标系，没有页面层的顺时针 90° 旋转；竖排内核产出的转置帧
/// 在这里会被转成侧躺，所以顺时针转 90° 把它转正（`reflow` 让旋转后的外框参与布局）。
#let guji-vtext(body, size: 1em, fill: black) = rotate(
  90deg,
  reflow: true,
  text(dir: ttb, size: size, fill: fill, body),
)

/// 版心：书口侧的一列，含象鼻、鱼尾、书名、卷次、页码。
///
/// - `x` / `y`：版心列的左上角（页面坐标）。
/// - `w` / `h`：版心列的宽高。
/// - `title` / `volume`：书名与卷次（竖排小字）。
/// - `page-number`：页码内容（已经格式化好的字符串或内容）。
/// - `xiangbi` / `xiangbi-width`：象鼻（黑口）与它的宽度（占版心宽的比例）。
/// - `yuwei`：`"upper"` 单鱼尾、`"double"` 双鱼尾、`none` 无鱼尾。
/// - `yuwei-height`：鱼尾高。
/// - `upper-ratio` / `middle-ratio`：版心上比 / 中比（占版心高的比例）。
/// - `title-size` / `small-size`：书名与卷次、页码的字号。
#let guji-banxin(
  x: 0pt,
  y: 0pt,
  w: 1em,
  h: 10em,
  title: none,
  volume: none,
  page-number: none,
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
  let yh = calc.min(yuwei-height, h * 0.2)
  let y-a = y + upper-ratio * h // 上段下缘 = 上鱼尾下缘
  let y-b = y + (upper-ratio + middle-ratio) * h // 中段下缘 = 下鱼尾上缘
  let y-a-top = y-a - yh // 上鱼尾上缘
  let xw = w * xiangbi-width
  let xb = x + (w - xw) / 2
  let items = ()

  // 象鼻（上）：上栏到上鱼尾之间的一道黑线。
  if xiangbi and y-a-top > y {
    items.push(place(alignment.top + alignment.left, dx: xb, dy: y, rect(width: xw, height: y-a-top - y, fill: black)))
  }
  // 上鱼尾：缺口朝下。
  if yuwei != none {
    items.push(place(alignment.top + alignment.left, dx: x, dy: y-a-top, guji-yuwei(w, yh, notch: "bottom")))
  }
  // 中段：书名（居上）、卷次（居中）、页码（贴下缘）。
  let mid-top = y-a
  let mid-bottom = if yuwei == "double" { y-b } else { y + h }
  if title != none {
    let t = guji-vtext(title, size: title-size)
    items.push(place(alignment.top + alignment.left, dx: x + (w - title-size) / 2, dy: mid-top + 0.15 * unit, t))
  }
  if volume != none {
    let v = guji-vtext(volume, size: small-size)
    let vh = measure(v).height
    let vy = if title != none {
      mid-top + 0.15 * unit + measure(guji-vtext(title, size: title-size)).height + 0.5 * unit
    } else {
      mid-top + 0.3 * unit
    }
    items.push(place(alignment.top + alignment.left, dx: x + (w - small-size) / 2, dy: calc.min(vy, mid-bottom - vh - 0.2 * unit), v))
  }
  if page-number != none {
    let p = guji-vtext(page-number, size: small-size)
    let ph = measure(p).height
    items.push(place(alignment.top + alignment.left, dx: x + (w - small-size) / 2, dy: mid-bottom - ph - 0.25 * unit, p))
  }
  // 下鱼尾：缺口朝上；象鼻（下）：下鱼尾到下栏之间。
  if yuwei == "double" {
    items.push(place(alignment.top + alignment.left, dx: x, dy: y-b, guji-yuwei(w, yh, notch: "top")))
    if xiangbi and y + h > y-b + yh {
      items.push(place(
        alignment.top + alignment.left,
        dx: xb,
        dy: y-b + yh,
        rect(width: xw, height: y + h - (y-b + yh), fill: black),
      ))
    }
  } else if xiangbi and y + h > y-b {
    items.push(place(alignment.top + alignment.left, dx: xb, dy: y-b, rect(width: xw, height: y + h - y-b, fill: black)))
  }
  items.join()
}

// ───────────────────────── 页面背景 ─────────────────────────

/// 页面背景：版框（四周双边／单边）、界行（乌丝栏／朱丝栏）、版心。
///
/// 全部用 `place` 画在铺满整页的 `block` 里，坐标系 = 页面坐标（左上角为原点）。
/// 位置按行送从版心右缘向左推：`x_k = 正文区右缘 + 行间空隙/2 − k × 行送`，
/// 与内核实际排出的列位逐列对齐。
///
/// - `g`：`guji-geometry` 的结果。
/// - `margin`：实际使用的页边距 `(top:, bottom:, inside:, outside:)`。
/// - `frame`：`"double"` 四周双边、`"single"` 单边、`none` 不画。
/// - `rules` / `rule-stroke` / `rule-color`：界行开关、线型、颜色（红 = 朱丝栏）。
/// - `banxin` / `banxin-side`：版心开关与位置（`"auto"` 奇偶页镜像到书口侧）。
/// - 其余参数透传给 `guji-banxin`。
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
  title: none,
  volume: none,
  page-numbering: "一",
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
) = context {
  let p = counter(page).get().first()
  let odd = calc.odd(p)
  let m = margin
  // 右綴じ：奇数页订口在右、书口在左；偶数页相反（与 typst 的 binding: right 一致）。
  let ml = if odd { m.outside } else { m.inside }
  let mr = if odd { m.inside } else { m.outside }
  let side = if banxin-side == "auto" {
    if odd { "left" } else { "right" }
  } else {
    banxin-side
  }
  let left = if side == "left" { "outside" } else { "inside" }

  let size = g.size
  let pitch = g.pitch
  let lead = g.lead
  let n = int(calc.round((g.w + lead) / pitch))
  let bw = if banxin { g.bw } else { 0pt }
  // 正文区（列格）在页面上的范围。
  let xr = ml + g.w + lead / 2 // 第 0 列的右格线
  let xl = xr - n * pitch // 最后一列的左格线
  let fy0 = m.top - g.pad
  let fy1 = m.top + g.h + g.pad
  // 版框内缘：正文列格 + 版心。
  let fx0 = if side == "left" { xl - bw } else { xl }
  let fx1 = if side == "left" { xr } else { xr + bw }

  block(width: 100%, height: 100%, {
    // 版框：外粗内细（四周双边）或单线。
    if frame != none {
      let outer = frame-stroke + black
      place(
        alignment.top + alignment.left,
        dx: fx0 - g.gap,
        dy: fy0 - g.gap,
        rect(width: fx1 - fx0 + 2 * g.gap, height: fy1 - fy0 + 2 * g.gap, stroke: outer),
      )
      if frame == "double" {
        place(
          alignment.top + alignment.left,
          dx: fx0,
          dy: fy0,
          rect(width: fx1 - fx0, height: fy1 - fy0, stroke: frame-inner-stroke + black),
        )
      }
    }
    // 界行：列与列之间的细竖线（含正文区两条边线）。
    if rules {
      for k in range(0, n + 1) {
        place(
          alignment.top + alignment.left,
          dx: xr - k * pitch,
          dy: fy0,
          line(angle: 90deg, length: fy1 - fy0, stroke: rule-stroke + rule-color),
        )
      }
    }
    // 版心：书口侧一列。
    if banxin {
      let bx = if side == "left" { xl - bw } else { xr }
      // 背景里的 `em` 是页面默认字号；版心的尺寸参数要按正文字号解析。
      let em-abs = l => l / 1em * g.size
      guji-banxin(
        x: bx,
        y: fy0,
        w: bw,
        h: fy1 - fy0,
        title: title,
        volume: volume,
        page-number: counter(page).display(page-numbering),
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

// ───────────────────────── 标点位置校正 ─────────────────────────

/// 标点位移表（**默认不启用**，见 `guji-book` 的 `punct-fix`）。
///
/// 竖排内核把正立字形逆时针转 90° 排进转置坐标系，页面层再把整个区域顺时针转 90°，
/// 所以横排里落在字面框**左下**的点号（。、，；：？！）落到页面上正好是本格的
/// **右上**——也就是上一字的右下，正是竖排该在的位置；带 `vert` 字形的字体（Noto
/// Serif CJK TC 等）由 rustybuzz 直接换竖排字形。**实测两种字体都不需要再位移**
/// （KaiTi：墨迹中心在本格右缘内 0.26em、顶边下 0.26em；Noto TC：按 CNS 惯例居中）。
///
/// 这张表留给「内核没有旋转、点号仍停在左下」的特殊字体：把点号沿行上移半格、
/// 往页面右移半格。坐标系是**转置空间**（`dx` 沿行向下，`dy` 向页面左），单位 em。
#let guji-punct-shifts = (
  "。": (-0.5, -0.5),
  "，": (-0.5, -0.5),
  "、": (-0.5, -0.5),
  "；": (-0.5, -0.5),
  "：": (-0.5, -0.5),
  "？": (-0.5, -0.5),
  "！": (-0.5, -0.5),
)

/// 标点位置校正（本地实现，替代 `core.typ` 的 `punct-shift`）。
///
/// `core.typ` 的版本用了 `regex-escape`，而 typst 只有 `regex`，所以一调用就报
/// `unknown variable regex-escape`。这里改成「一次正则 + 查表」。
///
/// 另外两个坑：
///
/// - 裸的 `move` 在竖排行内会被当成**块级**元素，标点会被挤到下一列（实测：一个
///   裸 `move` 会另起一列）。所以必须包进 `box`。
/// - 包进 `box` 之后，盒内那一行的**行末标点会被内核压缩**（实测 advance 从 1em
///   变成 0.5em），后面的字会整体上移半格。所以盒宽要显式写成标点的自然宽度。
///
/// 代价：被包住的标点不再参与内核的 CLReq 标点挤压与禁则（行首/行末约物处理）。
///
/// - `shifts`：字典，键是单个字符，值是 `(dx, dy)`，单位 em（转置空间）。
/// - `body`：作用域内剩余内容。
#let guji-punct-shift(shifts, body) = {
  let keys = shifts.keys().join()
  if keys == "" {
    body
  } else {
    show regex("[" + keys + "]"): it => context {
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

// ───────────────────────── 夹注 ─────────────────────────

/// 夹注：行内双行小注（两小列各 1/2 字号，并排于一行之内），带小括号。
///
/// 构造：两小列用 `stack(dir: ttb, …)` 并排（竖排里 ttb 堆叠 = 跨行方向，所以第一项
/// 在**右**、第二项在**左**，先右后左）；首尾各一个 2 倍注文字号的括弧（（ ），落到
/// 页面上是 ︵ ︶）；整块是一个不可断的 `box`，`baseline: 50%` 让它骑在行的中心轴上，
/// 厚度正好 1em，不撑厚行。
///
/// **两小列齐头**：`core.typ` 的 `inline-note` 给每列套了 `align(center + top, …)`，
/// 两列不等长时短列会沿行方向**居中**（实测：短列中心对齐长列中心）。古籍夹注要
/// 齐头（两列同时起头、短列早收），所以这里不用 `inline-note`，直接用
/// `stack(dir: ttb, 列1, 列2)`——实测这样两列在行的起点对齐。
///
/// - `right`：右小列（先读）。给**字符串**（或单个 `text` 元素的 content，`[…]` 也算）
///   时按禁则在最接近一半处拆成两小列；给其它 content 时整段放右小列。
/// - 第二个位置参数（可选）：左小列（后读）。给了就不再自动拆。
/// - `size`：小注字号，默认正文的一半。
/// - `bracket`：是否加小括号。
/// - `fill`：小注颜色。
///
/// 夹注是一个**不可断**的行内盒：一列排不下时会整体移到下一列，行末留白
/// （内核没有「跨列流动」的原语，这是已知局限）。夹注的长度不是整数格，
/// 夹注之后的正文会跟着偏移——这是刻本夹注的真实样子。
#let guji-jiazhu(right, ..rest) = {
  let left = rest.pos().at(0, default: none)
  let named = rest.named()
  let size = named.at("size", default: 0.5em)
  let fill = named.at("fill", default: black)
  let bracket = named.at("bracket", default: true)
  // content → str：只有单个 text 元素才有 `.text` 字段。
  let as-str = c => {
    if type(c) == str { c } else if type(c) == content and c.has("text") { c.text } else { none }
  }
  let (c1, c2) = if left != none {
    (right, left)
  } else {
    let s = as-str(right)
    if s == none {
      (right, none)
    } else {
      let (a, b) = split-2(s)
      (a, if b == "" { none } else { b })
    }
  }
  let col = c => text(size: size, fill: fill, c)
  box(baseline: 50%, {
    set par(justify: false, first-line-indent: 0em)
    if bracket {
      set text(size: 2 * size)
      "（"
    }
    if c2 == none {
      col(c1)
    } else {
      // stack 必须单独包一层 box：直接放在外层 box 里时它会变成**块级**元素，
      // 把括弧挤成三「行」（实测括弧跑到相邻两列去了）。包一层 box 就是行内元素。
      // 这层 box 的 baseline 也要写 50%：stack 没有基线，默认基线落在盒顶，
      // 两小列会整体吊在行轴的页面左侧（实测偏了 0.75em），不在列的中央。
      box(baseline: 50%, stack(dir: ttb, col(c1), col(c2)))
    }
    if bracket {
      set text(size: 2 * size)
      "）"
    }
  })
}

// ───────────────────────── 句读 ─────────────────────────

/// 句读标记：一个小圈（句）或一个小点（读），零宽，落在上一字的右下。
///
/// 竖排里「上一字的右下」在转置坐标系里是：沿行**往上** 0.15em（回到上一格的底部），
/// 跨行方向从列的**右格线**往左 0.20em（还在本格内，不挤进栏间）。实测（12pt 样张，
/// 200ppi）：圈心落在上一格底边上方 0.15em、列右格线内侧 0.20em，正是刻本句读的位置。
///
/// 盒宽为 0，所以不占整格，也不影响列内的字数。
///
/// - `kind`：`"circle"` 句号（小圈）／`"dot"` 读号（小点）。
/// - `size`：圈的外径（默认 0.32em）；读号的半径是它的 0.34 倍。
/// - `color` / `stroke`：颜色与圈线粗。
#let guji-judou-mark(kind: "circle", size: 0.32em, color: red, stroke: 0.045em) = box(
  width: 0pt,
  height: 1em,
  baseline: 0.5em,
  move(
    dx: -0.15em - size / 2,
    dy: 0.20em - size / 2,
    if kind == "dot" {
      circle(radius: size * 0.34, fill: color)
    } else {
      circle(radius: size / 2, stroke: stroke + color)
    },
  ),
)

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
/// - `color`：句读颜色，默认朱红（朱笔句读）。
/// - `size`：标记大小。
/// - `drop`：成对标点（引号、书名号、括号）在句读模式下丢弃（传统句读不用引号）。
#let guji-judou(body, color: red, size: 0.32em, drop: true) = {
  show regex("[。？！]"): it => guji-judou-mark(kind: "circle", size: size, color: color)
  show regex("[，、；：]"): it => guji-judou-mark(kind: "dot", size: size, color: color)
  if drop {
    show regex("[「」『』《》〈〉（）【】﹁﹂﹃﹄︽︾︵︶︻︼“”‘’—…·]"): it => none
  }
  body
}

// ───────────────────────── 眉批 ─────────────────────────

/// 版框**外缘**上边的页面 y 坐标（`guji-book` 写入，`guji-meipi` 读取）。
///
/// 写的是外粗框的外缘（含线宽），所以眉批的下缘落在外框线上方，不会压到框线。
#let guji-frame-top = state("guji-frame-top", none)

/// 纸色（`guji-book` 写入，`guji-seal` 的白文用它做字色）。
#let guji-paper = state("guji-paper", white)

/// 眉批：天头的小字批注，与所在正文列对齐。
///
/// 写成行内零宽盒：不占行内位置，用 `here().position()` 取锚点的页面坐标，
/// 再用 `place` 把批注挪到版框上缘之上、同一列的列轴上。
///
/// - `body`：批注内容（竖排小字）。
/// - `size`：批注字号。
/// - `color`：批注颜色，默认朱红。
/// - `frame-top`：批注下缘的页面 y 坐标；`auto` 时读 `guji-book` 写入的版框外缘。
/// - `gap`：批注下缘与版框外缘之间再留的空白（默认 0.2em，免得贴着框线）。
///
/// 需要 `guji-book`（或显式给 `frame-top`）。批注要短：超过天头高度会压到版框上。
#let guji-meipi(body, size: 0.5em, color: red, frame-top: auto, gap: 0.2em) = box(
  width: 0pt,
  height: 1em,
  baseline: 0.5em,
  context {
    let ty = if frame-top == auto {
      let t = guji-frame-top.get()
      if t == none { panic("guji-meipi 需要 guji-book，或显式给出 frame-top 参数") }
      t
    } else {
      frame-top
    }
    let p = here().position()
    let note = text(size: size, fill: color, body)
    let len = measure(note).width
    // place 的坐标系是行内盒的转置坐标系：dx 沿行向下，dy 向页面左；
    // right = 行内最大 x（批注的页面下缘），top = 最小 y（批注的页面右缘）。
    place(
      alignment.right + alignment.top,
      dx: ty - gap - p.y,
      dy: 0.5em - size / 2,
      box(width: len, note),
    )
  },
)

// ───────────────────────── 印章 ─────────────────────────

/// 方印：朱文（红框红字）或白文（红底白字）。
///
/// - `content`：印文，按传统读法自右向左、自上而下排成 `cols` 列。
/// - `kind`：`"zhuwen"` 朱文（红框红字）／`"baiwen"` 白文（红底白字）。
/// - `size`：印面边长。
/// - `cols`：印文列数（2 字一行则 2 列 2 行）。
/// - `color`：印泥颜色。
/// - `text-color`：白文的字色（朱文不用）。`auto` 时读 `guji-book` 写入的纸色。
/// - `inline`：`true` 时包成行内可用的正立盒（竖排正文里内联用）。
#let guji-seal(
  content,
  kind: "zhuwen",
  size: 2.4cm,
  cols: 2,
  color: rgb("#C8102E"),
  text-color: auto,
  inline: false,
) = context {
  let tc = if text-color == auto { guji-paper.get() } else { text-color }
  let ink = if kind == "baiwen" { tc } else { color }
  let chars = if type(content) == str { content.clusters() } else { () }
  let rows = int(calc.ceil(chars.len() / cols))
  let cell = size / calc.max(cols, rows)
  let fs = cell * 0.82
  let pad = size * 0.06
  let inner = size - 2 * pad
  let cells = ()
  for i in range(chars.len()) {
    let c = chars.at(i)
    let col = int(calc.floor(i / rows)) // 自右向左
    let row = calc.rem(i, rows) // 自上而下
    cells.push(place(
      alignment.top + alignment.left,
      dx: pad + inner - (col + 1) * cell,
      dy: pad + row * cell,
      // 印面是横排坐标系（页面坐标），字要正立：显式写 dir: ltr，
      // 免得页面前景继承到正文的 dir: ttb。
      box(width: cell, height: cell, align(center + horizon, text(dir: ltr, size: fs, fill: ink, c))),
    ))
  }
  let face = box(
    width: size,
    height: size,
    if kind == "baiwen" {
      rect(width: size, height: size, fill: color, stroke: none, cells.join())
    } else {
      rect(
        width: size,
        height: size,
        fill: none,
        stroke: size * 0.045 + color,
        cells.join(),
      )
    },
  )
  if inline {
    // 行内盒在竖排里会被页面层顺时针转 90°，这里逆时针转回来，印面才是正的。
    box(rotate(-90deg, reflow: true, face))
  } else {
    face
  }
}

/// 待钤印章列表（`guji-seal-at` 写入，页面前景读取）。
#let guji-seals = state("guji-seals", ())

/// 在页面任意位置钤印（绝对定位，不占正文位置）。
///
/// - `content` / `kind` / `size` / `cols` / `color` / `text-color`：同 `guji-seal`。
/// - `page`：钤在哪一页；`auto` 时取调用处所在页。
/// - `x` / `y`：印面左上角相对**版框内缘左上角**的偏移（`x` 向页面右、`y` 向页面下）。
/// - `dx` / `dy`：额外偏移，沿用转置坐标系的习惯：`dx` 向页面**下**、`dy` 向页面**左**。
///
/// 需要 `guji-book`（它把印章画在页面前景）。写在正文里即可，位置不影响排版。
#let guji-seal-at(
  content,
  kind: "zhuwen",
  size: 2.4cm,
  cols: 2,
  color: rgb("#C8102E"),
  text-color: auto,
  page: auto,
  x: 0pt,
  y: 0pt,
  dx: 0pt,
  dy: 0pt,
) = box(width: 0pt, height: 0pt, baseline: 0pt, context {
  let pg = if page == auto { here().page() } else { page }
  guji-seals.update(s => s + ((
    page: pg,
    x: x,
    y: y,
    dx: dx,
    dy: dy,
    seal: guji-seal(content, kind: kind, size: size, cols: cols, color: color, text-color: text-color),
  ),))
})

// ───────────────────────── 书籍模板 ─────────────────────────

/// 古籍（线装书）版式：竖排大字正文 + 版框 + 界行 + 版心。
///
/// 用 `#show: guji-book.with(...)` 套在整篇文档上。
///
/// - `paper`：纸张，`papers` 里的名字（`"a5"` 等）或 `(宽, 高)` 毫米。
/// - `font-size`：正文大字字号（1zw）。
/// - `chars-per-line`：行款「每列字数」。
/// - `lines`：行款「每半叶列数」（不含版心）。
/// - `line-pitch`：行送，单位 zw；古籍行距较大，默认 1.8。
/// - `font`：字体候选链，默认 `guji-fonts`（楷体优先）。
/// - `lang` / `region`：语言与地区。
/// - `punctuation`：标点模式。`"none"`（默认，白文：去掉全部标点）、`"modern"`
///   （保留现代标点）、`"judou"`（转成句读号）。
/// - `punct-fix`：现代标点模式下额外做标点位移（`guji-punct-shifts`）。**默认 `false`**：
///   内核已经把正立字形转进竖排位置（实测 KaiTi 的句号落在本格右上、Noto TC 按 CNS
///   居中），再位移反而会把点号推出格。只有字体确实没被内核旋转时才打开。
/// - `judou-color`：句读颜色（朱笔）。
/// - `frame`：`"double"` 四周双边、`"single"` 单边、`none` 不画。
/// - `frame-stroke` / `frame-inner-stroke` / `frame-gap` / `frame-pad`：版框线型与留白。
/// - `rules`：是否画界行（乌丝栏）。
/// - `rule-stroke` / `rule-color`：界行线型与颜色（红色即朱丝栏）。
/// - `banxin`：是否画版心。
/// - `banxin-side`：版心位置。`"auto"`（默认）按奇偶页镜像到书口侧，
///   `"left"` / `"right"` 固定在一侧。
/// - `banxin-width`：版心宽，单位 zw。
/// - `title` / `volume`：版心书名与卷次。
/// - `page-numbering`：版心页码格式，默认汉字数字 `"一"`。
/// - `xiangbi` / `xiangbi-width`：象鼻（黑口）与宽度比例。
/// - `yuwei` / `yuwei-height`：鱼尾（`"upper"` / `"double"` / `none`）与高度。
/// - `upper-ratio` / `middle-ratio`：版心上比、中比。
/// - `title-size` / `small-size`：版心书名与卷次、页码字号。
/// - `margin`：`auto` 或 `(top:, bottom:, inside:, outside:)`；`inside` 是订口。
/// - `ink` / `paper-color`：墨色与纸色。`paper-color` 默认 `white`；设成 `none` 时页面
///   透明（叠在别的稿子上用），但 PNG 预览会整页发黑，看图请用 `white`。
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
  punct-fix: false,
  judou-color: red,
  frame: "double",
  frame-stroke: 1pt,
  frame-inner-stroke: 0.4pt,
  frame-gap: 1.5pt,
  frame-pad: 0pt,
  rules: true,
  rule-stroke: 0.4pt,
  rule-color: black,
  banxin: true,
  banxin-side: "auto",
  banxin-width: 1.5,
  title: none,
  volume: none,
  page-numbering: "一",
  xiangbi: true,
  xiangbi-width: 0.3,
  yuwei: "double",
  yuwei-height: 0.9em,
  upper-ratio: 0.26,
  middle-ratio: 0.58,
  title-size: 0.8em,
  small-size: 0.55em,
  margin: auto,
  ink: black,
  paper-color: white,
  body,
) = {
  let page-size = if type(paper) == str {
    let (w, h) = papers.at(paper)
    (w * 1mm, h * 1mm)
  } else {
    paper
  }
  let g = guji-geometry(
    size: font-size,
    chars-per-line: chars-per-line,
    lines: lines,
    line-pitch: line-pitch,
    banxin-width: if banxin { banxin-width } else { 0 },
    frame-pad: frame-pad,
    frame-gap: frame-gap,
    page: page-size,
  )
  let m = if margin == auto { g.margin } else { margin }

  // 眉批的下缘落在**外粗框的外缘**上（内缘 + 双边间距 + 外框线宽）。
  guji-frame-top.update(m.top - frame-pad - frame-gap - frame-stroke)
  // 白文印的字色跟着纸色走（透明纸按白算）。
  guji-paper.update(if paper-color == none { white } else { paper-color })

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
      rules: rules,
      rule-stroke: rule-stroke,
      rule-color: rule-color,
      banxin: banxin,
      banxin-side: banxin-side,
      title: title,
      volume: volume,
      page-numbering: page-numbering,
      xiangbi: xiangbi,
      xiangbi-width: xiangbi-width,
      yuwei: yuwei,
      yuwei-height: yuwei-height,
      upper-ratio: upper-ratio,
      middle-ratio: middle-ratio,
      title-size: title-size,
      small-size: small-size,
    ),
    foreground: context {
      // 钤印画在正文之上（印泥压字）。前景是横排坐标系。
      let pg = here().page()
      let all = guji-seals.get()
      let mine = all.filter(s => s.page == pg)
      if mine.len() > 0 {
        let odd = calc.odd(counter(page).get().first())
        let ml = if odd { m.outside } else { m.inside }
        let xr = ml + g.w + g.lead / 2
        let xl = xr - calc.round((g.w + g.lead) / g.pitch) * g.pitch
        let side = if banxin-side == "auto" {
          if odd { "left" } else { "right" }
        } else {
          banxin-side
        }
        let fx0 = if side == "left" { xl - g.bw } else { xl }
        let fy0 = m.top - g.pad
        block(width: 100%, height: 100%, {
          set text(dir: ltr)
          for s in mine {
            place(alignment.top + alignment.left, dx: fx0 + s.x - s.dy, dy: fy0 + s.y + s.dx, s.seal)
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
    dir: ttb,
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

  // 标点模式。
  if punctuation == "none" {
    show regex("[。，、；：？！「」『』《》〈〉（）【】〔〕〖〗﹁﹂﹃﹄︽︾︵︶︻︼“”‘’—…·]"): it => none
  } else if punctuation == "judou" {
    show: guji-judou.with(color: judou-color)
  } else if punct-fix {
    // 兜底：字体确实没被内核旋转时，把点号挪到右上（见 guji-punct-shifts）。
    show: guji-punct-shift.with(guji-punct-shifts)
  }

  body
}
