// 内核能力的回归测试：这些断言依赖带竖排补丁的 typst（`feat/vertical-min`）。
// 用上游 typst 编译本文件会在 `text(writing-mode: "vertical-rl")` 处直接失败。
#import "../core.typ": *
#import "common.typ": *

#set page(paper: "a5", margin: 2cm)
#set text(size: 10pt, lang: "ja", font: ("Harano Aji Mincho", "Noto Serif CJK JP"))
#show: tate

#context {
  // ── 装饰线 ────────────────────────────────────────────────────────────────
  // underline 在列右、overline 在列左、strike 穿轴；都不改变行的尺寸。
  for (name, body) in (
    ("underline", underline[漢字]),
    ("overline", overline[漢字]),
    ("strike", strike[漢字]),
    ("underline-latin", underline[ab]),
  ) {
    let m = vmeasure(body)
    measure-log("deco-" + name, m)
    assert-near-pt(m.at(1), 10, msg: name + "：不改变行厚")
  }
  assert-near-pt(vmeasure(underline[漢字]).at(0), 20, msg: "underline：沿行 = 2 字")

  // ── 基线位移（#super / #sub）──────────────────────────────────────────────
  // 字号取字体的上标 / 下标度量（比正文小，所以沿行长度变短），但**行厚钉在正文字号上**：
  // 竖排的列距由正文字号决定，一行里只有上标 / 小注时不能把列挤窄（内核行为，2026-12 起）。
  let sup = vmeasure(super[2])
  measure-log("super", sup)
  assert-true(sup.at(0) > 0 and sup.at(0) < 10, msg: "super：沿行长度小于正文（字号更小）")
  assert-near-pt(sup.at(1), 10, msg: "super：行厚保持 1em")
  let sub = vmeasure(sub[2])
  measure-log("sub", sub)
  assert-true(sub.at(0) > 0 and sub.at(0) < 10, msg: "sub：沿行长度小于正文（字号更小）")
  assert-near-pt(sub.at(1), 10, msg: "sub：行厚保持 1em")

  // 显式 baseline 位移不改变行厚。
  let shifted = vmeasure(text(baseline: -4pt)[字])
  measure-log("shift", shifted)
  assert-near-pt(shifted.at(1), 10, msg: "baseline 位移不撑厚行")

  // ── columns() 段組み ─────────────────────────────────────────────────────
  // 竖排下 `columns()` 可用（段沿块轴堆叠）。给块一个固定高度，量到的块尺寸应等于给定值。
  let cols = vmeasure(block(width: 100pt, height: 60pt, columns(2, gutter: 10pt)[あ]))
  measure-log("columns", cols)
  assert-near-pt(cols.at(0), 100, msg: "columns：块沿行 = 100pt")
  assert-near-pt(cols.at(1), 60, msg: "columns：块厚 = 60pt")

  // 带分隔线。
  let cols2 = vmeasure(
    block(width: 100pt, height: 60pt, columns(2, gutter: 10pt, separator: line(stroke: 0.4pt))[あ]),
  )
  measure-log("columns-separator", cols2)
  assert-near-pt(cols2.at(1), 60, msg: "columns + separator：块厚 = 60pt")
}

= 標題

本文。
