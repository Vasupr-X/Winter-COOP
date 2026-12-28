<#
.SYNOPSIS
    Owner-friendly interactive session launcher for Winter Coop Autonomous Dota 2 Test Bridge.
.DESCRIPTION
    Resolves safe bind IP (127.0.0.1 or active local Tailscale 100.64.0.0/10 IPv4), ensures
    WcDotaBridge.exe is compiled, launches it, displays exact URL + ephemeral session Bearer Token
    + hardware kill-switch instructions, and waits cleanly until shutdown.
#>
param(
    [ValidateSet("Tailscale", "Localhost")]
    [string]$BindMode = "Tailscale",
    [int]$Port = 17890,
    [int]$TtlMinutes = 30,
    [string]$DotaRoot = "",
    [int]$NetconPort = 29000,
    [ValidateSet("vconsole_pilot", "strict_capture", "full")]
    [string]$PilotPolicy = "vconsole_pilot",
    [ValidateSet("", "vconsole2", "plaintext")]
    [string]$VConsoleProtocol = "",
    [string]$AllowPeers = "",
    [switch]$AllowRemoteResume,
    [string]$ExePath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$dataDir = Join-Path $env:LOCALAPPDATA "WinterCoopBridge"
$tokenFile = Join-Path $dataDir "session.token"
if (-not $ExePath) {
    $ExePath = Join-Path $dataDir "WcDotaBridge.exe"
}

function Find-TailscaleAdapter {
    $nics = [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()
    foreach ($nic in $nics) {
        if ($nic.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
        $isTailscale = ($nic.Name -match '(?i)tailscale') -or ($nic.Description -match '(?i)tailscale')
        if (-not $isTailscale) { continue }
        foreach ($ua in $nic.GetIPProperties().UnicastAddresses) {
            if ($ua.Address.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { continue }
            $b = $ua.Address.GetAddressBytes()
            if ($b[0] -eq 100 -and $b[1] -ge 64 -and $b[1] -le 127) {
                return [pscustomobject]@{
                    InterfaceAlias       = $nic.Name
                    InterfaceDescription = $nic.Description
                    Ip                   = $ua.Address.ToString()
                }
            }
        }
    }
    return $null
}

function Format-Win32Arg {
    param([string]$Value)
    if ($null -eq $Value -or $Value.Length -eq 0) { return '""' }
    if ($Value -notmatch '[\s"]') { return $Value }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('"')
    $backslashes = 0
    for ($i = 0; $i -lt $Value.Length; $i++) {
        $ch = $Value[$i]
        if ($ch -eq '\') {
            $backslashes++
        } elseif ($ch -eq '"') {
            [void]$sb.Append('\', ($backslashes * 2) + 1)
            [void]$sb.Append('"')
            $backslashes = 0
        } else {
            if ($backslashes -gt 0) {
                [void]$sb.Append('\', $backslashes)
                $backslashes = 0
            }
            [void]$sb.Append($ch)
        }
    }
    if ($backslashes -gt 0) {
        [void]$sb.Append('\', $backslashes * 2)
    }
    [void]$sb.Append('"')
    return $sb.ToString()
}

function Find-DotaRootAuto {
    try {
        $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name "SteamPath" -ErrorAction SilentlyContinue
        if ($reg -and $reg.SteamPath) {
            $sp = $reg.SteamPath -replace '/', '\'
            $cand = Join-Path $sp "steamapps\common\dota 2 beta"
            try { if (Test-Path (Join-Path $cand "game\bin\win64\dota2.exe")) { return $cand } } catch {}
            $vdf = Join-Path $sp "steamapps\libraryfolders.vdf"
            try {
                if (Test-Path $vdf) {
                    $txt = Get-Content -Path $vdf -Raw -ErrorAction SilentlyContinue
                    foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"]+)"')) {
                        $lp = $m.Groups[1].Value -replace '\\\\', '\'
                        $lc = Join-Path $lp "steamapps\common\dota 2 beta"
                        try { if (Test-Path (Join-Path $lc "game\bin\win64\dota2.exe")) { return $lc } } catch {}
                    }
                }
            } catch {}
        }
    } catch {}
    return ""
}

if (-not (Test-Path $ExePath)) {
    Write-Host "[INFO] WcDotaBridge.exe missing; building now..."
    & powershell -ExecutionPolicy Bypass -File (Join-Path $scriptDir "build_bridge.ps1") -OutExe $ExePath
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if ($BindMode -eq "Tailscale") {
    $tsInfo = Find-TailscaleAdapter
    if (-not $tsInfo) {
        Write-Error "No active Tailscale adapter with IPv4 (100.64.0.0/10) found. Start Tailscale or pass -BindMode Localhost."
        exit 2
    }
    $bindIp = $tsInfo.Ip
    Write-Host "[INFO] Bound to Tailscale adapter '$($tsInfo.InterfaceAlias)' ($bindIp)"
} else {
    $bindIp = "127.0.0.1"
}

if (-not $DotaRoot) {
    $DotaRoot = Find-DotaRootAuto
}

if (Test-Path $tokenFile) {
    Remove-Item -Force $tokenFile -ErrorAction SilentlyContinue
}

$argList = New-Object System.Collections.ArrayList
[void]$argList.Add("--bind"); [void]$argList.Add($bindIp)
[void]$argList.Add("--port"); [void]$argList.Add("$Port")
[void]$argList.Add("--ttl-minutes"); [void]$argList.Add("$TtlMinutes")
[void]$argList.Add("--netcon-port"); [void]$argList.Add("$NetconPort")
[void]$argList.Add("--pilot-policy"); [void]$argList.Add($PilotPolicy)
if ($VConsoleProtocol) {
    [void]$argList.Add("--vconsole-protocol"); [void]$argList.Add($VConsoleProtocol)
}
[void]$argList.Add("--data-dir"); [void]$argList.Add($dataDir)
[void]$argList.Add("--token-file"); [void]$argList.Add($tokenFile)
if ($DotaRoot) {
    [void]$argList.Add("--dota-root"); [void]$argList.Add($DotaRoot)
}
if ($AllowPeers) {
    [void]$argList.Add("--allow-peers"); [void]$argList.Add($AllowPeers)
}
if ($AllowRemoteResume) {
    [void]$argList.Add("--allow-remote-resume")
}

$baseUrl = "http://$bindIp`:$Port"
$quotedArgs = ($argList | ForEach-Object { Format-Win32Arg ([string]$_) }) -join ' '
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $ExePath
$psi.Arguments = $quotedArgs
$psi.UseShellExecute = $false
$proc = New-Object System.Diagnostics.Process
$proc.StartInfo = $psi
[void]$proc.Start()
$deadline = (Get-Date).AddSeconds(5)
while ((Get-Date) -lt $deadline -and -not $proc.HasExited -and -not (Test-Path $tokenFile)) {
    Start-Sleep -Milliseconds 100
}

if ($proc.HasExited) {
    Write-Error "WcDotaBridge exited early with code $($proc.ExitCode)"
    exit $proc.ExitCode
}

if (Test-Path $tokenFile) {
    $token = (Get-Content -Path $tokenFile -Raw).Trim()
    Write-Host ""
    Write-Host "================ SHARE WITH AUTHORIZED AGENT ================" -ForegroundColor Green
    Write-Host "  Bridge URL    : $baseUrl" -ForegroundColor Green
    Write-Host "  Session Token : $token" -ForegroundColor Green
    Write-Host "  Token File    : $tokenFile"
    Write-Host "  Pilot Policy  : $PilotPolicy" -ForegroundColor Cyan
    Write-Host "  VConsole Proto: $(if ($VConsoleProtocol) { $VConsoleProtocol } else { 'vconsole2 (auto live)' })" -ForegroundColor Cyan
    Write-Host "  Expires In    : $TtlMinutes min"
    Write-Host "  Kill Switch   : Ctrl+Alt+Pause  OR  Ctrl+Alt+F12  OR  Ctrl+C" -ForegroundColor Yellow
    Write-Host "  Human Override: Key / mouse click / move > 80px / focus change (Enter/R resumes)" -ForegroundColor Yellow
    Write-Host "=============================================================" -ForegroundColor Green
    Write-Host ""
} else {
    Write-Host "[WARN] Session token file did not appear within 5s: $tokenFile" -ForegroundColor Yellow
}

try {
    $proc.WaitForExit()
    exit $proc.ExitCode
} finally {
    if ($proc -and -not $proc.HasExited) {
        try { $proc.Kill() } catch {}
    }
}
