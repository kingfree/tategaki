//! 缺字矢量回退的注册表：字符 → 本目录下的 SVG 文件名。
//!
//! 源文里的私用区异体字（U+E000–U+F8FF）本机字体都没有字形，会渲染成缺字框；
//! 这里登记它们的矢量轮廓，glyph-fallback 编译时读进来顶替。
//!
//! 轮廓来源与释读见同目录下的 README.md。

#let glyph-files = (
  "\u{E319}": "U+E319.svg",
  "\u{E3E1}": "U+E3E1.svg",
  "\u{E413}": "U+E413.svg",
  "\u{EAA9}": "U+EAA9.svg",
  "\u{EAD2}": "U+EAD2.svg",
  "\u{EADC}": "U+EADC.svg",
  "\u{EAE1}": "U+EAE1.svg",
  "\u{EAE5}": "U+EAE5.svg",
  "\u{EAF3}": "U+EAF3.svg",
  "\u{EAF5}": "U+EAF5.svg",
  "\u{EB53}": "U+EB53.svg",
  "\u{EEB9}": "U+EEB9.svg",
  "\u{EEF8}": "U+EEF8.svg",
  "\u{EF6C}": "U+EF6C.svg",
  "\u{EF7C}": "U+EF7C.svg",
  "\u{EF88}": "U+EF88.svg",
  "\u{EFAF}": "U+EFAF.svg",
  "\u{EFB1}": "U+EFB1.svg",
  "\u{EFBB}": "U+EFBB.svg",
  "\u{F03F}": "U+F03F.svg",
  "\u{F059}": "U+F059.svg",
  "\u{F082}": "U+F082.svg",
  "\u{F099}": "U+F099.svg",
  "\u{F0A8}": "U+F0A8.svg",
  "\u{F0AB}": "U+F0AB.svg",
  "\u{F297}": "U+F297.svg",
  "\u{F325}": "U+F325.svg",
  "\u{F3C0}": "U+F3C0.svg",
  "\u{F3F3}": "U+F3F3.svg",
  "\u{F3FF}": "U+F3FF.svg",
  "\u{F430}": "U+F430.svg",
  "\u{F5AC}": "U+F5AC.svg",
  "\u{F5C2}": "U+F5C2.svg",
)

/// 字符 → SVG 源码（编译时读入；路径相对本文件）。
#let glyph-registry = {
  let d = (:)
  for (k, f) in glyph-files { d.insert(k, read(f)) }
  d
}
