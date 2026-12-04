#!/bin/bash
# timing.sh — 编译耗时（neko.txt / neko-long.txt，各 3 次，取中位数）
# 用 /usr/bin/time -f "%e" -o FILE 计时；排版与 dvipdfmx 分开计。
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
T="$BASE/.scratch/timing"
mkdir -p "$T"
cd "$T" || exit 1
OUT="$T/results.txt"
: > "$OUT"
for corpus in neko neko-long; do
  for v in a b c d e f; do
    case "$v" in a|d) eng=lualatex ;; b|f) eng=uplatex ;; c|e) eng=platex ;; esac
    for run in 1 2 3; do
      rm -f "t-$v-$corpus.aux" "t-$v-$corpus.log" "t-$v-$corpus.dvi" "t-$v-$corpus.pdf"
      /usr/bin/time -f "%e" -o "$T/tt.txt" \
        $eng -interaction=nonstopmode -halt-on-error "t-$v-$corpus.tex" > "$T/run.out" 2>&1
      rc1=$?
      t1=$(cat "$T/tt.txt" 2>/dev/null)
      t2="-"
      rc2=0
      if [ "$eng" != lualatex ]; then
        /usr/bin/time -f "%e" -o "$T/tt2.txt" \
          dvipdfmx -p a5 -o "t-$v-$corpus.pdf" "t-$v-$corpus.dvi" > "$T/run2.out" 2>&1
        rc2=$?
        t2=$(cat "$T/tt2.txt" 2>/dev/null)
      fi
      echo "$corpus $v $eng run$run typeset=$t1 rc=$rc1 dvipdfmx=$t2 rc=$rc2" >> "$OUT"
    done
  done
done
cat "$OUT"
