//! tategaki — 縦組み（竖排）宏包入口。
//!
//! 需要带竖排内核的 typst（`text(dir: ttb)`，见
//! https://github.com/kingfree/typst 的 `feat/vertical-min` 分支）。
//! 本包只做用户态的事，不改内核。
//!
//! 入口把 `core.typ`（与语言无关的原语）和 `presets/*.typ`（各语言的默认值）一起导出：
//!
//! ```typst
//! #import "path/to/tategaki/lib.typ": book, tcy, ruby, ja-book, tw-book, guji-book, zh-book
//! #show: ja-book.with(paper: "a5")
//! 明治#tcy[38]年、#ruby("吾輩", "わがはい")は猫である。
//! ```
//!
//! 分层：
//!
//! - `core.typ`：`papers` / `presets` / `tate` / `book` / `tcy` / `tcy-rule` /
//!   `ruby` / `side-note` / `inline-note` / `emphasis-mark` / `marginal` /
//!   `punct-shift`。与语言无关。
//! - `presets/ja.typ`：日文（JLReq）。
//! - `presets/tw.typ`：港台繁体（CLReq / 教育部标点手册）。
//! - `presets/guji.typ`：古籍线装书版式。
//! - `presets/zh.typ`：中华书局式繁体竖排（新編諸子集成）。
//! - `generic.typ`：`tategaki` —— 把**任意横排文章**直接改竖排（默认按日语排版规定），
//!   不需要选预设，也不会出现页面混乱 / 字体异常。

#import "core.typ": *
#import "marks.typ": *
#import "toc.typ": *
#import "source.typ": *
#import "presets/ja.typ": *
#import "presets/tw.typ": *
#import "presets/guji.typ": *
#import "presets/zh.typ": *
#import "presets/heng.typ": *
#import "generic.typ": *
