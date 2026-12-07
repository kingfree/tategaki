# 竖排内核说明

内核文档随内核仓库维护：
<https://github.com/kingfree/typst/blob/feat/vertical-min/docs/vertical.md>。

本文件原先是 `typst/docs/vertical.md` 的副本，两边容易走样，现改为指向上游。

与宏包直接相关的几条：

- 竖排用 `text(writing-mode: "vertical-rl")`；行自上而下、列自右向左。
- 标点位置由内核按字形墨迹校正：`lang: zh` + `region: TW` / `HK` 时点号居中，其余风格贴右上角；
  字体缺 `vert` 时括号、破折号、省略号等自动侧排。
- `text(punct-adjust:)`：`auto` / `grid` / `solid` / `half`。
- `text(kinsoku:)`：`push-out`（默认）/ `push-in`；`text(hanging-punctuation:)`（默认 `false`）。
- `text(word-break:)`：`normal`（默认）/ `keep-all`；`keep-all` 抑制字形单元之间的隐式断点（韩语 어절 단위）。
- `text(combine-upright:)`：`none` / `digits` / `all` + `combine-upright-max`（默认 3）：2–3 个半角字符横排塞进一格（縦中横）。
  宏包的 `tcy` / `tcy-rule` 仍保留（带 `tcy-off` / `marginal-off` 守卫与 `fit` 选项）；不需要守卫时可以直接用内核参数。
- `writing-mode` 三值：`horizontal-tb` / `vertical-rl` / `vertical-lr`（蒙古文等，列自左向右）。
- 竖排度量在 `inline/vmetrics.rs`：字体 `vmtx` / `VORG` 优先，缺失或前进量不可用时合成 1em 字框。
- 縦中横的合并段也画装饰线（CSS Writing Modes 4：合并结果在布局与装饰上视为单个正立字形）。
- RTL 文字（阿拉伯文、希伯来文等）一律侧排，并在 run 内保留双向方向。
- 竖排装饰线：`underline` 在列右、`overline` 在列左、`strike` 穿轴，可跨列断开；`evade` 不生效。
- `columns(axis:)`：`auto` / `block` / `inline`；`outline(columns:, entry-leading:)`。
- 行内 `layout(size => …)` 只在竖排下可用，`size.width` 是行内剩余长度。
- 脚注 `footnote(reset: "page")`；编号 `numbering("〇", n)` 是汉字位值。
