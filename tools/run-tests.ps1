#Requires -Version 7.0
<#
.SYNOPSIS
    tategaki 排印测试 / 样张渲染 / 量测汇总 / 拼图。

.DESCRIPTION
    1. tests/*.typ —— 跳过 `_*.typ` 草稿；`common.typ` 是公共库，照样编译但标成 lib。
       每个文件编译到 tests/out/<name>.pdf，要求退出码 0：断言失败会 panic，
       所以「编译失败」=「测试失败」。
    2. 用 `typst eval 'query(<tategaki-measure>).map(e => e.value)' --in <file> --format json`
       读 measure-log 写下的 metadata，汇总进 tests/out/measure.json
       （形如 { "<file>": [ { "name": ..., "value": ... } ] }）。
       这个 typst build 没有 `typst query` 子命令，所以用 eval。
    3. examples/*.typ —— 编译成 examples/out/<name>-{p}.png（--ppi，默认 200）。
       examples/out/ 里已有的历史文件一律不删。
    4. -Sheet —— 调 tools/contact-sheet.py 给 examples/out 及其一级子目录
       （跳过 `_` 开头的目录）各出一张拼图：tests/out/sheet-<dir>.png。
    5. 写 tests/out/last-run.json；并重写 docs/typesetting-tests.md 里
       `<!-- last-run:start -->` / `<!-- last-run:end -->` 之间的「最近一次运行」。

    任何单个文件失败（正在被别的 agent 改、编译不过、超时……）都只记成一行 fail，
    不中止整轮。退出码：0 = 全过；1 = 有失败；2 = 脚本自身跑不起来（找不到 typst 等）。

.PARAMETER Bin
    带竖排内核的 typst 可执行文件。

.PARAMETER Root
    tategaki 宏包仓库根目录（默认是本脚本的上一级）。

.PARAMETER Ppi
    样张 PNG 的分辨率（默认 200）。

.PARAMETER Only
    通配符，只跑匹配的文件（匹配不含扩展名的名字 / 文件名 / 相对路径，可逗号分隔）。
    给了 -Only 就不再跳过 `_*.typ` 草稿，例如 `-Only '_smoke*'`。

.PARAMETER Sheet
    跑完后生成样张拼图。

.PARAMETER Cols
    拼图列数（默认 4）。

.PARAMETER SheetMax
    每张拼图最多放几张（默认 60，0 = 不限）。

.PARAMETER Python
    跑 contact-sheet.py 用的 python（需要 Pillow）。

.PARAMETER TimeoutSec
    单个 typst / python 调用的超时秒数（默认 600）。

.PARAMETER SkipTests / SkipExamples
    只跑另一半。

.PARAMETER NoDoc
    不重写 docs/typesetting-tests.md 的「最近一次运行」。

.EXAMPLE
    pwsh -NoProfile -File tools/run-tests.ps1

.EXAMPLE
    pwsh -NoProfile -File tools/run-tests.ps1 -Only ja,tw -Sheet

.EXAMPLE
    pwsh -NoProfile -File tools/run-tests.ps1 -Only '_smoke*' -SkipExamples
#>
[CmdletBinding()]
param(
  [string]$Bin = 'C:\Users\mei\dsh\.research\vertical-typesetting\bin\typst-vertical.exe',
  [string]$Root = (Split-Path -Parent $PSScriptRoot),
  [ValidateRange(1, 2400)][int]$Ppi = 200,
  [string[]]$Only,
  [switch]$Sheet,
  [ValidateRange(1, 16)][int]$Cols = 4,
  [ValidateRange(0, 4096)][int]$SheetMax = 60,
  [string]$Python = 'C:\Users\mei\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\python\python.exe',
  [ValidateRange(1, 7200)][int]$TimeoutSec = 600,
  [switch]$SkipTests,
  [switch]$SkipExamples,
  [switch]$NoDoc
)

$ErrorActionPreference = 'Stop'

# tests/ 下这些是公共库而不是测试：照样编译（坏了要能早点看见），但标成 lib。
$LibFiles = @('common.typ')

# 量测读取表达式：metadata 元素 -> 它的 value（measure-log 写的就是 (name:, value:)）。
$MeasureExpr = 'query(<tategaki-measure>).map(e => e.value)'

# ─────────────────────────────────────────────────────────────────────────────
# 小工具
# ─────────────────────────────────────────────────────────────────────────────

function Get-DisplayWidth {
  param([string]$Text)
  if ([string]::IsNullOrEmpty($Text)) { return 0 }
  $w = 0
  foreach ($ch in $Text.ToCharArray()) {
    $c = [int][char]$ch
    if (($c -ge 0x1100 -and $c -le 0x115F) -or
        ($c -ge 0x2E80 -and $c -le 0xA4CF) -or
        ($c -ge 0xAC00 -and $c -le 0xD7A3) -or
        ($c -ge 0xF900 -and $c -le 0xFAFF) -or
        ($c -ge 0xFE30 -and $c -le 0xFE6F) -or
        ($c -ge 0xFF00 -and $c -le 0xFF60) -or
        ($c -ge 0xFFE0 -and $c -le 0xFFE6)) {
      $w += 2
    } else {
      $w += 1
    }
  }
  return $w
}

function Format-Cell {
  param([string]$Text, [int]$Width)
  $pad = $Width - (Get-DisplayWidth $Text)
  if ($pad -le 0) { return $Text }
  return $Text + (' ' * $pad)
}

function Get-NaturalSortKey {
  param([string]$Text)
  # smoke-2.png 排在 smoke-10.png 前面：把数字段补零后当字符串比。
  $sb = [System.Text.StringBuilder]::new()
  foreach ($p in [regex]::Split($Text, '(\d+)')) {
    if ($p -match '^\d+$') {
      [void]$sb.Append(('{0:D12}' -f [int64]$p))
    } else {
      [void]$sb.Append($p.ToLowerInvariant())
    }
  }
  return $sb.ToString()
}

function Invoke-Process {
  param(
    [Parameter(Mandatory)][string]$FilePath,
    [string[]]$Arguments = @(),
    [int]$TimeoutSec = 600,
    [string]$WorkingDirectory
  )
  $psi = [System.Diagnostics.ProcessStartInfo]::new($FilePath)
  foreach ($a in $Arguments) { [void]$psi.ArgumentList.Add([string]$a) }
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.CreateNoWindow = $true
  $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
  $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
  if ($WorkingDirectory) { $psi.WorkingDirectory = $WorkingDirectory }

  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $proc = [System.Diagnostics.Process]::Start($psi)
  $outTask = $proc.StandardOutput.ReadToEndAsync()
  $errTask = $proc.StandardError.ReadToEndAsync()
  $timedOut = $false
  if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
    $timedOut = $true
    try { $proc.Kill($true) } catch { }
    try { [void]$proc.WaitForExit(5000) } catch { }
  } else {
    $proc.WaitForExit()
  }
  $sw.Stop()
  $code = try { $proc.ExitCode } catch { -1 }
  $stdout = try { $outTask.GetAwaiter().GetResult() } catch { '' }
  $stderr = try { $errTask.GetAwaiter().GetResult() } catch { '' }
  $proc.Dispose()
  return [pscustomobject]@{
    ExitCode  = $code
    StdOut    = $stdout
    StdErr    = $stderr
    Seconds   = $sw.Elapsed.TotalSeconds
    TimedOut  = $timedOut
  }
}

function Get-Diagnostics {
  param([string]$StdErr, [string]$StdOut, [string]$RootPath)
  $lines = @()
  foreach ($stream in @($StdErr, $StdOut)) {
    if ($stream) { $lines += ($stream -split "`r?`n") }
  }
  $lines = @($lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
  $errors = @($lines | Where-Object { $_ -match '(^|\s)error(:|\s)' })
  $warnings = @($lines | Where-Object { $_ -match '(^|\s)warning(:|\s)' })
  if ($errors.Count -eq 0) { $errors = $lines }
  $short = @()
  foreach ($e in ($errors | Select-Object -First 2)) {
    $s = $e.Replace('\\?\' + $RootPath + '\', '').Replace($RootPath + '\', '')
    # 短诊断格式是 `<位置>: error: <消息>`；位置里的反斜杠换成正斜杠，消息原样保留。
    $m = [regex]::Match($s, '^(?<loc>.+?): (?<rest>(error|warning): .*)$')
    if ($m.Success) {
      $loc = $m.Groups['loc'].Value
      if ($loc.StartsWith('\\?\')) { $loc = $loc.Substring(4) }
      $s = $loc.Replace('\', '/') + ': ' + $m.Groups['rest'].Value
    }
    $short += $s
  }
  $summary = ($short -join ' ; ')
  if ($summary.Length -gt 180) { $summary = $summary.Substring(0, 179) + [char]0x2026 }
  return [pscustomobject]@{
    Errors   = $errors.Count
    Warnings = $warnings.Count
    Summary  = $summary
  }
}

function Write-LogFile {
  param(
    [string]$Path,
    [string]$FilePath,
    [string[]]$Arguments,
    [object]$Result,
    [string]$Note = ''
  )
  $sb = [System.Text.StringBuilder]::new()
  [void]$sb.AppendLine("# $(Get-Date -Format o)")
  if ($Note) { [void]$sb.AppendLine("# $Note") }
  [void]$sb.AppendLine("# exe: $FilePath")
  [void]$sb.AppendLine("# args: " + (($Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '))
  if ($Result) {
    [void]$sb.AppendLine("# exit: $($Result.ExitCode)  seconds: $([math]::Round($Result.Seconds, 3))  timedOut: $($Result.TimedOut)")
    [void]$sb.AppendLine('--- stdout ---')
    [void]$sb.AppendLine([string]$Result.StdOut)
    [void]$sb.AppendLine('--- stderr ---')
    [void]$sb.AppendLine([string]$Result.StdErr)
  }
  [System.IO.File]::WriteAllText($Path, $sb.ToString(), [System.Text.UTF8Encoding]::new($false))
}

function Write-ResultTable {
  param([object[]]$Rows)
  $header = @('文件', '类型', '结果', '耗时(s)', '量测', '备注')
  $widths = @()
  for ($i = 0; $i -lt $header.Count; $i++) {
    $w = Get-DisplayWidth $header[$i]
    foreach ($row in $Rows) {
      $cw = Get-DisplayWidth ([string]$row.Cells[$i])
      if ($cw -gt $w) { $w = $cw }
    }
    $widths += $w
  }
  $headCells = @()
  for ($i = 0; $i -lt $header.Count; $i++) { $headCells += (Format-Cell $header[$i] $widths[$i]) }
  Write-Host ('  ' + (($headCells -join '  ').TrimEnd())) -ForegroundColor DarkGray
  foreach ($row in $Rows) {
    $cells = @()
    for ($i = 0; $i -lt $header.Count; $i++) { $cells += (Format-Cell ([string]$row.Cells[$i]) $widths[$i]) }
    $color = switch ($row.Status) {
      'pass' { 'Green' }
      'skip' { 'Yellow' }
      default { 'Red' }
    }
    Write-Host ('  ' + (($cells -join '  ').TrimEnd())) -ForegroundColor $color
  }
}

function ConvertTo-MarkdownCell {
  param([string]$Text)
  if ([string]::IsNullOrEmpty($Text)) { return '' }
  $t = $Text.Replace('|', '\|').Replace("`r", ' ').Replace("`n", ' ')
  if ($t.Length -gt 200) { $t = $t.Substring(0, 199) + [char]0x2026 }
  return $t
}

function Write-Utf8 {
  param([string]$Path, [string]$Text)
  [System.IO.File]::WriteAllText($Path, $Text, [System.Text.UTF8Encoding]::new($false))
}

# ─────────────────────────────────────────────────────────────────────────────
# 0. 环境
# ─────────────────────────────────────────────────────────────────────────────

if (-not (Test-Path -LiteralPath $Bin -PathType Leaf)) {
  Write-Host "run-tests: 找不到 typst：$Bin" -ForegroundColor Red
  exit 2
}
if (-not (Test-Path -LiteralPath $Root -PathType Container)) {
  Write-Host "run-tests: 找不到仓库根目录：$Root" -ForegroundColor Red
  exit 2
}
$Root = (Resolve-Path -LiteralPath $Root).Path
$testsDir = Join-Path $Root 'tests'
$examplesDir = Join-Path $Root 'examples'
$testsOut = Join-Path $Root 'tests/out'
$examplesOut = Join-Path $Root 'examples/out'
$logDir = Join-Path $testsOut 'log'
$measurePath = Join-Path $testsOut 'measure.json'
$lastRunPath = Join-Path $testsOut 'last-run.json'
$docPath = Join-Path $Root 'docs/typesetting-tests.md'
$measureLabel = 'tests/out/measure.json'
$lastRunLabel = 'tests/out/last-run.json'

New-Item -ItemType Directory -Force -Path $testsOut, $examplesOut, $logDir | Out-Null

$fontPaths = @()
$fpBench = Join-Path $Root 'bench/fonts'
if (Test-Path -LiteralPath $fpBench -PathType Container) { $fontPaths += $fpBench }
$fpLocal = Join-Path (Split-Path -Parent $Root) 'fonts-local'
if (Test-Path -LiteralPath $fpLocal -PathType Container) { $fontPaths += $fpLocal }

$typstArgsTail = @('--root', $Root)
foreach ($fp in $fontPaths) { $typstArgsTail += @('--font-path', $fp) }
$typstArgsTail += @('--diagnostic-format', 'short')

$runStart = Get-Date
$verProc = Invoke-Process -FilePath $Bin -Arguments @('--version') -TimeoutSec 60
$typstVersion = if ($verProc.ExitCode -eq 0) { $verProc.StdOut.Trim() } else { 'unknown' }

# 注意：$Only 是参数名，PowerShell 变量不区分大小写，派生出来的匹配表要用别的名字，
# 否则 `$only = @()` 会把参数本身清掉。
$onlyPatterns = @()
if ($Only) {
  foreach ($item in $Only) {
    foreach ($p in ([string]$item -split ',')) {
      if ($p.Trim()) { $onlyPatterns += $p.Trim() }
    }
  }
}

function Test-Target {
  param([System.IO.FileInfo]$File, [string]$RelPath)
  if ($onlyPatterns.Count -gt 0) {
    $base = [System.IO.Path]::GetFileNameWithoutExtension($File.Name)
    foreach ($p in $onlyPatterns) {
      if ($base -like $p -or $File.Name -like $p -or $RelPath -like $p) { return $true }
    }
    return $false
  }
  return -not $File.Name.StartsWith('_')
}

Write-Host ''
Write-Host 'tategaki 排印测试' -ForegroundColor Cyan
Write-Host "  typst : $typstVersion"
Write-Host "  bin   : $Bin"
Write-Host "  root  : $Root"
Write-Host "  ppi   : $Ppi"
Write-Host "  only  : $(if ($onlyPatterns.Count) { $onlyPatterns -join ', ' } else { '(全部；跳过 _*.typ 草稿)' })"
Write-Host "  sheet : $(if ($Sheet) { "yes (cols=$Cols, max=$SheetMax)" } else { 'no' })"

# ─────────────────────────────────────────────────────────────────────────────
# 1. 收集目标
# ─────────────────────────────────────────────────────────────────────────────

$targets = @()
if (-not $SkipTests -and (Test-Path -LiteralPath $testsDir -PathType Container)) {
  foreach ($f in (Get-ChildItem -LiteralPath $testsDir -File -Filter '*.typ' | Where-Object { $_.Extension -eq '.typ' } | Sort-Object Name)) {
    $rel = "tests/$($f.Name)"
    if (-not (Test-Target $f $rel)) { continue }
    $kind = if ($LibFiles -contains $f.Name) { 'lib' } else { 'test' }
    $targets += [pscustomobject]@{
      Kind = $kind
      Name = $f.BaseName
      Src  = $f.FullName
      Rel  = $rel
      Out  = (Join-Path $testsOut ($f.BaseName + '.pdf'))
    }
  }
}
if (-not $SkipExamples -and (Test-Path -LiteralPath $examplesDir -PathType Container)) {
  foreach ($f in (Get-ChildItem -LiteralPath $examplesDir -File -Filter '*.typ' | Where-Object { $_.Extension -eq '.typ' } | Sort-Object Name)) {
    $rel = "examples/$($f.Name)"
    if (-not (Test-Target $f $rel)) { continue }
    $targets += [pscustomobject]@{
      Kind = 'example'
      Name = $f.BaseName
      Src  = $f.FullName
      Rel  = $rel
      Out  = (Join-Path $examplesOut ($f.BaseName + '-{p}.png'))
    }
  }
}

if ($targets.Count -eq 0) {
  Write-Host ''
  Write-Host 'run-tests: 没有匹配到任何 .typ 文件（检查 -Only / -SkipTests / -SkipExamples）' -ForegroundColor Yellow
  exit 2
}

# ─────────────────────────────────────────────────────────────────────────────
# 2. 编译 + 量测
# ─────────────────────────────────────────────────────────────────────────────

$results = @()
$measureNodes = [System.Text.Json.Nodes.JsonObject]::new()   # 本轮量测：rel path -> JsonArray

foreach ($t in $targets) {
  $r = [ordered]@{
    kind            = $t.Kind
    file            = $t.Rel
    name            = $t.Name
    status          = 'fail'
    exitCode        = $null
    seconds         = 0.0
    compileSeconds  = 0.0
    querySeconds    = 0.0
    warnings        = 0
    error           = ''
    measures        = $null
    outputs         = @()
    log             = ''
  }
  $logPath = Join-Path $logDir ("{0}-{1}.log" -f $t.Kind, $t.Name)
  $r['log'] = "tests/out/log/$($t.Kind)-$($t.Name).log"

  try {
    $compileArgs = @('--color', 'never', 'compile', $t.Src, $t.Out)
    if ($t.Kind -eq 'example') { $compileArgs += @('--format', 'png', '--ppi', "$Ppi") }
    $compileArgs += $typstArgsTail

    $startedUtc = (Get-Date).ToUniversalTime()
    $c = Invoke-Process -FilePath $Bin -Arguments $compileArgs -TimeoutSec $TimeoutSec -WorkingDirectory $Root
    $r['exitCode'] = $c.ExitCode
    $r['compileSeconds'] = [math]::Round($c.Seconds, 3)
    $r['seconds'] = [math]::Round($c.Seconds, 3)
    $diag = Get-Diagnostics -StdErr $c.StdErr -StdOut $c.StdOut -RootPath $Root
    $r['warnings'] = $diag.Warnings
    Write-LogFile -Path $logPath -FilePath $Bin -Arguments $compileArgs -Result $c

    if ($c.TimedOut) {
      $r['error'] = "超时（>$TimeoutSec s）"
    } elseif ($c.ExitCode -ne 0) {
      $r['error'] = if ($diag.Summary) { $diag.Summary } else { "typst compile 退出码 $($c.ExitCode)" }
    } else {
      $r['status'] = 'pass'
      if ($t.Kind -eq 'example') {
        # 本次编译写出的 PNG（按 mtime 认，不动历史文件）
        $produced = @(Get-ChildItem -LiteralPath $examplesOut -File -Filter "$($t.Name)-*.png" -ErrorAction SilentlyContinue |
          Where-Object { $_.LastWriteTimeUtc -ge $startedUtc } |
          Sort-Object { Get-NaturalSortKey $_.Name })
        $r['outputs'] = @($produced | ForEach-Object {
            [System.IO.Path]::GetRelativePath($Root, $_.FullName).Replace('\', '/')
          })
      } else {
        $r['outputs'] = @([System.IO.Path]::GetRelativePath($Root, $t.Out).Replace('\', '/'))

        # 量测：eval 里再编译一遍文档，读 <tategaki-measure>
        $queryArgs = @('--color', 'never', 'eval', $MeasureExpr, '--in', $t.Src, '--format', 'json') + $typstArgsTail
        $q = Invoke-Process -FilePath $Bin -Arguments $queryArgs -TimeoutSec $TimeoutSec -WorkingDirectory $Root
        $r['querySeconds'] = [math]::Round($q.Seconds, 3)
        $r['seconds'] = [math]::Round($c.Seconds + $q.Seconds, 3)
        Write-LogFile -Path $logPath -FilePath $Bin -Arguments $queryArgs -Result $q -Note 'measure query（接在 compile 之后）'

        if ($q.TimedOut) {
          $r['status'] = 'fail'
          $r['error'] = "量测查询超时（>$TimeoutSec s）"
        } elseif ($q.ExitCode -ne 0) {
          $r['status'] = 'fail'
          $qd = Get-Diagnostics -StdErr $q.StdErr -StdOut $q.StdOut -RootPath $Root
          $r['error'] = '量测查询失败: ' + $qd.Summary
        } else {
          $txt = $q.StdOut.Trim()
          try {
            if ($txt) {
              $node = [System.Text.Json.Nodes.JsonNode]::Parse($txt)
              if ($node -isnot [System.Text.Json.Nodes.JsonArray]) {
                $arr = [System.Text.Json.Nodes.JsonArray]::new()
                $arr.Add($node)
                $node = $arr
              }
            } else {
              $node = [System.Text.Json.Nodes.JsonArray]::new()
            }
            $measureNodes[$t.Rel] = $node
            $r['measures'] = [int]$node.Count
          } catch {
            $r['status'] = 'fail'
            $r['error'] = '量测 JSON 解析失败: ' + $_.Exception.Message
          }
        }
      }
    }
  } catch {
    $r['status'] = 'fail'
    $r['error'] = '脚本异常: ' + $_.Exception.Message
  }

  $results += $r
}

# ─────────────────────────────────────────────────────────────────────────────
# 3. measure.json（合并旧条目，只保留源文件还在的）
# ─────────────────────────────────────────────────────────────────────────────

$measureCount = 0
$measureOtherFiles = @()   # measure.json 里保留的、本轮没跑的条目：@{ Key; Count }
try {
  $merged = @{}
  if (Test-Path -LiteralPath $measurePath -PathType Leaf) {
    try {
      $old = [System.Text.Json.Nodes.JsonNode]::Parse((Get-Content -LiteralPath $measurePath -Raw))
      if ($old -is [System.Text.Json.Nodes.JsonObject]) {
        foreach ($prop in $old.AsObject()) {
          $src = Join-Path $Root ($prop.Key -replace '/', '\')
          if (Test-Path -LiteralPath $src -PathType Leaf) { $merged[$prop.Key] = $prop.Value }
        }
      }
    } catch {
      Write-Host "  (measure.json 读不出来，本轮整体重写：$($_.Exception.Message))" -ForegroundColor Yellow
      $merged = @{}
    }
  }
  foreach ($prop in $measureNodes.AsObject()) { $merged[$prop.Key] = $prop.Value }

  $outObj = [System.Text.Json.Nodes.JsonObject]::new()
  foreach ($key in ($merged.Keys | Sort-Object)) {
    # 旧节点还挂在旧文档上，重新解析一份避免「already has a parent」
    $outObj[$key] = [System.Text.Json.Nodes.JsonNode]::Parse($merged[$key].ToJsonString())
    if (-not $measureNodes.ContainsKey($key)) {
      $measureOtherFiles += [pscustomobject]@{ Key = $key; Count = [int]$merged[$key].Count }
    }
  }
  $jsonOpts = [System.Text.Json.JsonSerializerOptions]::new()
  $jsonOpts.WriteIndented = $true
  $jsonOpts.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
  Write-Utf8 -Path $measurePath -Text ($outObj.ToJsonString($jsonOpts) + "`n")
  foreach ($prop in $measureNodes.AsObject()) { $measureCount += [int]$prop.Value.Count }
} catch {
  Write-Host "  (measure.json 写失败：$($_.Exception.Message))" -ForegroundColor Red
}

# ─────────────────────────────────────────────────────────────────────────────
# 4. 拼图
# ─────────────────────────────────────────────────────────────────────────────

$sheetResults = @()
if ($Sheet) {
  $sheetScript = Join-Path $PSScriptRoot 'contact-sheet.py'
  if (-not (Test-Path -LiteralPath $Python -PathType Leaf)) {
    $sheetResults += [ordered]@{
      kind = 'sheet'; file = 'tools/contact-sheet.py'; name = 'contact-sheet'; status = 'fail'
      exitCode = $null; seconds = 0.0; compileSeconds = 0.0; querySeconds = 0.0; warnings = 0
      error = "找不到 python：$Python"; measures = $null; outputs = @(); log = ''
    }
  } elseif (-not (Test-Path -LiteralPath $sheetScript -PathType Leaf)) {
    $sheetResults += [ordered]@{
      kind = 'sheet'; file = 'tools/contact-sheet.py'; name = 'contact-sheet'; status = 'fail'
      exitCode = $null; seconds = 0.0; compileSeconds = 0.0; querySeconds = 0.0; warnings = 0
      error = "找不到 $sheetScript"; measures = $null; outputs = @(); log = ''
    }
  } else {
    $dirs = @()
    if (Test-Path -LiteralPath $examplesOut -PathType Container) {
      $dirs += $examplesOut
      $dirs += @(Get-ChildItem -LiteralPath $examplesOut -Directory -ErrorAction SilentlyContinue |
        Where-Object { -not $_.Name.StartsWith('_') } |
        Sort-Object Name |
        ForEach-Object { $_.FullName })
    }
    foreach ($dir in $dirs) {
      $relDir = [System.IO.Path]::GetRelativePath($Root, $dir).Replace('\', '/')
      $slug = $relDir.Replace('/', '-')
      $sheetOut = Join-Path $testsOut "sheet-$slug.png"
      $pyArgs = @($sheetScript, $dir, '-o', $sheetOut, '--cols', "$Cols")
      if ($SheetMax -gt 0) { $pyArgs += @('--max', "$SheetMax") }

      $sr = [ordered]@{
        kind = 'sheet'; file = $relDir; name = $slug; status = 'fail'
        exitCode = $null; seconds = 0.0; compileSeconds = 0.0; querySeconds = 0.0; warnings = 0
        error = ''; measures = $null; outputs = @(); log = ''
      }
      try {
        $p = Invoke-Process -FilePath $Python -Arguments $pyArgs -TimeoutSec $TimeoutSec -WorkingDirectory $Root
        $sr['exitCode'] = $p.ExitCode
        $sr['seconds'] = [math]::Round($p.Seconds, 3)
        $sr['compileSeconds'] = $sr['seconds']
        $info = $null
        if ($p.StdOut.Trim()) {
          try { $info = $p.StdOut.Trim() | ConvertFrom-Json } catch { $info = $null }
        }
        if ($p.TimedOut) {
          $sr['error'] = "超时（>$TimeoutSec s）"
        } elseif ($p.ExitCode -eq 0) {
          $sr['status'] = 'pass'
          $sr['outputs'] = @("tests/out/sheet-$slug.png")
          if ($info) {
            $note = "$($info.images) 张"
            if ($info.truncated) { $note += "（只放前 $SheetMax 张）" }
            if ($info.skipped -and $info.skipped.Count -gt 0) { $note += "，跳过 $($info.skipped.Count) 张读不出来的" }
            $sr['error'] = ''
            $sr['warnings'] = 0
            $sr['note'] = $note
          }
        } elseif ($p.ExitCode -eq 2 -and $p.StdErr -match 'no images matching') {
          # 目录里没有可拼的 PNG：不是失败
          $sr['status'] = 'skip'
          $sr['error'] = '目录里没有 PNG'
        } else {
          $sr['error'] = (($p.StdErr -split "`r?`n") | Where-Object { $_.Trim() } | Select-Object -Last 2) -join ' ; '
        }
      } catch {
        $sr['error'] = '脚本异常: ' + $_.Exception.Message
      }
      $sheetResults += $sr
    }
  }
}

# ─────────────────────────────────────────────────────────────────────────────
# 5. 表格 + 汇总
# ─────────────────────────────────────────────────────────────────────────────

$allRows = @($results) + @($sheetResults)

function New-RowCells {
  param([System.Collections.IDictionary]$R)
  $note = ''
  if ($R['status'] -eq 'fail') {
    $note = $R['error']
  } else {
    $bits = @()
    if ($R.Contains('note') -and $R['note']) { $bits += $R['note'] }
    if ($R['kind'] -eq 'example' -and $R['outputs'].Count -gt 0) { $bits += "$($R['outputs'].Count) png" }
    if ($R['warnings'] -gt 0) { $bits += "warn x$($R['warnings'])" }
    $note = ($bits -join ', ')
  }
  $measures = if ($null -eq $R['measures']) { '-' } else { [string]$R['measures'] }
  return @(
    $R['file'],
    $R['kind'],
    $R['status'],
    ('{0:0.00}' -f $R['seconds']),
    $measures,
    $note
  )
}

$tableRows = @()
foreach ($r in $allRows) {
  $tableRows += [pscustomobject]@{ Status = $r['status']; Cells = (New-RowCells $r) }
}

Write-Host ''
Write-ResultTable -Rows $tableRows

function Get-Counts {
  param([object[]]$Rows, [string]$Kind)
  $sel = @($Rows | Where-Object { $_['kind'] -eq $Kind })
  $pass = @($sel | Where-Object { $_['status'] -eq 'pass' }).Count
  $fail = @($sel | Where-Object { $_['status'] -eq 'fail' }).Count
  $skip = @($sel | Where-Object { $_['status'] -eq 'skip' }).Count
  return [pscustomobject]@{ Total = $sel.Count; Passed = $pass; Failed = $fail; Skipped = $skip }
}
$cTest = Get-Counts $allRows 'test'
$cLib = Get-Counts $allRows 'lib'
$cEx = Get-Counts $allRows 'example'
$cSheet = Get-Counts $allRows 'sheet'
$failedTotal = $cTest.Failed + $cLib.Failed + $cEx.Failed + $cSheet.Failed

$runEnd = Get-Date
$totalSeconds = [math]::Round(($runEnd - $runStart).TotalSeconds, 2)

Write-Host ''
Write-Host ('汇总：tests {0}/{1} · lib {2}/{3} · examples {4}/{5} · 拼图 {6}/{7} · 量测 {8} 条 · 失败 {9} · {10} s' -f `
    $cTest.Passed, $cTest.Total, $cLib.Passed, $cLib.Total, $cEx.Passed, $cEx.Total, `
    $cSheet.Passed, $cSheet.Total, $measureCount, $failedTotal, $totalSeconds) -ForegroundColor Cyan
Write-Host "  measure → $measureLabel"
Write-Host "  last-run → $lastRunLabel"
if ($Sheet) { Write-Host '  sheets → tests/out/sheet-*.png' }

# ─────────────────────────────────────────────────────────────────────────────
# 6. last-run.json
# ─────────────────────────────────────────────────────────────────────────────

function ConvertTo-PlainResult {
  param([System.Collections.IDictionary]$R)
  $o = [ordered]@{
    kind           = $R['kind']
    file           = $R['file']
    status         = $R['status']
    exitCode       = $R['exitCode']
    seconds        = $R['seconds']
    compileSeconds = $R['compileSeconds']
    querySeconds   = $R['querySeconds']
    warnings       = $R['warnings']
    error          = $R['error']
    measures       = $R['measures']
    outputs        = @($R['outputs'])
    log            = $R['log']
  }
  if ($R.Contains('note')) { $o['note'] = $R['note'] }
  return $o
}

$lastRun = [ordered]@{
  schema     = 1
  startedAt  = $runStart.ToString('o')
  finishedAt = $runEnd.ToString('o')
  seconds    = $totalSeconds
  typst      = $typstVersion
  bin        = $Bin
  root       = $Root
  ppi        = $Ppi
  only       = @($onlyPatterns)
  sheet      = [bool]$Sheet
  counts     = [ordered]@{
    tests    = [ordered]@{ total = $cTest.Total; passed = $cTest.Passed; failed = $cTest.Failed; skipped = $cTest.Skipped }
    lib      = [ordered]@{ total = $cLib.Total; passed = $cLib.Passed; failed = $cLib.Failed; skipped = $cLib.Skipped }
    examples = [ordered]@{ total = $cEx.Total; passed = $cEx.Passed; failed = $cEx.Failed; skipped = $cEx.Skipped }
    sheets   = [ordered]@{ total = $cSheet.Total; passed = $cSheet.Passed; failed = $cSheet.Failed; skipped = $cSheet.Skipped }
    measures = $measureCount
    failed   = $failedTotal
  }
  results    = @($results | ForEach-Object { ConvertTo-PlainResult $_ })
  sheets     = @($sheetResults | ForEach-Object { ConvertTo-PlainResult $_ })
  outputs    = [ordered]@{
    measure = $measureLabel
    lastRun = $lastRunLabel
    logDir  = 'tests/out/log'
  }
}
try {
  Write-Utf8 -Path $lastRunPath -Text (($lastRun | ConvertTo-Json -Depth 12) + "`n")
} catch {
  Write-Host "  (last-run.json 写失败：$($_.Exception.Message))" -ForegroundColor Red
}

# ─────────────────────────────────────────────────────────────────────────────
# 7. 重写 docs/typesetting-tests.md 的「最近一次运行」
# ─────────────────────────────────────────────────────────────────────────────

if (-not $NoDoc) {
  if (Test-Path -LiteralPath $docPath -PathType Leaf) {
    try {
      $startMarker = '<!-- last-run:start -->'
      $endMarker = '<!-- last-run:end -->'
      $sb = [System.Text.StringBuilder]::new()
      [void]$sb.AppendLine($startMarker)
      [void]$sb.AppendLine('<!-- 本节由 tools/run-tests.ps1 生成（数据来自 tests/out/last-run.json），请勿手改。 -->')
      [void]$sb.AppendLine()
      $scope = if ($onlyPatterns.Count) { "-Only ``$($onlyPatterns -join ', ')``" } else { '全部（跳过 `_*.typ` 草稿）' }
      [void]$sb.AppendLine("- 时间：$($runEnd.ToString('yyyy-MM-dd HH:mm:ss zzz'))（耗时 $totalSeconds s）")
      [void]$sb.AppendLine("- typst：``$typstVersion`` — ``$Bin``")
      [void]$sb.AppendLine("- 范围：$scope · ppi $Ppi · -Sheet $(if ($Sheet) { '是' } else { '否' })")
      [void]$sb.AppendLine("- 结果：tests $($cTest.Passed)/$($cTest.Total) · lib $($cLib.Passed)/$($cLib.Total) · examples $($cEx.Passed)/$($cEx.Total) · 拼图 $($cSheet.Passed)/$($cSheet.Total) · 量测 $measureCount 条 · **失败 $failedTotal**")
      [void]$sb.AppendLine()
      [void]$sb.AppendLine('| 文件 | 类型 | 结果 | 耗时 (s) | 量测 | 备注 |')
      [void]$sb.AppendLine('|---|---|---|---|---|---|')
      foreach ($r in $allRows) {
        $cells = New-RowCells $r
        $mdCells = @()
        for ($i = 0; $i -lt $cells.Count; $i++) {
          $txt = ConvertTo-MarkdownCell ([string]$cells[$i])
          if ($i -eq 0) { $txt = '`' + $txt + '`' }
          $mdCells += $txt
        }
        [void]$sb.AppendLine('| ' + ($mdCells -join ' | ') + ' |')
      }
      if ($measureCount -gt 0) {
        [void]$sb.AppendLine()
        [void]$sb.AppendLine('量测明细（`tests/out/measure.json` 里本轮的部分）：')
        [void]$sb.AppendLine()
        [void]$sb.AppendLine('| 文件 | name | value |')
        [void]$sb.AppendLine('|---|---|---|')
        $compactOpts = [System.Text.Json.JsonSerializerOptions]::new()
        $compactOpts.Encoder = [System.Text.Encodings.Web.JavaScriptEncoder]::UnsafeRelaxedJsonEscaping
        $shown = 0
        foreach ($prop in $measureNodes.AsObject()) {
          foreach ($entry in $prop.Value.AsArray()) {
            if ($shown -ge 300) { break }
            $name = $null
            $value = $null
            try { $name = $entry['name'] } catch { $name = $null }
            try { $value = $entry['value'] } catch { $value = $null }
            $nameText = if ($null -eq $name) { '?' } else { [string]$name }
            $valueText = if ($null -eq $value) { 'null' } else { $value.ToJsonString($compactOpts) }
            $valueText = ConvertTo-MarkdownCell $valueText
            [void]$sb.AppendLine("| ``$($prop.Key)`` | ``$nameText`` | ``$valueText`` |")
            $shown++
          }
        }
        if ($shown -ge 300) { [void]$sb.AppendLine('| … | … | （超过 300 条，完整数据见 `tests/out/measure.json`） |') }
      }
      if ($measureOtherFiles.Count -gt 0) {
        $kept = @($measureOtherFiles | Where-Object { $_.Count -gt 0 })
        if ($kept.Count -gt 0) {
          [void]$sb.AppendLine()
          [void]$sb.AppendLine('`tests/out/measure.json` 里还留着这些文件的量测（来自更早的运行，本轮没跑）：')
          [void]$sb.AppendLine()
          foreach ($o in $kept) {
            [void]$sb.AppendLine("- ``$($o.Key)``（$($o.Count) 条）")
          }
        }
      }
      [void]$sb.AppendLine($endMarker)
      $block = $sb.ToString().TrimEnd()

      $doc = Get-Content -LiteralPath $docPath -Raw
      $s = $doc.IndexOf($startMarker, [StringComparison]::Ordinal)
      if ($s -ge 0) {
        $e = $doc.IndexOf($endMarker, $s, [StringComparison]::Ordinal)
        if ($e -ge 0) {
          $doc = $doc.Substring(0, $s) + $block + $doc.Substring($e + $endMarker.Length)
        } else {
          $doc = $doc.Substring(0, $s) + $block + "`n"
        }
      } else {
        $doc = $doc.TrimEnd() + "`n`n## 最近一次运行`n`n" + $block + "`n"
      }
      Write-Utf8 -Path $docPath -Text $doc
      Write-Host "  doc     → docs/typesetting-tests.md（最近一次运行已更新）"
    } catch {
      Write-Host "  (docs/typesetting-tests.md 更新失败：$($_.Exception.Message))" -ForegroundColor Red
    }
  } else {
    Write-Host "  (没有 $docPath，跳过文档更新)" -ForegroundColor Yellow
  }
}

Write-Host ''
if ($failedTotal -gt 0) {
  Write-Host "结果：有 $failedTotal 个失败" -ForegroundColor Red
  exit 1
}
Write-Host '结果：全部通过' -ForegroundColor Green
exit 0
