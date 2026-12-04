# 《大學章句》（四庫全書本）古籍预设样张 —— 制作记录

- 源文件：`examples/guji-samples/daxue-zhangju.typ`
- 渲染：`examples/out/guji-samples/daxue-zhangju-{p}.png`（25 页，200 ppi，1102×1496 px）
- 编译（WSL / Git Bash，`tools/run-tests.sh` 会一起跑；也可以单编）：

  ```bash
  bin/typst-vertical.exe compile examples/guji-samples/daxue-zhangju.typ \
    "examples/out/guji-samples/daxue-zhangju-{p}.png" --format png --ppi 200 \
    --root . --font-path bench/fonts --font-path ../fonts-local
  ```

---

## 1. 文本来源

### 1.1 维基文库（正文 / 序 / 夹注 / 夹注里的句读）

<https://zh.wikisource.org/wiki/大學章句_(四庫全書本)>

该页是 `文淵閣四庫全書 0197冊.djvu` 葉12a–葉44b 的转录。HTML 里有两样对排版很关键的结构：

- 夹注 = `<span class="wst-dl-bracket">〈</span><small class="sfrac nowrap"><span><span>右小列</span><span>左小列</span></span></small><span class="wst-dl-bracket">〉</span>`
  —— 两小列**分开给出**。
- 缩进 = `<span style="display:inline-block; inline-size:Nem;"></span>`（N = 1 / 2 / 3）。

取到的量：序 47 个有字的换行块、大學 215 个有字的换行块、夹注 164 个 `sfrac` 块。

### 1.2 识典古籍（分章 / 现代标点 / 异文核对）

<https://www.shidianguji.com/zh/book/SK0540/chapter/1lxjdl3efd7vy>

该站 SK0540 的《大學》转录只有经文 + 传文 + 章旨 + 补传 + **现代标点**，没有夹注。
分章与 11 条章旨与维基文库逐字一致；异文 6 处按维基文库照录（见下）。

### 1.3 句读（这一版新加的）

四庫本**正文是白文**，句读只在夹注里（36 个圈）。这一版给正文补了现代标点、交给
`guji-book(punctuation: "judou")` 换成传统句读号（句 = 小圈、读 = 小点），零宽、落在上一字
右下，用 `judou-color: auto` 取朱色——就是**朱笔句读**（朱墨套印本的做法）。

- 标点是**编辑加的**，据通行标点本（与识典的现代标点分句一致）；原文一个字都没改：
  把标点从样张里剥掉，与维基文库的 225 个换行块**逐字相同**（用 `sed` + `diff` 验过）。
- 夹注里仍然是源里本来就有的 `O` / `○`（`daxue-dz` 换成 `guji-judou-mark`，墨色），
  与正文的朱色句读区分开。

### 1.4 「邦」字

维基文库作「詩云**畿**千里」，脱「邦」；识典与通行本作「邦畿千里」。样张**补了「邦」**并在
源文件里写了注释——这是样张里唯一的补字。

### 1.5 缺字 / 异体字

没有用 `guji-que`：`𤼵 𫝊 𤥨 𤣥 𦍒 𦤀 䝉 庻 寛 眛` 都由字体链回退渲染，有字形，风格与楷体
略有差别。

---

## 2. 版式

| 项 | 值 |
|---|---|
| 纸 | `(140mm, 190mm)` 半叶，版心在书口侧 |
| 字形 | 18pt，每列 20 字，每半叶 10 列，行送 1.6 |
| 字体 | `guji-fonts`（实际落到 KaiTi / STKaiti） |
| 版框 / 版心 / 鱼尾 / 界行 | 四周双边 / 白口 / 单鱼尾 / 乌丝栏 |
| 标点 | `punctuation: "judou"`（朱笔句读） |
| 版心文字 | 「大學章句 · 卷一 · 汉字页码」 |
| 夹注 | `size: 0.5em`、`bracket: false`（四庫本无括号），`guji-jiazhu-xu` 按段续排（每段 32 字 = 8 格） |
| 缩进 | `guji-taitou("line")` + `guji-taitou("space", n)` 还原源里的 1/2/3 格低格 |
| 封面 | 单独作用域：题签 + 白文藏书印（「文淵閣四庫全書」） |
| 卷末 | 牌记（双框两列）+ 藏书印（`page: "last"`） |

页数：25 页 = 封面 1 + 序 5 + 大學 18 + 卷末牌记 1。

---

## 3. 用到的预设函数

`guji-book`、`guji-tiqian`、`guji-paiji`、`guji-jiazhu-xu`、`guji-judou-mark`、
`guji-taitou`、`guji-seal-at`。样张自己的 helper 只做「源文本 → 预设参数」的转换
（`daxue-t` 处理全角空格、`daxue-dz` 把 `O`/`○` 换成句读圈、`daxue-ind` 做低格），
排版全部交给预设。

---

## 4. 已知问题（都是排版取舍，不是 bug）

1. **低格只在段首给一次**：源里每一列都低 n 格，样张在缩进变化处另起一列再空格。
2. **列断点与源不同**：源里 217 个换行块有 35 个只有 10–11 格，说明转录的 `<br />` 是 OCR
   文本行而不是列界；样张按 20 字/列重新流式排版。
3. **题名行的全角空格从 10 个改成 7 个**（20 字列宽下 10 个会溢出），是留白调整。
4. **异体字风格不统一**（见 1.5）。
5. **牌记独占最后一页**：正文排满之后牌记放不下，按 `breakable: false` 整块挪到下一页
   （刻本牌记本来也多在一卷之末）。
