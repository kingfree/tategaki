// 典津样张试排（补充版）：國家圖書館「中華古籍資源庫」《論語集註》卷一，第 11 页左半葉。
//
// 来源与观察值见 `docs/guji-samples.md`（样张影像：`bench/guji-samples/page011.png`）。
// 与 `examples/out/guji/samples/lunyu-p11.typ`（6 列草稿）相比，这里按样张的观察值重排：
//
// - 半叶 10 列、每列 18 字（中字），行距约 1.25 倍字号（样张界行很密）。
// - 四周双边、乌丝栏；本半叶没有版心（版心在折缝）。
// - 三级字号：書名卷次 / 篇名 / 經文大字（1.3 倍）、章旨中字、集註双行小字（0.7 倍）。
// - 集註带句读（小圈），經文与章旨无标点。
// - 卷首钤一方藏书印。
//
// 编译：
//   typst compile examples/guji-samples/lunyu-p11-full.typ \
//     "examples/out/guji/samples/lunyu-p11-full-{p}.png" --format png --ppi 200 \
//     --root <tategaki> --font-path <tategaki>/bench/fonts --font-path <fonts-local>

#import "../../presets/guji.typ": *

#show: guji-book.with(
  paper: (112mm, 210mm),
  font-size: 22pt,
  chars-per-line: 18,
  lines: 10,
  line-pitch: 1.25,
  font: ("Noto Serif CJK TC", "SimSun"),
  banxin: false,
  frame: "double",
  jiehang: "wu",
  punctuation: "none",
  paper-color: white,
)

// 第 1 列：書名卷次（大字）
#text(size: 1.25em)[論語卷之一] \
// 第 2 列：篇名（大字）+ 集註署名（小字，偏下）
#text(size: 1.25em)[學而第一]#h(2em)#text(size: 0.7em)[朱熹集註] \
// 第 3–4 列：章旨（中字）
此為書之首篇故所記多務本之意乃 \
入道之門積德之基學者之先務也凡十六章 \
// 第 5 列：經文（大字）
#text(size: 1.25em)[子曰學而時習之不亦說乎] \
// 第 6 列：集註（雙行小注，帶句讀）
// 样张里集註小字约是中字的 0.7 倍，但两小列并排必须落在列宽（1em）之内，
// 所以这里用默认的 0.5em；把 `size` 调到 0.7em 会让夹注盒比列宽、压到邻列。
#guji-judou(color: black)[
  #guji-jiazhu(
    "學之為言效也人性皆善而覺有先後覺",
    "者必效先覺之所為乃可以明善而復其初",
  )
]

// 卷首的藏书印（白文方印），钤在版框左下的空列里。
#guji-seal-at("朱熹集註", preset: "cang", x: 6mm, y: 108mm)
