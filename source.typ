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
#let source-marks(
  note: none,
  quote: none,
  xian: none,
  zhi: none,
  ji: none,
  yinzhu: none,
  jiao: none,
) = (
  zhu: note,
  zhi: if zhi == none { note } else { zhi },
  ji: if ji == none { note } else { ji },
  yinzhu: if yinzhu == none { note } else { yinzhu },
  jiao: if jiao == none { (b) => note(text(size: 0.8em, b)) } else { jiao },
  yin: quote,
  u: xian,
)

/// 把源文件内容求值成内容（注入三个标记函数；**不解析、不分类**）。
///
/// - `src`：源文件内容（`read` 的结果）。
/// - `marks`：`source-marks` 的结果，或任何含 `zhu` / `yin` / `u` 的字典。
#let load-source(src, marks) = eval(src, mode: "markup", scope: marks)
