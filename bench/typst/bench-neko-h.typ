// 横排对照（同一语料、同一字体、同一页面），用于量竖排相对横排的开销。
#set page(
  width: 148mm,
  height: 210mm,
  margin: (top: 75pt, bottom: 80.2756pt, left: 56.7636pt, right: 56.7636pt),
)
#set text(font: "Harano Aji Mincho", lang: "ja", size: 10pt, costs: (widow: 0%, orphan: 0%))
#set par(
  leading: 7pt,
  justify: true,
  first-line-indent: (amount: 1em, all: true),
  spacing: 7pt,
)

#let paras = read("../corpus/neko.txt").replace("\r\n", "\n").trim().split("\n\n")
#let body = paras.slice(1).fold(paras.first(), (acc, p) => acc + parbreak() + p)
#body
