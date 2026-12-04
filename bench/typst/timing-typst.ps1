# timing-typst.ps1 — typst 竖排 fork 编译耗时 / 峰值内存 / PDF 体积
# 用法: pwsh -File timing-typst.ps1 [-Runs 5]
param(
  [int]$Runs = 5,
  [string]$Bin = 'typst',
  [string]$Root = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path $Root 'bench/typst'
$fonts = Join-Path $Root 'bench/fonts'
$jobs = @(
  @{ name = 'neko / vertical';       src = 'bench-neko-nowidow.typ' },
  @{ name = 'neko / horizontal';     src = 'bench-neko-h.typ' },
  @{ name = 'neko-long / vertical';  src = 'bench-neko-long.typ' },
  @{ name = 'neko-long / horizontal'; src = 'bench-neko-long-h.typ' }
)
$rows = @()
foreach ($j in $jobs) {
  $src = Join-Path $dir $j.src
  $pdf = Join-Path $dir ($j.src -replace '\.typ$', '.pdf')
  $times = @()
  $mem = @()
  for ($i = 0; $i -lt $Runs; $i++) {
    $psi = [System.Diagnostics.ProcessStartInfo]::new($Bin)
    $psi.ArgumentList.Add('compile')
    $psi.ArgumentList.Add($src)
    $psi.ArgumentList.Add($pdf)
    $psi.ArgumentList.Add('--root')
    $psi.ArgumentList.Add($Root)
    $psi.ArgumentList.Add('--font-path')
    $psi.ArgumentList.Add($fonts)
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $peak = 0L
    while (-not $p.HasExited) {
      try { $p.Refresh(); if ($p.WorkingSet64 -gt $peak) { $peak = $p.WorkingSet64 } } catch { }
      Start-Sleep -Milliseconds 5
    }
    $p.WaitForExit()
    $sw.Stop()
    $times += $sw.Elapsed.TotalSeconds
    $mem += [math]::Round($peak / 1MB, 1)
    $p.Dispose()
  }
  $sorted = $times | Sort-Object
  $median = $sorted[[math]::Floor($sorted.Count / 2)]
  $rows += [pscustomobject]@{
    job        = $j.name
    median_s   = [math]::Round($median, 3)
    min_s      = [math]::Round(($times | Measure-Object -Minimum).Minimum, 3)
    max_s      = [math]::Round(($times | Measure-Object -Maximum).Maximum, 3)
    peak_mb    = ($mem | Measure-Object -Maximum).Maximum
    pdf_kb     = [math]::Round((Get-Item $pdf).Length / 1KB, 1)
    runs       = $Runs
  }
}
$rows | Format-Table -AutoSize | Out-String -Width 160
$rows | ConvertTo-Json | Set-Content -Path (Join-Path $dir 'out\timing-typst.json') -Encoding utf8
