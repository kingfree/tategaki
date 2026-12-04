#!/usr/bin/env bash
# timing-typst.sh — typst 竖排 fork 编译耗时 / PDF 体积。
#
# 用法（在 WSL / Linux / macOS / Git Bash 里跑）：
#   bench/typst/timing-typst.sh [RUNS=5] [BIN=typst]
#   BIN=/path/to/typst-vertical.exe bench/typst/timing-typst.sh 5
#
# 只报耗时（中位数 / 最小 / 最大）与 PDF 体积。峰值内存不测了：在 WSL 里通过 interop 跑
# Windows 的 typst.exe 时，`/usr/bin/time` 量到的是 interop 启动器而不是 typst 自己。
# 结果写 bench/typst/out/timing-typst.json，并打印一张表。

set -uo pipefail

RUNS="${1:-5}"
BIN="${2:-${BIN:-typst}}"

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)

if ! command -v "$BIN" >/dev/null 2>&1 && [ ! -x "$BIN" ]; then
  echo "找不到 typst：$BIN" >&2
  exit 2
fi

cd "$ROOT" || exit 2
mkdir -p bench/typst/out

jobs=(
  "neko / vertical|bench-neko-nowidow.typ"
  "neko / horizontal|bench-neko-h.typ"
  "neko-long / vertical|bench-neko-long.typ"
  "neko-long / horizontal|bench-neko-long-h.typ"
)

json_rows=()
printf '%-24s %10s %10s %10s %10s\n' job median_s min_s max_s pdf_kb

for j in "${jobs[@]}"; do
  name="${j%%|*}"
  src="${j##*|}"
  pdf="bench/typst/${src%.typ}.pdf"

  times=()
  for _ in $(seq "$RUNS"); do
    t0=$(date +%s.%N)
    "$BIN" compile "bench/typst/$src" "$pdf" --root . --font-path bench/fonts >/dev/null 2>&1
    t1=$(date +%s.%N)
    times+=("$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.4f", b-a}')")
  done

  sorted=$(printf '%s\n' "${times[@]}" | sort -n)
  median=$(printf '%s\n' "$sorted" | awk -v n="$RUNS" 'NR==int((n+1)/2){print; exit}')
  min=$(printf '%s\n' "$sorted" | head -1)
  max=$(printf '%s\n' "$sorted" | tail -1)
  pdf_kb=$(awk -v s="$(stat -c %s "$pdf" 2>/dev/null || echo 0)" 'BEGIN{printf "%.1f", s/1024}')

  printf '%-24s %10s %10s %10s %10s\n' "$name" "$median" "$min" "$max" "$pdf_kb"
  json_rows+=("{\"job\":\"$name\",\"median_s\":$median,\"min_s\":$min,\"max_s\":$max,\"pdf_kb\":$pdf_kb,\"runs\":$RUNS}")
done

{
  echo "["
  for i in "${!json_rows[@]}"; do
    [ "$i" -gt 0 ] && echo ","
    printf '  %s' "${json_rows[$i]}"
  done
  echo
  echo "]"
} > bench/typst/out/timing-typst.json
