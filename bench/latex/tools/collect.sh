#!/bin/bash
# collect.sh — 产出交付物: PNG / 文本 / 字体表 / 逐字形 JSON
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$BASE" || exit 1
mkdir -p out
for n in "$@"; do
  pdf="out/$n.pdf"
  [ -f "$pdf" ] || { echo "missing $pdf"; continue; }
  # 前 3 页 200dpi PNG，命名 out/<变体>-p<n>.png
  pdftoppm -r 200 -png -f 1 -l 3 "$pdf" "out/$n-p" >/dev/null 2>&1
  # pdftotext -layout
  pdftotext -layout "$pdf" "out/$n-text.txt" 2>/dev/null
  # pdffonts
  pdffonts "$pdf" > "out/$n-fonts.txt" 2>&1
  # 逐字形 JSON（PyMuPDF get_texttrace，内容流顺序）
  python3 tools/extract_glyphs.py "$pdf" "out/$n-glyphs.json" > "out/$n-glyphs.log" 2>&1
  # 几何实测 JSON
  python3 tools/measure_geometry.py "$pdf" --json "out/$n-geometry.json" > "out/$n-geometry.log" 2>&1
  echo "[$n] done: $(ls out/$n*.png 2>/dev/null | wc -l) png, glyphs=$(python3 -c "import json;print(len(json.load(open('out/$n-glyphs.json'))))" 2>/dev/null)"
done
