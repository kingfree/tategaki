//! tategaki source —— 竖排源文档约定：**不解析、不分类**，源文件直接求值成内容。
//!
//! 源文件是**手工维护的 typst 标记**：
//!
//! ```typst
//! = 卷题#zhu[卷题的注]          == 篇题#zhi[篇旨]
//! 段落（經文，一章一段）
//! #zhu[章句]#ji[集注]#yinzhu[音注]#jiao[校勘]
//! #yin[ 段落 ]                  引文单元（整段缩进）
//! #u[人名]                      专名号（行内）
//! #linebreak()                  显式断行
//! ```
//!
//! **换行约定**：空行（两个回车）= 分段；单个回车紧跟字符只是为了看着舒服，
//! **不产生任何断行**；只有显式 `#linebreak()` 才断。
//!
//! 标记函数由**版式**提供（各预设的 `*-marks`），源文件只负责把内容写出来：
//!
//! ```typst
//! #import "path/to/tategaki/lib.typ": load-source, zh-marks
//! #load-source(read("content/daxue.typ"), zh-marks())
//! ```
//!
//! `read` 的相对路径按**调用处所在文件**解析（typst 的行为），所以源文件由实例自己读，
//! 这里只吃字符串。

/// 组装注入源文件的作用域。
///
/// `note` / `quote` / `xian` 分别是 `#zhu` / `#yin` / `#u` 的实现。
/// `zhi` / `ji` / `yinzhu` / `jiao` 是四库本分类里的**篇旨 / 集注 / 音注 / 校勘**
/// （四庫本《四書章句集注》用颜色区分：黑=經文、絳=旨、墨綠=音注、藏青=章句、紫=集注），
/// 不传时都按 `note` 排，`jiao` 再小一号。各预设的 `*-marks` 是它的预设版。
///
/// `colors`：一个 `zhi` / `zhu` / `ji` / `yinzhu` / `jiao` 到颜色的字典（见 `siku-colors`），
/// 给了就给这五类标记的**文字**设色；`none`（默认）保持单色。
///
/// `tint-body`：默认只给注的**结果**设色。脚注类版式（`heng`）要传 `true`：
/// typst 把脚注内容搬到页脚时，外层的 `text(fill:)` 不会跟过去（实测脚注正文仍是黑的），
/// 所以得把注的**内容**也包一层。竖排夹注类版式不能这么做——`guji-atoms` 把带样式的
/// `text(…)` 当成不可拆的整块，包内容会让夹注失去跨列切段。
#let source-marks(
  note: none,
  quote: none,
  xian: none,
  zhi: none,
  ji: none,
  yinzhu: none,
  jiao: none,
  colors: none,
  tint-body: false,
) = {
  let tint(c, f) = if c == none or f == none {
    f
  } else if tint-body {
    (b) => text(fill: c, f(text(fill: c, b)))
  } else {
    (b) => text(fill: c, f(b))
  }
  let col(k) = if colors == none { none } else { colors.at(k, default: none) }
  (
    zhu: tint(col("zhu"), note),
    zhi: tint(col("zhi"), if zhi == none { note } else { zhi }),
    ji: tint(col("ji"), if ji == none { note } else { ji }),
    yinzhu: tint(col("yinzhu"), if yinzhu == none { note } else { yinzhu }),
    jiao: tint(col("jiao"), if jiao == none { (b) => note(text(size: 0.8em, b)) } else { jiao }),
    yin: quote,
    u: xian,
  )
}

/// 四库全书薈要本《四書章句集注》的设色（PDF 里的 RGB）：經文黑、篇旨绛红 `#800000`、
/// 章句藏青 `#000080`、集注紫 `#800080`、音注墨绿 `#006400`；校勘记与章句同色、字号小一号。
///
/// 传给 `source-marks(colors: …)`（或各预设的 `*-marks(colors: …)`）即可按底本设色。
#let siku-colors(
  zhi: rgb("#800000"),
  zhu: rgb("#000080"),
  ji: rgb("#800080"),
  yinzhu: rgb("#006400"),
  jiao: rgb("#000080"),
) = (zhi: zhi, zhu: zhu, ji: ji, yinzhu: yinzhu, jiao: jiao)

/// 把源文件内容求值成内容（注入三个标记函数；**不解析、不分类**）。
///
/// - `src`：源文件内容（`read` 的结果）。
/// - `marks`：`source-marks` 的结果，或任何含 `zhu` / `yin` / `u` 的字典。
#let load-source(src, marks) = eval(src, mode: "markup", scope: marks)
