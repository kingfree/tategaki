# tategaki — typst 竖排宏包

竖排（縦組み / 直排）排版：**书籍模板**、**区域预设**（日文 / 港台繁体 / 古籍）、**縦中横**、**ルビ / 注音**、
**割注 / 夹注**、**着重号 / 圏点 / 专名号**、**标点位置校正**。全部用用户态原语实现，不改 typst 内核。

## 前置：需要竖排内核

官方 typst 0.15.1 没有 `text(dir: ttb)`。本包依赖内核补丁：

- 仓库：<https://github.com/kingfree/typst>，分支 `feat/vertical-min`
- 说明：[`docs/vertical-kernel.md`](docs/vertical-kernel.md)；语言支持见 [`docs/vertical-support.md`](docs/vertical-support.md)

因此本包**不能**从 Typst Universe 安装（Universe 用官方 typst 编译），请用本地路径导入。

## 用法

```typst
#import "path/to/tategaki/lib.typ": ja-book, tw-book, guji-book, tcy, ruby

// 日文（JLReq）
#show: ja-book.with(paper: "a5", title: [吾輩は猫である])
明治#tcy[38]年、#ruby("吾輩", "わがはい")は猫である。

// 港台繁体（CLReq）
#show: tw-book.with(paper: "a5", title: [金剛經])

// 古籍（线装书版式）
#show: guji-book.with(chars-per-line: 20, lines: 8, title: [金剛經], volume: [卷一])
```

可编译的示例：`examples/smoke.typ`、`examples/ja.typ`、`examples/tw.typ`、`examples/guji.typ`，
以及真实古籍影像的试排 `examples/out/guji/samples/lunyu-p11.typ`（说明见 [`docs/guji-samples.md`](docs/guji-samples.md)）。

## 结构

```
lib.typ            入口：导出 core 与三个预设
core.typ           与语言无关的原语：book / tate / tcy / tcy-rule / ruby /
                   side-note / inline-note / emphasis-mark / marginal / punct-shift
presets/ja.typ     日文（JLReq）：ja-book、ja-ruby-mono/jukugo/group、ja-warichu、ja-kenten
presets/tw.typ     港台繁体（CLReq）：tw-book、tw-punct-shift、tw-zhuozhong、tw-xian、tw-bopomofo
presets/guji.typ   古籍：guji-book、guji-jiazhu、guji-judou、guji-meipi、guji-seal(-at)
docs/              内核设计、语言支持、预设说明、对标报告、古籍样张试排
bench/             与 LaTeX 日文竖排引擎的对标：语料、字体、typst 与 LaTeX 源码、脚本、图
```

API 与默认值见 [`docs/presets.md`](docs/presets.md)。

## 对标结果摘要

与 `ltjtarticle` / `tarticle` / `utarticle` 逐行内容 49/49 一致；与 `jlreq` 差 1 处断行
（typst 的 CLReq 标点挤压）；正立字形 x 偏差 ≤ 0.001bp。详见 [`docs/benchmark.md`](docs/benchmark.md)。

## 许可

Apache-2.0（见 `LICENSE`）。`bench/fonts/` 下的 HaranoAji 字体为 SIL OFL 1.1。
