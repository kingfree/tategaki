// 长语料（9.2 万字）竖排性能测试；规格同 bench-neko-nowidow.typ。
#set page(
  width: 148mm,
  height: 210mm,
  margin: (top: 75pt, bottom: 80.2756pt, left: 56.7636pt, right: 56.7636pt),
)
#set text(
  font: "Harano Aji Mincho",
  lang: "ja",
  size: 10pt,
  writing-mode: "vertical-rl",
  costs: (widow: 0%, orphan: 0%),
)
#set par(
  leading: 7pt,
  justify: true,
  first-line-indent: (amount: 1em, all: true),
  spacing: 7pt,
)

#let paras = read("../corpus/neko-long.txt").replace("\r\n", "\n").trim().split("\n\n")
#let body = paras.slice(1).fold(paras.first(), (acc, p) => acc + parbreak() + p)
#body
