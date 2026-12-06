// 对标用竖排样张：与 latex-baseline 的规格逐项一致
//   纸张 A5（148mm × 210mm），版心 306bp × 440bp（44 字 × 18 行），
//   字号 10bp，行送 17bp（行厚 10bp + leading 7bp），首行缩进 1zw，两端对齐。
//   页边距不做奇偶镜像：top 75bp / bottom 80.2756bp / left = right = 56.7636bp。
#set page(
  width: 148mm,
  height: 210mm,
  margin: (top: 75pt, bottom: 80.2756pt, left: 56.7636pt, right: 56.7636pt),
)
#set text(font: "Harano Aji Mincho", lang: "ja", size: 10pt, writing-mode: "vertical-rl")
#set par(
  leading: 7pt,
  justify: true,
  first-line-indent: (amount: 1em, all: true),
  // typst 的 par(spacing) 是段间「总」间距（会顶掉 leading），不是 LaTeX 的 \parskip
  // 那样额外叠加；设成与 leading 相等即可得到「段间也是 17bp 行送」。
  spacing: 7pt,
)

#let paras = read("../corpus/neko.txt").replace("\r\n", "\n").trim().split("\n\n")
#let body = paras.slice(1).fold(paras.first(), (acc, p) => acc + parbreak() + p)
#body
