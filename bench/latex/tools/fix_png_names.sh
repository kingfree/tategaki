#!/bin/bash
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$BASE" || exit 1
echo "=== tools ==="
ls tools/
echo "=== rename PNG -> <变体>-p<n>.png ==="
for n in a-jlreq-lualatex b-jlreq-uplatex c-jlreq-platex d-ltjtarticle-lualatex e-tarticle-platex f-utarticle-uplatex g-jlreq-lualatex-ruby; do
  for p in 1 2 3; do
    if [ -f "out/$n-$p.png" ]; then mv -f "out/$n-$p.png" "out/$n-p$p.png"; fi
  done
done
ls out/*.png | head -30
echo "=== font files ==="
ls -la fonts/ ../fonts/
md5sum fonts/HaranoAjiMincho-Regular.otf ../fonts/HaranoAjiMincho-Regular.otf
