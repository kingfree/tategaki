# tategaki — typst 竖排宏包

竖排（縦組み / 直排）排版：**书籍模板**、**区域预设**（日文 / 港台繁体 / 古籍）、**縦中横**、
**ルビ / 注音 / 傍注**、**割注 / 夹注（可跨列、跨页断行）**、**着重号 / 圏点 / 专名号 / 傍线**、
**行取り / 抬頭 / 訓点 / 校勘记 / 牌记 / 书耳 / 印章**、**标点位置校正**、**正立图表**。

## 前置：需要竖排内核

官方 typst 0.15.1 没有 `text(dir: ttb)`。本包依赖内核补丁：

- 仓库：<https://github.com/kingfree/typst>，分支 `feat/vertical-min`
- 说明：[`docs/vertical-kernel.md`](docs/vertical-kernel.md)；语言支持见 [`docs/vertical-support.md`](docs/vertical-support.md)

内核提供：竖排排版、**竖排装饰线**（`underline` 在列右 / `overline` 在列左 / `strike` 穿轴，可跨列断开）、
**`columns()` 段組み**、**`#super` / `#sub` 的竖排位移**、**字体缺 `vert` 时的旋转回退**、
**竖排日文行末句点保留二分アキ**（JIS X 4051）。其余全部在宏包里。

因此本包**不能**从 Typst Universe 安装（Universe 用官方 typst 编译），请用本地路径导入。

## 用法

```typst
#import "path/to/tategaki/lib.typ": ja-book, tw-book, guji-book, tcy, ruby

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
lib.typ            入口：导出 core 与三个预设
core.typ           与语言无关的原语：book / tate / tcy / tcy-rule / ruby / side-note /
                   inline-note（可断）/ emphasis-mark / marginal / punct-shift /
                   upright / upright-image / side-line / note-par
presets/ja.typ     日文（JLReq）：ja-book、ja-ruby-*、ja-ruby-text、ja-warichu、ja-bouten、
                   ja-bousen、ja-heading（行取り）、ja-bochu（行間注）、ja-super/sub、ja-figure
presets/tw.typ     港台繁体（CLReq）：tw-book、tw-punct-shift、tw-xian、tw-shuming、
                   tw-siming、tw-zhuozhong、tw-quandian、tw-bopomofo、tw-heading、tw-latin-gap
presets/guji.typ   古籍：guji-book（版框 / 版心 / 界行各型）、guji-jiazhu、guji-judou、
                   guji-quandian、guji-meipi、guji-pangpi、guji-jiaochou*、guji-taitou、
                   guji-kaeri / guji-okuri、guji-shuer、guji-paiji、guji-tiqian、guji-seal(-at)
docs/              内核设计、语言支持、预设说明（presets.md + preset-{ja,tw,guji}.md）、
                   对标报告、古籍样张试排、排印测试说明
tests/             排印测试（断言失败 = 编译失败）：core / kernel / ja / tw / guji / note-break
tools/             run-tests.ps1（跑全部测试与样张、出拼图与报告）、contact-sheet.py
bench/             与 LaTeX 日文竖排引擎的对标：语料、字体、typst 与 LaTeX 源码、脚本、图
```

API 与默认值见 [`docs/presets.md`](docs/presets.md)，各预设的完整说明见
[`docs/preset-ja.md`](docs/preset-ja.md)、[`docs/preset-tw.md`](docs/preset-tw.md)、
[`docs/preset-guji.md`](docs/preset-guji.md)。

## 排印测试

```powershell
pwsh -NoProfile -File tools/run-tests.ps1          # 全部 tests + examples
pwsh -NoProfile -File tools/run-tests.ps1 -Sheet   # 顺带出样张拼图
```

说明见 [`tests/README.md`](tests/README.md) 与 [`docs/typesetting-tests.md`](docs/typesetting-tests.md)。

## 对标结果摘要

与 `ltjtarticle` / `tarticle` / `utarticle` 逐行内容 49/49 一致；与 `jlreq` 差 1 处断行
（typst 的 CLReq 标点挤压）；正立字形 x 偏差 ≤ 0.001bp。详见 [`docs/benchmark.md`](docs/benchmark.md)。

## 许可

Apache-2.0（见 `LICENSE`）。`bench/fonts/` 下的 HaranoAji 字体为 SIL OFL 1.1。
