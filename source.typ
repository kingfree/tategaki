//! tategaki source —— 竖排源文档约定：**不解析、不分类**，源文件直接求值成内容。
//!
//! 源文件是**手工维护的 typst 标记**（不是纯文本，也不需要先跑构建脚本生成中间文件）：
//!
//! ```typst
//! = 卷题#zhu[卷题的注]          == 篇题#zhu[篇题的注]
//! 段落（一章一段，集注内联 #zhu[…]）
//! #yin[ 段落 ]                  引文单元（整段缩进）
//! #u[人名]                      专名号（行内）
//! #linebreak()                  显式断行
//! ```
//!
//! **换行约定**：空行（两个回车）= 分段；单个回车紧跟字符只是为了看着舒服，
//! **不产生任何断行**；只有显式 `#linebreak()` 才断。
//!
//! 三个标记函数由**版式**提供（各预设的 `*-marks`：zh-marks / ja-marks / tw-marks /
//! heng-marks / guji-marks），源文件只负责把内容写出来：
//!
//! ```typst
//! #import "path/to/tategaki/lib.typ": load-source, zh-marks
//! #load-source(read("content/daxue.typ"), zh-marks())
//! ```
//!
//! 本包不能从 Typst Universe 装（Universe 用官方 typst 编译，没有竖排内核），
//! 所以只能按本地路径 import。
//!
//! `read` 的相对路径按**调用处所在文件**解析（typst 的行为），所以源文件由实例自己读，
//! 这里只吃字符串。

/// 组装注入源文件的作用域：`note` / `quote` / `xian` 分别是
/// `#zhu` / `#yin` / `#u` 的实现。各预设的 `*-marks` 是它的预设版。
#let source-marks(note: none, quote: none, xian: none) = (
  zhu: note,
  yin: quote,
  u: xian,
)

/// 把源文件内容求值成内容（注入三个标记函数；**不解析、不分类**）。
///
/// - `src`：源文件内容（`read` 的结果）。
/// - `marks`：`source-marks` 的结果，或任何含 `zhu` / `yin` / `u` 的字典。
#let load-source(src, marks) = eval(src, mode: "markup", scope: marks)
