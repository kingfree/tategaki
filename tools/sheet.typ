// 样张拼图模板：tools/run-tests.sh 会先写一段 `cols` / `files` 的定义，再把本文件接在后面，
// 然后编译成 PNG。所以这里**不要**写 `#set page` 之前的东西。
//
// 每格：缩略图 + 文件名（不带目录）。缩略图按宽度等比缩放，高度不限。
#set page(width: auto, height: auto, margin: 6pt, fill: white)
#set text(size: 6pt, font: ("Noto Sans CJK SC", "Microsoft YaHei", "SimSun"), fill: rgb("#555555"))

#let thumb = 190pt

#grid(
  columns: (thumb,) * cols,
  gutter: 8pt,
  ..files.map(f => {
    let base = f.split("/").last()
    block(
      width: thumb,
      inset: 3pt,
      stroke: 0.3pt + rgb("#cccccc"),
      align(center, stack(
        dir: ttb,
        spacing: 3pt,
        image(f, width: thumb - 6pt),
        text(base),
      )),
    )
  }),
)
