#import "../core.typ": *
#import "common.typ": *

#set page(paper: "a5", margin: 2cm)
#set text(size: 10pt, lang: "ja", font: ("Harano Aji Mincho", "Noto Serif CJK JP"))
#show: tate

#context {
  let sup = vmeasure(super[2])
  let sub = vmeasure(sub[2])
  let plain = vmeasure[2]
  panic("super=" + repr(sup) + " sub=" + repr(sub) + " plain=" + repr(plain) + " em=" + repr(em()))
}
