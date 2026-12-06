# tategaki — typst 竖排宏包

竖排（縦組み / 直排）排版：**书籍模板**、**区域预设**（日文 / 港台繁体 / 古籍 / 中华书局式）、**縦中横**、
**ルビ / 注音 / 傍注**、**割注 / 夹注（可跨列、跨页断行）**、**着重号 / 圏点 / 专名号 / 傍线**、
**行取り / 抬頭 / 訓点 / 校勘记 / 牌记 / 书耳 / 印章**、**标点位置校正**、**正立图表**。

## 前置：需要竖排内核

官方 typst 0.15.1 没有 `text(dir: ttb)`。本包依赖内核补丁：

- 仓库：<https://github.com/kingfree/typst>，分支 `feat/vertical-min`
- 说明：[`docs/vertical-kernel.md`](docs/vertical-kernel.md)；语言支持见 [`docs/vertical-support.md`](docs/vertical-support.md)

内核提供：竖排排版、**竖排装饰线**（`underline` 在列右 / `overline` 在列左 / `strike` 穿轴，可跨列断开）、
**`columns()` 段組み**（`axis: "block"` 左右两栏 / `axis: "inline"` **上下两栏**，目录用后者）、
**`#super` / `#sub` 的竖排位移**、**字体缺 `vert` 时的旋转回退**、
**竖排日文行末句点保留二分アキ**（JIS X 4051）、**脚注按页重新编号**（`footnote(reset: "page")`）。
其余全部在宏包里。

因此本包**不能**从 Typst Universe 安装（Universe 用官方 typst 编译），请用本地路径导入。

## 用法

```typst
#import "path/to/tategaki/lib.typ": ja-book, tw-book, guji-book, zh-book, tcy, ruby

// 日文（JLReq）
#show: ja-book.with(paper: "a5", title: [吾輩は猫である])
明治#tcy[38]年、#ruby("吾輩", "わがはい")は猫である。
// 青空文庫式の注音：#show: ja-ruby-text → ｜漢字《かんじ》

// 港台繁体（CLReq / 教育部標點符號手冊）
#show: tw-book.with(paper: "a5", title: [金剛經])

// 古籍（线装书版式）
#show: guji-book.with(chars-per-line: 20, lines: 8, title: [金剛經], volume: [卷一])
```

可编译的示例：`examples/smoke.typ`、`examples/ja.typ`（12 页）、`examples/tw.typ`、
`examples/guji.typ`（6 页），古籍样张试排 `examples/guji-samples/lunyu-p11-full.typ`
（说明见 [`docs/guji-samples.md`](docs/guji-samples.md)）。

## 结构

```
lib.typ            入口：导出 core / marks / toc / source、四个竖排预设与 generic.typ
core.typ           与语言无关的原语：book / tate / tcy / tcy-rule / ruby / side-note /
                   inline-note（可断，可按字组切）/ emphasis-mark / marginal / punct-shift /
                   upright / upright-image / side-line / cover / current-heading /
                   as-note / split-heading / title-text / in-heading
marks.typ          标记件：宫格**九宫定位**（cell-mark / gong）、专名号（xian-mark，可断开、带颜色）、
                   圈号（quan-mark / circle-rule）、书名号替换（shuming-rule）、
                   引文缩进（quote-block）、标题规则（heading-rule）、缺字矢量回退（glyph-fallback，
                   字形在 `glyphs/`）
toc.typ            目录：内核 `outline` 的薄封装（条目标题取 `title-text` + 引导点 + 页码）；
                   分栏交给内核 `outline(columns:, columns-axis:)`，竖排默认**上下两栏**
source.typ         源文档约定：source-marks / load-source（**不解析、不分类**，直接把源文件求值成内容）
generic.typ        通用入口 `tategaki`：把任意横排文章直接改竖排（默认按日语排版规定）
glyphs/            缺字矢量字形：一个字形一个 SVG（`U+EEB9.svg` 这样的码位名）+ registry.typ
presets/ja.typ     日文（JLReq）：ja-book、ja-ruby-*、ja-ruby-text、ja-warichu、ja-bouten、
                   ja-bousen、ja-heading（行取り）、ja-bochu（行間注）、ja-super/sub、ja-figure
presets/tw.typ     港台繁体（CLReq）：tw-book、tw-punct-shift、tw-xian、tw-shuming、
                   tw-siming、tw-zhuozhong、tw-quandian、tw-bopomofo、tw-heading、tw-latin-gap
presets/zh.typ     中华书局式（繁体竖排）：zh-book、zh-heading、zh-note / zh-note-line / zh-note-xu、
                   zh-indent、zh-zhi、zh-shuming、zh-xian
presets/guji.typ   古籍：guji-book（版框 / 版心 / 界行各型）、guji-jiazhu、guji-judou、
                   guji-quandian、guji-meipi、guji-pangpi、guji-jiaochou*、guji-taitou、
                   guji-kaeri / guji-okuri、guji-shuer、guji-paiji、guji-tiqian、guji-seal(-at)
docs/              内核设计、语言支持、预设说明（presets.md + preset-{ja,tw,guji,zh}.md）、
                   对标报告、古籍样张试排、排印测试说明
tests/             排印测试（断言失败 = 编译失败）：core / kernel / generic / ja / tw / zh / guji /
                   note-break
tools/             run-tests.sh（跑全部测试与样张、出拼图与报告，bash）、sheet.typ（拼图模板）
bench/             与 LaTeX 日文竖排引擎的对标：语料、字体、typst 与 LaTeX 源码、脚本、图
```

API 与默认值见 [`docs/presets.md`](docs/presets.md)，各预设的完整说明见
[`docs/preset-ja.md`](docs/preset-ja.md)、[`docs/preset-tw.md`](docs/preset-tw.md)、
[`docs/preset-guji.md`](docs/preset-guji.md)、[`docs/preset-zh.md`](docs/preset-zh.md)。

## 排印测试

```bash
tools/run-tests.sh            # 全部 tests + examples
tools/run-tests.sh --sheet    # 顺带出样张拼图（用 typst 拼，不需要 python）
```

说明见 [`tests/README.md`](tests/README.md) 与 [`docs/typesetting-tests.md`](docs/typesetting-tests.md)。

## 对标结果摘要

与 `ltjtarticle` / `tarticle` / `utarticle` 逐行内容 49/49 一致；与 `jlreq` 差 1 处断行
（typst 的 CLReq 标点挤压）；正立字形 x 偏差 ≤ 0.001bp。详见 [`docs/benchmark.md`](docs/benchmark.md)。

## 许可

Apache-2.0（见 `LICENSE`）。`bench/fonts/` 下的 HaranoAji 字体为 SIL OFL 1.1。
