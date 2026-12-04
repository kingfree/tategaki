#!/bin/bash
# collect-typst.sh — 对 typst 竖排 fork 的 PDF 跑与 LaTeX 基线同一套采集流程。
# 用法: bash collect-typst.sh <name> <pdf>   （在 bench/typst 下执行）
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$HERE/../latex/tools"
name="$1"; pdf="$2"
out="$HERE/out"
mkdir -p "$out"
pdftoppm -r 200 -png -f 1 -l 3 "$pdf" "$out/$name-p" >/dev/null 2>&1
pdftotext -layout "$pdf" "$out/$name-text.txt" 2>/dev/null
pdftotext -raw "$pdf" "$out/$name-text-raw.txt" 2>/dev/null
pdffonts "$pdf" > "$out/$name-fonts.txt" 2>&1
python3 "$TOOLS/extract_glyphs.py" "$pdf" "$out/$name-glyphs.json" > "$out/$name-glyphs.log" 2>&1
python3 "$TOOLS/measure_geometry.py" "$pdf" --json "$out/$name-geometry.json" > "$out/$name-geometry.log" 2>&1
echo "[$name] png=$(ls "$out/$name"-p*.png 2>/dev/null | wc -l) glyphs=$(python3 -c "import json,sys;print(len(json.load(open(sys.argv[1]))))" "$out/$name-glyphs.json" 2>/dev/null)"
cat "$out/$name-geometry.log"
