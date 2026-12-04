// 古籍预设样张：《金剛經》片段（姚秦鳩摩羅什譯，公有领域）。
//
// 三页分别演示三种标点模式与全部版式要素：
//
// 1. 白文（`punctuation: "none"`）+ 夹注 + 眉批 + 朱文印
// 2. 句读（`punctuation: "judou"`）+ 自动拆行的夹注 + 白文印
// 3. 现代标点（`punctuation: "modern"`）+ 标点位置校正
//
// 每一页用一个独立作用域（`#{ show: guji-book.with(..) }`），所以版框／界行／
// 版心／天头地脚都按该页的参数重画；typst 会把不同 `set page` 的内容拆成
// 独立的「页段」，互不干扰。
//
// 编译：
//   typst compile examples/guji.typ "examples/out/guji/{p}.png" --format png --ppi 200 \
//     --root <tategaki> --font-path <tategaki>/bench/fonts

#import "../lib.typ": guji-book, guji-jiazhu, guji-judou, guji-meipi, guji-seal, guji-seal-at

// ── 第 1 页：白文 + 夹注 + 眉批 + 朱文印 ────────────────────────────
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [金剛經],
    volume: [卷一],
    punctuation: "none",
    paper-color: white,
  )

  [
    如是我聞#guji-meipi[天頭眉批與正文同列]#guji-jiazhu[佛經開首語][如是之法我聞]一時佛在舍衛國祇樹給孤獨園與大比丘眾千二百五十人俱爾時世尊食時著衣持缽入舍衛大城乞食於其城中次第乞已還至本處飯食訖收衣缽洗足已敷座而坐時長老須菩提在大眾中即從座起偏袒右肩右膝著地合掌恭敬而白佛言希有世尊如來善護念諸菩薩善付囑諸菩薩世尊善男子善女人發阿耨多羅三藐三菩提心應云何住云何降伏其心
  ]

  // 朱文印（红框红字），钤在版框左下。
  guji-seal-at("金剛經印", kind: "zhuwen", size: 2.2cm, cols: 2, x: 8mm, y: 72mm)
}

// ── 第 2 页：句读 + 自动拆行的夹注 + 白文印 ──────────────────────────
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [金剛經],
    volume: [卷一],
    punctuation: "judou",
    judou-color: red,
    paper-color: white,
  )

  [
    如是我聞。一時，佛在舍衛國祇樹給孤獨園，#guji-jiazhu[祇陀太子所施之樹給孤獨長者所買之園]與大比丘眾千二百五十人俱。爾時，世尊食時，著衣持缽，入舍衛大城乞食。於其城中，次第乞已，還至本處。飯食訖，收衣缽，洗足已，敷座而坐。
  ]

  // 白文印（红底白字），钤在版框右下。
  guji-seal-at("般若波羅蜜", kind: "baiwen", size: 2.2cm, cols: 2, x: 34mm, y: 74mm)
}

// ── 第 3 页：现代标点（标点位置校正）────────────────────────────────
#{
  show: guji-book.with(
    paper: "a5",
    font-size: 14pt,
    chars-per-line: 20,
    lines: 8,
    line-pitch: 1.8,
    title: [金剛經],
    volume: [卷一],
    punctuation: "modern",
    paper-color: white,
  )

  [
    佛言：「善哉，善哉。須菩提！如汝所說：如來善護念諸菩薩，善付囑諸菩薩。汝今諦聽，當為汝說：善男子、善女人，發阿耨多羅三藐三菩提心，應如是住，如是降伏其心。」「唯然，世尊！願樂欲聞。」
  ]
}
