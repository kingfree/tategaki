// 宏包冒烟测试：縦中横、ルビ、书籍模板。
#import "../lib.typ": book, tate, tcy, ruby

#show: book.with(
  preset: "ja",
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 30,
  lines: 14,
  header: [吾輩は猫である],
)

明治#tcy[38]年#tcy[12]月、#ruby("吾輩", "わがはい")は猫である。名前はまだ無い。#ruby("見当", "けんとう")がつかぬ。#ruby("掌", "てのひら")の裏でしばらくはよい心持に坐っておった。

#tcy[2026]年は縦中横にはしない（4 桁は側排）。#tcy[12]月#tcy[31]日。

#tate[この段落だけ tate() で竖排。]
