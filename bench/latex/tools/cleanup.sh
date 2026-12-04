#!/bin/bash
# cleanup.sh — 收尾：删掉试验文件与噪音
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$BASE" || exit 1
rm -f out/texput.log out/*.aux out/*.stdout
# .scratch 里只留 timing/（计时用的 .tex 与 results.txt），其余试验文件删掉
if [ -d .scratch ]; then
  find .scratch -maxdepth 1 -type f -delete
  rm -f .scratch/timing/*.aux .scratch/timing/*.log .scratch/timing/*.dvi .scratch/timing/*.pdf \
        .scratch/timing/run.out .scratch/timing/run2.out .scratch/timing/tt.txt .scratch/timing/tt2.txt
fi
# tools 里只留有用的脚本
rm -f tools/check_env.sh tools/check_env2.sh tools/check_env3.sh tools/inspect_*.sh tools/diag_*.sh \
      tools/jlreq-cls-*.txt tools/jlreq-manual.txt tools/tarticle-cls-1.txt tools/tsize10-*.txt \
      tools/ltjtsize10-*.txt tools/measure_all.sh tools/measure_one.sh tools/check_all.sh \
      tools/punct_steps.sh tools/inspect_out.sh tools/versions.sh tools/versions2.sh
echo "=== tree ==="
find . -type f | sort | sed 's|^\./||'
echo "=== sizes ==="
du -sh out src tools fonts .scratch 2>/dev/null
