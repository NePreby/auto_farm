# HAOTOOL Build Script — Ghép toàn bộ src/ thành 1 file main.lua duy nhất (UTF-8 no BOM)
param(
    [string]$OutFile = "main.lua"
)

$ErrorActionPreference = "Stop"
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$root = $PSScriptRoot
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$eol = "`r`n"

$modulesDir = Join-Path $root "src\modules"
$fluentPath = Join-Path $root "src\lib\fluent.lua"
$bootPath   = Join-Path $root "src\bootstrap.lua"
$outPath    = Join-Path $root $OutFile

if (-not (Test-Path $modulesDir)) { throw "Không tìm thấy thư mục: $modulesDir" }
if (-not (Test-Path $fluentPath)) { throw "Không tìm thấy file: $fluentPath" }
if (-not (Test-Path $bootPath))   { throw "Không tìm thấy file: $bootPath" }

$moduleFiles = Get-ChildItem -Path $modulesDir -Filter "*.lua" | Sort-Object Name
if ($moduleFiles.Count -eq 0) { throw "Không có file module nào trong $modulesDir" }

$moduleParts = New-Object System.Collections.Generic.List[string]
foreach ($file in $moduleFiles) {
    $content = [System.IO.File]::ReadAllText($file.FullName, $utf8NoBom)
    if ($content.Contains("]========]")) {
        throw "Lỗi: File $($file.Name) chứa chuỗi đóng ngoặc ']========]' gây xung đột HAOTOOL_SOURCE."
    }
    $lines = $content -split "\r?\n"
    $compact = New-Object System.Collections.Generic.List[string]
    $inLongStr = $false
    $inBlockComment = $false
    foreach ($ln in $lines) {
        if ($inLongStr) {
            $compact.Add($ln)
            if ($ln.Contains("]==]")) { $inLongStr = $false }
            continue
        }
        if ($inBlockComment) {
            $compact.Add($ln)
            if ($ln.Contains("]]")) { $inBlockComment = $false }
            continue
        }
        if ($ln.Contains("[==[")) {
            $compact.Add($ln)
            if (-not $ln.Contains("]==]")) { $inLongStr = $true }
            continue
        }
        if ($ln -match '^\s*--\[\[') {
            $compact.Add($ln)
            if (-not $ln.Contains("]]")) { $inBlockComment = $true }
            continue
        }
        $trimmedEnd = $ln.TrimEnd()
        if ($trimmedEnd -eq "" -or $trimmedEnd -match '^\s*--(?![\[=])') {
            continue
        }
        $compact.Add($trimmedEnd)
    }
    $moduleParts.Add([string]::Join($eol, $compact))
}

$fluentContent = [System.IO.File]::ReadAllText($fluentPath, $utf8NoBom)
if ($fluentContent.Contains("]==========]")) {
    throw "Lỗi: src\lib\fluent.lua chứa chuỗi đóng ngoặc ']==========]' gây xung đột HAOTOOL_FLUENT_SOURCE."
}

$bootContent = [System.IO.File]::ReadAllText($bootPath, $utf8NoBom)

$sb = New-Object System.Text.StringBuilder
[void]$sb.Append("local HAOTOOL_SOURCE = [========[")
[void]$sb.Append($eol)
[void]$sb.Append([string]::Join($eol, $moduleParts))
[void]$sb.Append($eol)
[void]$sb.Append("]========]")
[void]$sb.Append($eol)
[void]$sb.Append($eol)
[void]$sb.Append("local HAOTOOL_FLUENT_SOURCE = [==========[")
[void]$sb.Append($eol)
[void]$sb.Append($fluentContent)
[void]$sb.Append($eol)
[void]$sb.Append("]==========]")
[void]$sb.Append($eol)
[void]$sb.Append($eol)
[void]$sb.Append($bootContent)

$finalOutput = $sb.ToString()
[System.IO.File]::WriteAllText($outPath, $finalOutput, $utf8NoBom)

$sw.Stop()
$version = "unknown"
if ($finalOutput -match 'RequestedScriptVersion\s*=\s*"([^"]+)"') {
    $version = $Matches[1]
}
$sizeKB = [Math]::Round(([System.IO.FileInfo]$outPath).Length / 1024, 1)
$lineCount = ($finalOutput -split "\r?\n").Count

Write-Host "[BUILD OK] HAOTOOL v$version -> $OutFile ($($moduleFiles.Count) modules | $lineCount lines | $sizeKB KB | $($sw.ElapsedMilliseconds) ms)" -ForegroundColor Green
