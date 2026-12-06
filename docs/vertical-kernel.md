# 竖排内核说明

内核文档随内核仓库维护：
<https://github.com/kingfree/typst/blob/feat/vertical-min/docs/vertical.md>。

本文件原先是 `typst/docs/vertical.md` 的副本，两边容易走样，现改为指向上游。

与宏包直接相关的几条：

- 竖排用 `text(writing-mode: "vertical-rl")`；行自上而下、列自右向左。
- 标点位置由内核按字形墨迹校正：`lang: zh` + `region: TW` / `HK` 时点号居中，其余风格贴右上角；
  字体缺 `vert` 时括号、破折号、省略号等自动侧排。
- `text(punct-adjust:)`：`auto` / `grid` / `solid` / `half`。
- 竖排装饰线：`underline` 在列右、`overline` 在列左、`strike` 穿轴，可跨列断开；`evade` 不生效。
- `columns(axis:)`：`auto` / `block` / `inline`；`outline(columns:, entry-leading:)`。
- 行内 `layout(size => …)` 只在竖排下可用，`size.width` 是行内剩余长度。
- 脚注 `footnote(reset: "page")`；编号 `numbering("〇", n)` 是汉字位值。
