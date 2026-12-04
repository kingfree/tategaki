# bench — 与 LaTeX 日文竖排引擎的对标

```
corpus/      neko.txt（8 段，1942 字形）、neko-long.txt（9.2 万字）
fonts/       HaranoAjiMincho-Regular.otf（两侧共用同一份字体）
typst/       typst fork 的样张、计时脚本、逐字对标脚本
latex/       LaTeX 基线：src/*.tex、tools/*、SPEC.md、timing.md
figs/        对比图
```

## 复现

```bash
# 1. typst 侧（需要 kingfree/typst 的 feat/vertical-min 构建出的 typst）
typst compile bench/typst/bench-neko-nowidow.typ bench/typst/bench-neko-nowidow.pdf \
  --root . --font-path bench/fonts
pwsh -File bench/typst/timing-typst.ps1 -Runs 5

# 2. LaTeX 侧（WSL / Linux，需要 TeX Live 2025 + python3-pymupdf）
cd bench/latex && bash tools/build.sh && bash tools/collect.sh a-jlreq-lualatex d-ltjtarticle-lualatex

# 3. 逐字对标
cd bench/typst
bash collect-typst.sh t-typst-nowidow bench-neko-nowidow.pdf
python3 compare.py --typst t-typst-nowidow --json out/compare-nowidow.json
python3 details.py t-typst-nowidow
python3 figures.py
```

`bench/latex/SPEC.md` 记录了 LaTeX 侧的类选项、坑与实测几何；结果与结论见 `docs/benchmark.md`。
