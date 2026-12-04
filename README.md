# tategaki — typst 竖排宏包

竖排（縦組み / 直排）书籍排版：**书籍模板**、**区域预设**、**縦中横**、**ルビ**。
全部用用户态原语实现，不改 typst 内核。

## 前置：需要竖排内核

官方 typst 0.15.1 没有 `text(dir: ttb)`。本包依赖内核补丁：

- 仓库：<https://github.com/kingfree/typst>，分支 `feat/vertical-min`
- 说明：[`docs/vertical-kernel.md`](docs/vertical-kernel.md)

因此本包**不能**从 Typst Universe 安装（Universe 用官方 typst 编译），请用本地路径导入：

```typst
#import "path/to/tategaki/lib.typ": book, tate, tcy, ruby
```

## 用法

```typst
#import "../lib.typ": book, tcy, ruby

#show: book.with(
  preset: "ja",          // "ja" | "tw" | "cn"
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 44,    // 字詰め
  lines: 18,             // 行数
  line-pitch: 1.7,       // 行送（zw）
  header: [吾輩は猫である],
)

明治#tcy[38]年#tcy[12]月、#ruby("吾輩", "わがはい")は猫である。名前はまだ無い。
```

`examples/smoke.typ` 是可编译的最小示例。

## API

| 函数 | 作用 |
|---|---|
| `book(preset:, paper:, font-size:, chars-per-line:, lines:, line-pitch:, margin:, header:, footer:, body)` | 竖排书籍模板：右綴じ、奇偶页镜像页边距（`margin: auto` 时按字詰め/行数反推版心）、行送、首行缩进、两端对齐、横排页眉与页码 |
| `tate(body)` | 只把作用域切成竖排 |
| `tcy(body)` | 縦中横：2–3 位数字横排塞进一格（用 `hwid` 半角字形 + 逆时针 90° 旋转） |
| `ruby(base, reading, size: 0.5em)` | ルビ：竖排时注音在字右侧，横排时在上方（用户态近似，不做溢出与 2:1 字间调整） |

预设只决定 `lang` / `region`（内核据此选 JIS / CNS / GB 标点风格）与字体候选链；
标点位置本身由字体的 `vert` 字形决定。

## 目录

```
lib.typ            宏包入口
typst.toml         包元数据
examples/          示例
docs/              内核设计与对标报告
bench/             与 LaTeX 日文竖排引擎的对标：语料、脚本、结果、图
```

## 对标结果摘要

与 `ltjtarticle` / `tarticle` / `utarticle` 逐行内容 49/49 一致；与 `jlreq` 差 1 处断行
（typst 的 CLReq 标点挤压）；正立字形 x 偏差 ≤ 0.001bp。详见 [`docs/benchmark.md`](docs/benchmark.md)。

## 许可

Apache-2.0（见 `LICENSE`）。`bench/fonts/` 下的 HaranoAji 字体为 SIL OFL 1.1。
