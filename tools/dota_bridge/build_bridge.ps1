<#
.SYNOPSIS
    Compiles WcDotaBridge.exe using Windows' built-in .NET Framework 4.8 csc.exe (zero external dependencies).
.DESCRIPTION
    Compiles tools/dota_bridge/src/*.cs with built-in WinRT WinMDs (Windows.Graphics.Capture)
    into %LOCALAPPDATA%\WinterCoopBridge\WcDotaBridge.exe (or -OutExe).
#>
param(
    [string]$OutExe = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$srcDir = Join-Path $scriptDir "src"
if (-not (Test-Path $srcDir)) {
    Write-Error "Source directory not found: $srcDir"
    exit 1
}

if (-not $OutExe) {
    $dataDir = Join-Path $env:LOCALAPPDATA "WinterCoopBridge"
    if (-not (Test-Path $dataDir)) {
        New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
    }
    $OutExe = Join-Path $dataDir "WcDotaBridge.exe"
} else {
    $outParent = Split-Path -Parent ([System.IO.Path]::GetFullPath($OutExe))
    if ($outParent -and -not (Test-Path $outParent)) {
        New-Item -ItemType Directory -Path $outParent -Force | Out-Null
    }
}

$cscPath = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $cscPath)) {
    Write-Error ".NET Framework 4.8 x64 compiler not found at: $cscPath"
    exit 1
}

$fxDir = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319"
$winMdDir = "C:\Windows\System32\WinMetadata"

$refs = @(
    (Join-Path $fxDir "System.dll"),
    (Join-Path $fxDir "System.Core.dll"),
    (Join-Path $fxDir "System.Drawing.dll"),
    (Join-Path $fxDir "System.Web.Extensions.dll"),
    (Join-Path $fxDir "System.Runtime.dll"),
    (Join-Path $fxDir "System.Runtime.WindowsRuntime.dll"),
    (Join-Path $fxDir "System.Runtime.InteropServices.WindowsRuntime.dll"),
    (Join-Path $fxDir "System.ObjectModel.dll"),
    (Join-Path $fxDir "System.Threading.Tasks.dll"),
    (Join-Path $winMdDir "Windows.Graphics.winmd"),
    (Join-Path $winMdDir "Windows.Foundation.winmd")
)

foreach ($r in $refs) {
    if (-not (Test-Path $r)) {
        Write-Error "Required reference assembly/WinMD not found: $r"
        exit 1
    }
}

$csFiles = @(Get-ChildItem -Path $srcDir -Filter "*.cs" | Sort-Object Name | ForEach-Object { $_.FullName })
if ($csFiles.Count -eq 0) {
    Write-Error "No .cs files found under: $srcDir"
    exit 1
}

$argsList = New-Object System.Collections.ArrayList
[void]$argsList.Add("/nologo")
[void]$argsList.Add("/target:exe")
[void]$argsList.Add("/platform:x64")
[void]$argsList.Add("/optimize+")
[void]$argsList.Add("/warn:4")
[void]$argsList.Add("/langversion:5")
[void]$argsList.Add("/out:" + $OutExe)
foreach ($r in $refs) {
    [void]$argsList.Add("/r:" + $r)
}
foreach ($f in $csFiles) {
    [void]$argsList.Add($f)
}

Write-Host "[BUILD] Compiling $($csFiles.Count) C# files with csc.exe (C# 5 / .NET 4.8 + WinRT WGC)..."
& $cscPath $argsList
$exitCode = $LASTEXITCODE
if ($exitCode -ne 0) {
    Write-Error "csc.exe failed with exit code $exitCode"
    exit $exitCode
}

if (-not (Test-Path $OutExe)) {
    Write-Error "Compiler returned 0 but output binary is missing: $OutExe"
    exit 1
}

$info = Get-Item $OutExe
Write-Host "[BUILD] OK: $($info.FullName) ($($info.Length) bytes)"
exit 0
