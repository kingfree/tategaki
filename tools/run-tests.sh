#!/usr/bin/env bash
# tategaki 排印测试 / 样张渲染 / 量测汇总 / 拼图。
#
# 用法（在 WSL / Linux / macOS / Git Bash 里跑）：
#
#   tools/run-tests.sh                      # 全量：tests + examples，ppi 200
#   tools/run-tests.sh --only ja,tw         # 只跑匹配的文件（逗号分隔的通配符）
#   tools/run-tests.sh --only '_smoke*'     # 草稿只有显式点名才跑
#   tools/run-tests.sh --sheet              # 顺带出样张拼图（用 typst 自己拼，不用 python）
#   BIN=/path/to/typst tools/run-tests.sh   # 指定带竖排内核的 typst
#
# 做什么：
#
#   1. tests/*.typ —— 跳过 `_*.typ` 草稿；`common.typ` 是公共库，照样编译但标成 lib。
#      每个文件编译到 tests/out/<name>.pdf，要求退出码 0：断言失败会 panic，
#      所以「编译失败」=「测试失败」。
#   2. 用 `typst eval 'query(<tategaki-measure>).map(e => e.value)' --in <file> --format json`
#      读 measure-log 写下的 metadata，汇总进 tests/out/measure.json。
#   3. examples/*.typ —— 编译成 examples/out/<name>-{p}.png（--ppi，默认 200）。
#      examples/out/ 里已有的历史文件一律不删。
#   4. --sheet —— 给 examples/out 及其一级子目录（跳过 `_` 开头的目录）各出一张拼图
#      tests/out/sheet-<dir>.png。拼图是**生成一份 typst 源码再编译**（tools/sheet.typ 模板），
#      不依赖 python / Pillow。
#   5. 写 tests/out/last-run.json，并重写 docs/typesetting-tests.md 里
#      `<!-- last-run:start -->` / `<!-- last-run:end -->` 之间的「最近一次运行」。
#
# 任何单个文件失败（正在被别的 agent 改、编译不过、超时……）都只记成一行 fail，
# 不中止整轮。退出码：0 = 全过；1 = 有失败；2 = 脚本自身跑不起来（找不到 typst 等）。

set -uo pipefail

SELF_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$SELF_DIR/.." && pwd)

BIN="${BIN:-}"
PPI=200
ONLY=""
SHEET=0
COLS=4
SHEET_MAX=60
TIMEOUT=600
SKIP_TESTS=0
SKIP_EXAMPLES=0
NO_DOC=0

usage() {
  sed -n '2,32p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --bin) BIN="$2"; shift 2 ;;
    --root) ROOT=$(cd "$2" && pwd); shift 2 ;;
    --ppi) PPI="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    --sheet) SHEET=1; shift ;;
    --cols) COLS="$2"; shift 2 ;;
    --sheet-max) SHEET_MAX="$2"; shift 2 ;;
    --timeout) TIMEOUT="$2"; shift 2 ;;
    --skip-tests) SKIP_TESTS=1; shift ;;
    --skip-examples) SKIP_EXAMPLES=1; shift ;;
    --no-doc) NO_DOC=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "不认识的参数：$1（--help 看用法）" >&2; exit 2 ;;
  esac
done

# ── 找 typst ─────────────────────────────────────────────────────────────────
if [ -z "$BIN" ]; then
  if [ -x "$ROOT/../bin/typst-vertical.exe" ]; then
    BIN="$ROOT/../bin/typst-vertical.exe"
  elif command -v typst-vertical >/dev/null 2>&1; then
    BIN=$(command -v typst-vertical)
  elif command -v typst >/dev/null 2>&1; then
    BIN=$(command -v typst)
  else
    echo "找不到 typst：用 --bin 或环境变量 BIN 指定带竖排内核的可执行文件" >&2
    exit 2
  fi
fi
if [ ! -x "$BIN" ] && ! command -v "$BIN" >/dev/null 2>&1; then
  echo "typst 不可执行：$BIN" >&2
  exit 2
fi

cd "$ROOT" || exit 2

OUT="tests/out"
LOGDIR="$OUT/log"
MEASDIR="$OUT/measure"
mkdir -p "$OUT" "$LOGDIR" "$MEASDIR" "examples/out"

# 字体路径：仓库里的 bench/fonts + 上级目录的 fonts-local（存在才加）。
FONT_ARGS=(--font-path "bench/fonts")
if [ -d "../fonts-local" ]; then
  FONT_ARGS+=(--font-path "../fonts-local")
fi

MEASURE_EXPR='query(<tategaki-measure>).map(e => e.value)'
LIB_FILES="common.typ"

RUN_START=$(date +%s)
NOW=$(date '+%Y-%m-%d %H:%M:%S %z')
VERSION=$("$BIN" --version 2>/dev/null | head -1)

# 结果行：kind<TAB>rel<TAB>status<TAB>secs<TAB>measures<TAB>note
RESULTS=()
FAIL=0

# match_only <相对路径>：--only 的通配符匹配（不含扩展名的名字 / 文件名 / 相对路径）。
match_only() {
  local rel="$1" base name
  [ -z "$ONLY" ] && return 0
  base=$(basename "$rel")
  name="${base%.typ}"
  local pat
  local IFS=,
  for pat in $ONLY; do
    # shellcheck disable=SC2053
    if [[ $name == $pat || $base == $pat || $rel == $pat ]]; then return 0; fi
  done
  return 1
}

# run_typst <log> <args...>：带超时跑 typst，返回退出码。
run_typst() {
  local log="$1"; shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$TIMEOUT" "$BIN" "$@" >"$log" 2>&1
  else
    "$BIN" "$@" >"$log" 2>&1
  fi
}

count_warnings() {
  grep -c '^warning' "$1" 2>/dev/null || true
}

# ── 1. tests ─────────────────────────────────────────────────────────────────
if [ "$SKIP_TESTS" -eq 0 ]; then
  for f in tests/*.typ; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    name="${base%.typ}"
    if [ -z "$ONLY" ] && [[ $name == _* ]]; then continue; fi
    match_only "$f" || continue

    kind=test
    case " $LIB_FILES " in *" $base "*) kind=lib ;; esac

    t0=$(date +%s.%N)
    run_typst "$LOGDIR/test-$name.log" compile "$f" "$OUT/$name.pdf" --root . "${FONT_ARGS[@]}"
    rc=$?
    t1=$(date +%s.%N)
    secs=$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.2f", b-a}')

    warn=$(count_warnings "$LOGDIR/test-$name.log")
    note=""
    [ "$warn" -gt 0 ] && note="warn x$warn"

    measures=0
    if [ $rc -eq 0 ]; then
      run_typst "$LOGDIR/measure-$name.log" eval "$MEASURE_EXPR" --in "$f" --format json --root . "${FONT_ARGS[@]}"
      mrc=$?
      if [ $mrc -eq 0 ]; then
        cp "$LOGDIR/measure-$name.log" "$MEASDIR/$name.json"
        measures=$(grep -o '"name"' "$MEASDIR/$name.json" 2>/dev/null | wc -l | tr -d ' ')
      else
        rc=$mrc
        note="${note:+$note, }量测读取失败"
      fi
    fi

    status=pass
    if [ $rc -ne 0 ]; then
      status=fail
      FAIL=$((FAIL + 1))
      first=$(grep -m1 -E '^error' "$LOGDIR/test-$name.log" 2>/dev/null | cut -c1-90)
      note="${note:+$note, }${first:-exit $rc}"
    fi
    RESULTS+=("$kind"$'\t'"$f"$'\t'"$status"$'\t'"$secs"$'\t'"$measures"$'\t'"$note")
  done
fi

# ── 2. examples（顶层 + 一级子目录，如 examples/guji-samples/）────────────────
if [ "$SKIP_EXAMPLES" -eq 0 ]; then
  for f in examples/*.typ examples/*/*.typ; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    name="${base%.typ}"
    match_only "$f" || continue

    # 子目录的样张写到 examples/out/<子目录>/ 下（与历史布局一致）；顶层写到 examples/out/。
    sub=$(dirname "$f")
    outdir="examples/out"
    if [ "$sub" != "examples" ]; then
      outdir="examples/out/${sub#examples/}"
    fi
    mkdir -p "$outdir"

    t0=$(date +%s.%N)
    run_typst "$LOGDIR/example-$name.log" compile "$f" "$outdir/$name-{p}.png" \
      --format png --ppi "$PPI" --root . "${FONT_ARGS[@]}"
    rc=$?
    t1=$(date +%s.%N)
    secs=$(awk -v a="$t0" -v b="$t1" 'BEGIN{printf "%.2f", b-a}')

    warn=$(count_warnings "$LOGDIR/example-$name.log")
    pngs=$(ls "$outdir"/"$name"-*.png 2>/dev/null | wc -l | tr -d ' ')
    note="$pngs png"
    [ "$warn" -gt 0 ] && note="$note, warn x$warn"

    status=pass
    if [ $rc -ne 0 ]; then
      status=fail
      FAIL=$((FAIL + 1))
      first=$(grep -m1 -E '^error' "$LOGDIR/example-$name.log" 2>/dev/null | cut -c1-90)
      note="$note, ${first:-exit $rc}"
    fi
    RESULTS+=("example"$'\t'"$f"$'\t'"$status"$'\t'"$secs"$'\t'"-"$'\t'"$note")
  done
fi

# ── 3. 拼图（生成 typst 源码再编译）──────────────────────────────────────────
SHEETS=0
SHEETS_OK=0
if [ "$SHEET" -eq 1 ]; then
  sheet_dirs=("examples/out")
  for d in examples/out/*/; do
    [ -d "$d" ] || continue
    dname=$(basename "$d")
    [[ $dname == _* ]] && continue
    sheet_dirs+=("examples/out/$dname")
  done
  for d in "${sheet_dirs[@]}"; do
    mapfile -t imgs < <(ls "$d"/*.png 2>/dev/null | sort -V)
    [ "${#imgs[@]}" -eq 0 ] && continue
    if [ "$SHEET_MAX" -gt 0 ] && [ "${#imgs[@]}" -gt "$SHEET_MAX" ]; then
      imgs=("${imgs[@]:0:$SHEET_MAX}")
    fi
    SHEETS=$((SHEETS + 1))
    dname=$(basename "$d")
    sheet_src="$OUT/_sheet-$dname.typ"
    {
      echo "// 由 tools/run-tests.sh 生成：$d 的拼图"
      echo "#let cols = $COLS"
      echo "#let files = ("
      for img in "${imgs[@]}"; do
        rel=$(realpath --relative-to="$OUT" "$img" 2>/dev/null || echo "../$img")
        echo "  \"$rel\","
      done
      echo ")"
      cat tools/sheet.typ
    } > "$sheet_src"
    run_typst "$LOGDIR/sheet-$dname.log" compile "$sheet_src" "$OUT/sheet-$dname.png" \
      --format png --ppi 96 --root . "${FONT_ARGS[@]}"
    if [ $? -eq 0 ]; then
      SHEETS_OK=$((SHEETS_OK + 1))
    else
      FAIL=$((FAIL + 1))
    fi
  done
fi

# ── 4. measure.json（合并：本轮跑过的整段替换，其余保留）──────────────────────
{
  echo "{"
  first=1
  for j in "$MEASDIR"/*.json; do
    [ -e "$j" ] || continue
    name=$(basename "$j" .json)
    key="tests/$name.typ"
    if [ $first -eq 0 ]; then echo ","; fi
    first=0
    printf '  "%s": %s' "$key" "$(tr -d '\n' < "$j")"
  done
  echo
  echo "}"
} > "$OUT/measure.json"

# ── 5. 汇总 ──────────────────────────────────────────────────────────────────
n_test=0; n_test_ok=0; n_lib=0; n_lib_ok=0; n_ex=0; n_ex_ok=0; n_meas=0
for row in "${RESULTS[@]}"; do
  IFS=$'\t' read -r kind rel status secs measures note <<< "$row"
  case "$kind" in
    test) n_test=$((n_test + 1)); [ "$status" = pass ] && n_test_ok=$((n_test_ok + 1)) ;;
    lib) n_lib=$((n_lib + 1)); [ "$status" = pass ] && n_lib_ok=$((n_lib_ok + 1)) ;;
    example) n_ex=$((n_ex + 1)); [ "$status" = pass ] && n_ex_ok=$((n_ex_ok + 1)) ;;
  esac
  [ "$measures" != "-" ] && n_meas=$((n_meas + measures))
done
RUN_END=$(date +%s)
ELAPSED=$((RUN_END - RUN_START))

# last-run.json
{
  echo "{"
  echo "  \"time\": \"$NOW\","
  echo "  \"elapsedSeconds\": $ELAPSED,"
  echo "  \"typst\": \"$VERSION\","
  echo "  \"bin\": \"$BIN\","
  echo "  \"ppi\": $PPI,"
  echo "  \"only\": \"$ONLY\","
  echo "  \"sheet\": $SHEET,"
  echo "  \"summary\": {\"tests\": \"$n_test_ok/$n_test\", \"lib\": \"$n_lib_ok/$n_lib\", \"examples\": \"$n_ex_ok/$n_ex\", \"sheets\": \"$SHEETS_OK/$SHEETS\", \"measures\": $n_meas, \"fail\": $FAIL},"
  echo "  \"results\": ["
  i=0
  for row in "${RESULTS[@]}"; do
    IFS=$'\t' read -r kind rel status secs measures note <<< "$row"
    [ $i -gt 0 ] && echo ","
    i=$((i + 1))
    printf '    {"kind": "%s", "file": "%s", "status": "%s", "seconds": %s, "measures": "%s", "note": "%s"}' \
      "$kind" "$rel" "$status" "$secs" "$measures" "$(printf '%s' "$note" | sed 's/\\/\\\\/g; s/"/\\"/g')"
  done
  echo
  echo "  ]"
  echo "}"
} > "$OUT/last-run.json"

# 文档里的「最近一次运行」
if [ "$NO_DOC" -eq 0 ] && [ -f docs/typesetting-tests.md ]; then
  tmp=$(mktemp)
  {
    echo "<!-- last-run:start -->"
    echo "<!-- 本节由 tools/run-tests.sh 生成（数据来自 tests/out/last-run.json），请勿手改。 -->"
    echo
    echo "- 时间：$NOW（耗时 ${ELAPSED} s）"
    echo "- typst：\`$VERSION\` — \`$BIN\`"
    scope="全部（跳过 \`_*.typ\` 草稿）"
    [ -n "$ONLY" ] && scope="只跑 \`$ONLY\`"
    [ "$SKIP_TESTS" -eq 1 ] && scope="$scope · 跳过 tests"
    [ "$SKIP_EXAMPLES" -eq 1 ] && scope="$scope · 跳过 examples"
    echo "- 范围：$scope · ppi $PPI · 拼图 $([ "$SHEET" -eq 1 ] && echo 是 || echo 否)"
    echo "- 结果：tests $n_test_ok/$n_test · lib $n_lib_ok/$n_lib · examples $n_ex_ok/$n_ex · 拼图 $SHEETS_OK/$SHEETS · 量测 $n_meas 条 · **失败 $FAIL**"
    echo
    echo "| 文件 | 类型 | 结果 | 耗时 (s) | 量测 | 备注 |"
    echo "|---|---|---|---|---|---|"
    for row in "${RESULTS[@]}"; do
      IFS=$'\t' read -r kind rel status secs measures note <<< "$row"
      echo "| \`$rel\` | $kind | $status | $secs | $measures | $note |"
    done
    echo
    echo "量测明细（\`tests/out/measure.json\`）："
    echo
    echo "| 文件 | name | value |"
    echo "|---|---|---|"
    for j in "$MEASDIR"/*.json; do
      [ -e "$j" ] || continue
      name=$(basename "$j" .json)
      # 每个量测条目形如 {"name": "...", "value": ...}；用 sed 拆成三列。
      tr -d '\n' < "$j" \
        | sed 's/},{/}\n{/g; s/^\[//; s/\]$//' \
        | sed 's/^{"name": *"\([^"]*\)", *"value": *\(.*\)}$/| `tests\/'"$name"'.typ` | `\1` | `\2` |/'
    done
    echo "<!-- last-run:end -->"
  } > "$tmp"
  awk -v ins="$tmp" '
    /<!-- last-run:start -->/ { while ((getline line < ins) > 0) print line; skip = 1; next }
    /<!-- last-run:end -->/ { skip = 0; next }
    !skip { print }
  ' docs/typesetting-tests.md > docs/typesetting-tests.md.new
  mv docs/typesetting-tests.md.new docs/typesetting-tests.md
  rm -f "$tmp"
fi

# ── 6. 终端汇总 ──────────────────────────────────────────────────────────────
echo "tategaki 排印测试 · $VERSION · ppi $PPI · ${ELAPSED}s"
printf '%-28s %-8s %-6s %8s %8s  %s\n' 文件 类型 结果 耗时 量测 备注
for row in "${RESULTS[@]}"; do
  IFS=$'\t' read -r kind rel status secs measures note <<< "$row"
  printf '%-28s %-8s %-6s %8s %8s  %s\n' "$rel" "$kind" "$status" "$secs" "$measures" "$note"
done
echo "tests $n_test_ok/$n_test · lib $n_lib_ok/$n_lib · examples $n_ex_ok/$n_ex · 拼图 $SHEETS_OK/$SHEETS · 量测 $n_meas 条 · 失败 $FAIL"

[ "$FAIL" -eq 0 ] && exit 0 || exit 1
