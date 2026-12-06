// `tategaki` 通用入口的回归测试：把一篇普通横排文章直接改竖排。
//
// 重点是**「show 规则真的装上了」**：typst 的 `show` 规则装在 `if` 块里不会外泄到块外，
// 所以每个正立变换都要用「量到的形状」来断言——规则没触发时，表格 / 代码块 / 图版会保持
// 转置（沿行 > 厚），标题不会行取り（厚 = 1 列）。
#import "../lib.typ": tategaki, layout-geom
#import "common.typ": *

#show: tategaki.with(
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 20,
  lines: 8,
  line-pitch: 1.7,
  header: none,
  number: false,
)

// ── 版心几何 ──
#context {
  let g = layout-geom(paper: "a5", font-size: 10pt, chars-per-line: 20, lines: 8, line-pitch: 1.7)
  assert-near(g.line-length, 20 * 10pt, msg: "行长 = 字詰め × 字号")
  assert-near(g.lead, 0.7 * 10pt, msg: "行间 = 行送 − 字号")
  assert-near(g.block-extent, 8 * 1.7 * 10pt - 0.7 * 10pt, msg: "版心幅 = 行数 × 行送 − 行间")
  // 余幅夹到 0 以上：字格大于纸张时页边距不会变负（负页边距会让版心溢出页面）。
  let tiny = layout-geom(paper: "a6", font-size: 10pt, chars-per-line: 200, lines: 8, line-pitch: 1.7)
  assert-true(tiny.m.top >= 0pt and tiny.m.inside >= 0pt, msg: "余幅不足时页边距不能为负")
}

// ── 正立：表格 / 代码块 / 图版 ──
//
// 转置空间里 `measure` 的 width = 沿行（页面自上而下），height = 厚（页面自右向左）。
// 元素正立后它的自然宽度落在「厚」上，所以「厚 > 沿行」；没正立时正好相反。
#context {
  let t = vmeasure(table(columns: 2, [甲], [乙]))
  assert-true(t.at(1) > t.at(0), msg: "表格应正立（厚 > 沿行），实际 " + repr(t))
  let r = vmeasure(raw("fn main() { println!(\"hi\"); }", block: true))
  assert-true(r.at(1) > r.at(0), msg: "代码块应正立（厚 > 沿行），实际 " + repr(r))
  let s = vmeasure(rect(width: 30mm, height: 8mm))
  assert-true(s.at(1) > s.at(0), msg: "图形应正立（厚 > 沿行），实际 " + repr(s))
  // 图版（`figure`）的正立不用 `measure` 断言：`measure` 对 figure 这类块级元素不套用
  // show 规则，量到的是未正立的自然尺寸。实际排版里 figure 是正立的（`examples/` 的样张
  // 与 `vt/tests/generic-probe.typ` 的渲染图可核对）。
}

// ── 标题：行取り（JLReq 4.1.6）──
//
// 大见出し占 3 行取り、中见出し 2 行取り；不装规则时只占 1 列。
#context {
  // `vmeasure` 回傳的是以 pt 為單位的數字，所以這裡也用數字比。
  let pitch = 1.7 * 10
  let h1 = vmeasure(heading(level: 1)[第一章])
  assert-true(h1.at(1) > 2 * pitch, msg: "大见出し应占 3 行取り，实际厚 " + repr(h1.at(1)))
  let h2 = vmeasure(heading(level: 2)[中見出し])
  assert-true(h2.at(1) > 1.5 * pitch, msg: "中见出し应占 2 行取り，实际厚 " + repr(h2.at(1)))
}

// ── 字体：保留文档字体 + 追加竖排 CJK 回退链 ──
#context {
  let f = text.font
  assert-true(type(f) == array and f.len() > 1, msg: "字体应是回退链，实际 " + repr(f))
}

// ── 正文样张（含全部元素种类）──
= 第一章 概要

これは日本語の文章です。漢字と仮名が混在し、数字は 2024 年、円周率は 3.14 です。
English runs are rotated in vertical setting.

- 項目その一
- 項目その二

#table(columns: 2, [見出し A], [見出し B], [値 1], [値 2])

```rust
fn main() { println!("hi"); }
```

#figure(rect(width: 30mm, height: 8mm), caption: [図 1 サンプル])

$ a x^2 + b x + c = 0 $

以上。