//! tategaki generic — 把**任意横排文章**直接改成竖排。
//!
//! 四套预设（`ja-book` / `tw-book` / `zh-book` / `guji-book`）是为特定版式量出来的，
//! 不适合拿来套一篇普通文章：它们强制预设字体链与 `lang` / `region`、用字格反推页边距、
//! 对 `block` / `table` / `grid` / 图片 / 代码块 / 公式 / 多栏没有任何处理——横排文章直接
//! 套进去会出现页面混乱（表格被转置、代码块被打散成竖排列、脚注落到小口侧）与字体异常
//! （拉丁文与等宽字体被 CJK 宋体覆盖、全局縦中横规则命中代码块里的数字）。
//!
//! 本模块提供**一个入口** `tategaki`：默认按日语排版规定（JLReq / JIS X 4051）排，
//! 并且把上面这些坑都堵上。用法只有一行：
//!
//! ```typst
//! #import "tategaki/lib.typ": tategaki
//! #show: tategaki.with(paper: "a5", font-size: 10pt)
//! ```
//!
//! 与 `book` 的分工：`book` 是「字格书」模板（预设用）；`tategaki` 是「横排文章改竖排」
//! 的转换层（通用）。两者共用 `core.typ` 的 `layout-geom` / `page-fore` / `tcy-rule`。

#import "core.typ": layout-geom, page-fore, tcy-rule, tcy-off, upright
#import "presets/ja.typ": ja-heading

/// 竖排 CJK 回退字体链（按日文优先）。
///
/// `tategaki` **保留文档自己的字体**（拉丁文、等宽、无衬线都还是作者的那套），
/// 只在后面追加这条链：正文里的汉字 / 假名 / 标点由它提供竖排字形（`vert` / `vrt2`）。
/// 作者的字体没有竖排字形时也不会出现字形错乱。
#let tategaki-fallbacks = (
  "Harano Aji Mincho",
  "Noto Serif CJK JP",
  "Noto Serif JP",
  "Yu Mincho",
  "Hiragino Mincho ProN",
  "Source Han Serif JP",
  "Noto Serif CJK TC",
  "Noto Serif CJK SC",
  "Noto Serif CJK KR",
  "Noto Sans CJK JP",
)

/// 把任意横排文章改成竖排。
///
/// - `paper` / `font-size` / `chars-per-line` / `lines` / `line-pitch` / `margin`：
///   字格版面参数（`margin: auto` 时按字格反推版心；余幅不足时页边距夹到 0，不会溢出页面）。
///   `font-size` 会**设定**正文字号——字格版面需要一个确定的字号。
/// - `font`：`auto`（默认）= 保留文档自己的字体，只追加 `fallback-fonts`；
///   给了字体链就整条替换。
/// - `lang` / `region`：`auto` = 保留文档自己的；给了就强制（默认按日语排版时传 `"ja"`）。
/// - `punct-adjust`：透传内核的约物宽度策略（`"auto"` 默认 / `"grid"` / `"solid"` / `"half"`）。
/// - `justify`：两端对齐（JLReq 的行末调整），默认 `true`。
/// - `first-line-indent`：段落行頭字下げ，默认 `1em`（JLReq）；`auto` = 保留文档自己的。
/// - `par-spacing`：段间距，`auto` = 与行送相同。
/// - `tcy` / `tcy-digits`：自动縦中横（JLReq 3.2.5：2 位数字）。
///   规则**不会**命中已经正立的块（表格 / 代码 / 公式 / 图题）里的数字。
/// - `heading-style`：`"gyoto"`（默认，行取り見出し，JLReq 4.1.6）/ `"keep"`（保留 typst 默认标题）。
///   （参数名不叫 `heading`：那会遮住 typst 的 `heading` 元素函数，`show heading:` 会退化成文本选择器。）
/// - `upright-kinds`：哪些元素要**在页面上正立**（抵消竖排的 90° 转置）。
///   默认全部开启；传 `(:)` 关闭。表格 / 网格 / 图片 / 代码块 / 块级公式 / 图形 / 分隔线 /
///   图版在竖排书里都应该在页面上正立，否则就是页面混乱。
/// - `flatten-columns`：`true`（默认）把 `#columns(2)[…]` 压成单栏——竖排下多栏会变成
///   「多行」，与作者的本意相反。
/// - `title` / `header` / `header-odd` / `header-even` / `header-mode` / `header-side` /
///   `header-indent` / `number` / `numbering` / `number-side` / `number-indent` /
///   `page-offset`：竖排的柱 / ノンブル（页面前景）。
/// - `body`：正文。
///
/// 已知限制：脚注由内核放在「转置后的页面底」＝物理左缘（竖排书里相当于小口 / ノド 侧的
/// 傍注位置），不是物理页脚；要物理页脚的脚注需要内核改脚注区方向。
#let tategaki(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 40,
  lines: 18,
  line-pitch: 1.7,
  margin: auto,
  font: auto,
  fallback-fonts: tategaki-fallbacks,
  lang: auto,
  region: auto,
  punct-adjust: "auto",
  justify: true,
  first-line-indent: 1em,
  par-spacing: auto,
  tcy: true,
  tcy-digits: 2,
  heading-style: "gyoto",
  upright-kinds: (
    table: true,
    grid: true,
    image: true,
    raw: true,
    math: true,
    shape: true,
    line: true,
    figure: true,
  ),
  flatten-columns: true,
  title: none,
  header: auto,
  header-odd: auto,
  header-even: auto,
  header-mode: "both",
  header-side: "outer",
  header-indent: 0pt,
  number: true,
  numbering: "1",
  number-side: "outer",
  number-indent: 0pt,
  page-offset: 0,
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

  set page(
    width: g.pw,
    height: g.ph,
    margin: g.m,
    binding: right,
    foreground: fore,
    header: none,
    footer: none,
  )
  set text(writing-mode: "vertical-rl", size: font-size, punct-adjust: punct-adjust)
  if lang != auto { set text(lang: lang) }
  if region != auto { set text(region: region) }
  set par(
    leading: g.lead,
    justify: justify,
    spacing: if par-spacing == auto { g.lead } else { par-spacing },
  )
  if first-line-indent != auto { set par(first-line-indent: first-line-indent) }

  // ── 正立变换 ──
  //
  // 外层（figure / 已正立的块）先把自己的状态置真，内层（图片 / 表格…）读到就原样返回，
  // 避免二次旋转（转 180° 就倒过来了）。状态在块尾复位，不影响后面的内容。
  // 同一个括号里也把 `tcy-off` 置真：正立的块是横排的，横排里的数字不该被转成縦中横。
  let up-done = state("tategaki-upright-done", false)
  let guard(c) = {
    up-done.update(true)
    tcy-off.update(true)
    {
      // 块级内容由内核按书写模式自动转置：把块内改回横排，竖排流里的横排块就会在页面上
      // 正立（否则表格的格子是横排的、里面的字却仍然竖着——实测）。
      //
      // 行内的图片 / 形状不走流式布局（`width` 沿行），仍要手工抵消页面层的旋转，而且必须
      // 留在周围的书写模式里：内核一旦看到横排内容就会再转置一次，双重补偿。
      let blocky = (
        c.func() in (table, grid, figure, block, stack, columns, list, enum, terms, par)
          or (c.func() == math.equation and c.block)
          or (c.func() == raw and c.block)
      )
      if blocky {
        set text(writing-mode: "horizontal-tb")
        c
      } else {
        upright(c)
      }
    }
    tcy-off.update(false)
    up-done.update(false)
  }
  let once(c) = context { if up-done.get() { c } else { guard(c) } }
  let on(k) = upright-kinds.at(k, default: false)

  // **必须无条件声明 `show` 规则**：typst 的 `show` 规则只作用于同一个块内后续的内容，
  // 装在 `if` 块里（块内没有后续内容）不会外泄到块外——所以开关放在**处理器**里判断。
  show table: it => if on("table") { once(it) } else { it }
  show grid: it => if on("grid") { once(it) } else { it }
  show image: it => if on("image") { once(it) } else { it }
  show raw: it => if on("raw") { once(it) } else { it }
  // 公式：块级公式正立，行内公式保持侧排（JLReq：行内数式縦組时顺时针 90°）。
  show math.equation: it => if on("math") and it.block { once(it) } else { it }
  show line: it => if on("line") { once(it) } else { it }
  show rect: it => if on("shape") { once(it) } else { it }
  show circle: it => if on("shape") { once(it) } else { it }
  show ellipse: it => if on("shape") { once(it) } else { it }
  show polygon: it => if on("shape") { once(it) } else { it }
  show curve: it => if on("shape") { once(it) } else { it }
  // 图版与其它元素一样走 `once`：它**必须**检查 `up-done`，因为 `upright(it)` 内部的
  // figure 会被本规则再命中一次——无条件旋转的话就是转两次（180°），外框看起来像没正立。
  show figure: it => if on("figure") { once(it) } else { it }

  // ── 縦中横（只作用于正文）──
  show: tcy-rule.with(enable: tcy, digits: tcy-digits)

  // ── 标题：行取り見出し（JLReq 4.1.6）──
  show heading: it => if heading-style == "gyoto" {
    let num = if it.numbering != none {
      counter(heading).display(it.numbering) + h(0.5em)
    } else {
      []
    }
    ja-heading(level: it.level, num + it.body)
  } else { it }

  // ── 多栏：竖排下多栏会变成「多行」，压成单栏 ──
  show columns: it => if flatten-columns { it.body } else { it }

  // ── 字体：保留文档自己的字体，只追加竖排 CJK 回退链 ──
  context {
    let f = if font == auto { text.font } else { font }
    let chain = if type(f) == array { f + fallback-fonts } else { (f,) + fallback-fonts }
    set text(font: chain)
    body
  }
}
