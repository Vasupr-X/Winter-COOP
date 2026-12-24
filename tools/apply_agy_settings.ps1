<#
.SYNOPSIS
    Safely merges Winter Coop autonomous settings into Antigravity CLI settings.json.
.DESCRIPTION
    Run by the user (never by an agent against the real settings.json).
    Creates a timestamped backup, merges permissions.{allow,ask,deny} without
    wiping existing user rules, and writes strict UTF-8 WITHOUT BOM (required by
    Go encoding/json in agy.exe).
#>
param(
    [string]$SourcePath = "",
    [string]$TargetPath = "",
    [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

if (-not $SourcePath) {
    $SourcePath = Join-Path $PSScriptRoot "agy-autonomous-settings.json"
}
if (-not $TargetPath) {
    $TargetPath = Join-Path $env:USERPROFILE ".gemini\antigravity-cli\settings.json"
}
$TargetPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TargetPath)

if (-not (Test-Path $SourcePath)) {
    Write-Error "Source template not found: $SourcePath"
    exit 1
}

$add = Get-Content -Raw -Encoding UTF8 $SourcePath | ConvertFrom-Json
$parentDir = Split-Path -Parent $TargetPath
$existed = Test-Path $TargetPath
$cur = [PSCustomObject]@{}

if ($existed) {
    $rawCur = Get-Content -Raw -Encoding UTF8 $TargetPath
    if ($rawCur -and $rawCur.Trim().Length -gt 0) {
        $cur = $rawCur | ConvertFrom-Json
    }
}

function Merge-RuleList {
    param($Existing, $Incoming)
    $list = New-Object System.Collections.ArrayList
    $seen = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($item in @($Existing) + @($Incoming)) {
        if ($null -ne $item) {
            $s = [string]$item
            if ($s.Length -gt 0 -and $seen.Add($s)) {
                [void]$list.Add($s)
            }
        }
    }
    return ,([string[]]$list.ToArray([string]))
}

foreach ($prop in $add.PSObject.Properties) {
    if ($prop.Name -eq '$schema') { continue }
    if ($prop.Name -eq 'permissions') {
        $existingPerms = if ($cur.PSObject.Properties['permissions'] -and $null -ne $cur.permissions) {
            $cur.permissions
        } else {
            [PSCustomObject]@{}
        }
        $mergedPerms = [PSCustomObject]@{}
        foreach ($bucket in @('allow', 'ask', 'deny')) {
            $oldVal = if ($existingPerms.PSObject.Properties[$bucket]) { $existingPerms.$bucket } else { @() }
            $newVal = if ($prop.Value.PSObject.Properties[$bucket]) { $prop.Value.$bucket } else { @() }
            $mergedArr = Merge-RuleList -Existing $oldVal -Incoming $newVal
            $mergedPerms | Add-Member -Force -NotePropertyName $bucket -NotePropertyValue $mergedArr
        }
        $cur | Add-Member -Force -NotePropertyName 'permissions' -NotePropertyValue $mergedPerms
    } else {
        $cur | Add-Member -Force -NotePropertyName $prop.Name -NotePropertyValue $prop.Value
    }
}

$jsonOut = $cur | ConvertTo-Json -Depth 10

if ($WhatIf) {
    Write-Output "[WHATIF] Source : $SourcePath"
    Write-Output "[WHATIF] Target : $TargetPath (existed=$existed)"
    Write-Output "[WHATIF] Allow=$($cur.permissions.allow.Count), Ask=$($cur.permissions.ask.Count), Deny=$($cur.permissions.deny.Count)"
    Write-Output "[WHATIF] No files were modified."
    exit 0
}

if ($parentDir -and -not (Test-Path $parentDir)) {
    New-Item -ItemType Directory -Force -Path $parentDir | Out-Null
}

if ($existed) {
    $backupPath = "$TargetPath.bak.$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    Copy-Item -Force -Path $TargetPath -Destination $backupPath
    Write-Output "[BACKUP] Saved backup to: $backupPath"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($TargetPath, $jsonOut + "`n", $utf8NoBom)

# Verify written file parses cleanly and has NO UTF-8 BOM
$bytes = [System.IO.File]::ReadAllBytes($TargetPath)
if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    Write-Error "Verification failed: UTF-8 BOM detected in $TargetPath"
    exit 1
}
$verify = Get-Content -Raw -Encoding UTF8 $TargetPath | ConvertFrom-Json
Write-Output ("[OK] Updated $TargetPath (UTF-8 no BOM, Allow={0}, Ask={1}, Deny={2})" -f @($verify.permissions.allow).Count, @($verify.permissions.ask).Count, @($verify.permissions.deny).Count)
exit 0
