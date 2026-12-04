#!/bin/bash
# build.sh — 编译变体（默认全部）
# 用法: tools/build.sh [变体名 ...]   例: tools/build.sh a-jlreq-lualatex e-tarticle-platex
# 产物: out/<变体>.pdf (+ .log/.aux/.dvi/.stdout)
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$BASE/src"
OUT="$BASE/out"
cd "$SRC" || exit 1
mkdir -p "$OUT"

ALL="a-jlreq-lualatex b-jlreq-uplatex c-jlreq-platex d-ltjtarticle-lualatex e-tarticle-platex f-utarticle-uplatex g-jlreq-lualatex-ruby"
[ $# -gt 0 ] && ALL="$*"

build_lua() {
  local n="$1"
  rm -f "$OUT/$n.pdf"
  lualatex -interaction=nonstopmode -halt-on-error -output-directory="$OUT" "$n.tex" > "$OUT/$n.stdout" 2>&1
  local rc=$?
  echo "[$n] lualatex exit=$rc"
  [ $rc -ne 0 ] && tail -15 "$OUT/$n.stdout"
  return $rc
}
build_dvi() {
  local n="$1" e="$2"
  rm -f "$OUT/$n.pdf" "$OUT/$n.dvi"
  "$e" -interaction=nonstopmode -halt-on-error -output-directory="$OUT" "$n.tex" > "$OUT/$n.stdout" 2>&1
  local rc=$?
  echo "[$n] $e exit=$rc"
  [ $rc -ne 0 ] && tail -15 "$OUT/$n.stdout" && return $rc
  # pLaTeX/upLaTeX 的 tate DVI 不带 papersize special，dvipdfmx 会用默认 A4；
  # 显式给 A5（= 148mm x 210mm = 419.5276bp x 595.2756bp）。
  dvipdfmx -p a5 -o "$OUT/$n.pdf" "$OUT/$n.dvi" > "$OUT/$n.dvipdfmx.log" 2>&1
  rc=$?
  echo "[$n] dvipdfmx exit=$rc"
  [ $rc -ne 0 ] && tail -15 "$OUT/$n.dvipdfmx.log"
  return $rc
}

for n in $ALL; do
  case "$n" in
    a-jlreq-lualatex|d-ltjtarticle-lualatex|g-jlreq-lualatex-ruby) build_lua "$n" ;;
    b-jlreq-uplatex|f-utarticle-uplatex) build_dvi "$n" uplatex ;;
    c-jlreq-platex|e-tarticle-platex) build_dvi "$n" platex ;;
    *) echo "unknown variant: $n"; exit 1 ;;
  esac
done
