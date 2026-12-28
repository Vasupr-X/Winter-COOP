<#
.SYNOPSIS
    One-command setup helper for Winter Coop Autonomous Dota 2 Test Bridge (WcDotaBridge.exe).
.DESCRIPTION
    Validates Dota 2 installation, detects local Tailscale IPv4 (100.64.0.0/10), compiles
    WcDotaBridge.exe using built-in csc.exe (zero external dependencies), and checks optional
    Windows Firewall rule status. Never modifies Windows Firewall unless -ConfigureFirewall is
    explicitly passed in an elevated Administrator shell.
#>
param(
    [string]$DotaRoot = "",
    [int]$Port = 17890,
    [string]$OutExe = "",
    [switch]$ConfigureFirewall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$buildScript = Join-Path $scriptDir "build_bridge.ps1"

function Find-TailscaleIpv4 {
    $found = New-Object System.Collections.ArrayList
    $nics = [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()
    foreach ($nic in $nics) {
        if ($nic.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
        $props = $nic.GetIPProperties()
        foreach ($ua in $props.UnicastAddresses) {
            $addr = $ua.Address
            if ($addr.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { continue }
            $bytes = $addr.GetAddressBytes()
            if ($bytes[0] -eq 100 -and $bytes[1] -ge 64 -and $bytes[1] -le 127) {
                [void]$found.Add([pscustomobject]@{
                    Interface = $nic.Name
                    Ip = $addr.ToString()
                })
            }
        }
    }
    return @($found)
}

function Find-DotaRoot {
    param([string]$Explicit)
    if ($Explicit) { return $Explicit }
    try {
        $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name "SteamPath" -ErrorAction SilentlyContinue
        if ($reg -and $reg.SteamPath) {
            $steamPath = $reg.SteamPath -replace '/', '\'
            $cand = Join-Path $steamPath "steamapps\common\dota 2 beta"
            try {
                if (Test-Path (Join-Path $cand "game\bin\win64\dota2.exe")) { return $cand }
            } catch {}
            $vdf = Join-Path $steamPath "steamapps\libraryfolders.vdf"
            try {
                if (Test-Path $vdf) {
                    $content = Get-Content -Path $vdf -Raw -ErrorAction SilentlyContinue
                    $matches = [regex]::Matches($content, '"path"\s+"([^"]+)"')
                    foreach ($m in $matches) {
                        $libPath = $m.Groups[1].Value -replace '\\\\', '\'
                        $libCand = Join-Path $libPath "steamapps\common\dota 2 beta"
                        try {
                            if (Test-Path (Join-Path $libCand "game\bin\win64\dota2.exe")) { return $libCand }
                        } catch {}
                    }
                }
            } catch {}
        }
    } catch {}
    return ""
}

function Test-IsAdmin {
    $identity = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object System.Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
}

Write-Host "=== Winter Coop Dota Bridge Setup ==="

# 1. Compile WcDotaBridge.exe
if (-not $OutExe) {
    $OutExe = Join-Path (Join-Path $env:LOCALAPPDATA "WinterCoopBridge") "WcDotaBridge.exe"
}
& powershell -ExecutionPolicy Bypass -File $buildScript -OutExe $OutExe
if ($LASTEXITCODE -ne 0) {
    Write-Error "Build failed (exit $LASTEXITCODE)"
    exit $LASTEXITCODE
}

# 2. Check Dota 2 root
$detectedDota = Find-DotaRoot -Explicit $DotaRoot
$dotaOk = $false
if ($detectedDota) {
    $dotaExe = Join-Path $detectedDota "game\bin\win64\dota2.exe"
    try {
        $dotaOk = Test-Path $dotaExe
    } catch {
        $dotaOk = $false
    }
}
if ($dotaOk) {
    Write-Host "[OK] Dota 2 found: $detectedDota"
} else {
    Write-Host "[WARN] Dota 2 executable not found automatically. Pass -DotaRoot <path> to start_bridge.ps1."
}

# 3. Detect Tailscale IPv4 (100.64.0.0/10)
$tsAddrs = @(Find-TailscaleIpv4)
$tsIp = ""
if ($tsAddrs.Count -gt 0) {
    $tsIp = $tsAddrs[0].Ip
    Write-Host "[OK] Tailscale IPv4 detected: $tsIp ($($tsAddrs[0].Interface))"
    if ($tsAddrs.Count -gt 1) {
        Write-Host "[INFO] Additional Tailscale IPs: $(($tsAddrs | Select-Object -Skip 1 | ForEach-Object { $_.Ip }) -join ', ')"
    }
} else {
    Write-Host "[WARN] No active Tailscale IPv4 (100.64.0.0/10) detected. Localhost mode still works."
}

# 4. Check Windows Firewall rule (read-only unless -ConfigureFirewall + Admin)
$ruleName = "WinterCoopDotaBridge_Tailscale_$Port"
$fwRuleExists = $false
try {
    $existing = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
    if ($existing) { $fwRuleExists = $true }
} catch {
    Write-Host "[INFO] Unable to query Windows Firewall rules (non-admin or cmdlet unavailable)."
}

$fwCmd = "New-NetFirewallRule -DisplayName '$ruleName' -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress 100.64.0.0/10 -Program '$OutExe' -Profile Any"

if ($fwRuleExists) {
    Write-Host "[OK] Firewall rule present: $ruleName"
} elseif ($ConfigureFirewall) {
    if (-not (Test-IsAdmin)) {
        Write-Error "-ConfigureFirewall requires an elevated Administrator PowerShell session. Run this command as Admin:`n  $fwCmd"
        exit 2
    }
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress "100.64.0.0/10" -Program $OutExe -Profile Any | Out-Null
    Write-Host "[OK] Created Tailscale-scoped inbound Firewall rule: $ruleName"
} else {
    Write-Host "[INFO] Firewall rule '$ruleName' not configured (never modified silently)."
    Write-Host "       If remote Tailscale peers cannot connect, run ONE command in Admin PowerShell:"
    Write-Host "         $fwCmd"
}

Write-Host ""
Write-Host "=== Ready-To-Run Summary ==="
Write-Host "  Binary       : $OutExe"
Write-Host "  Data Dir     : $(Join-Path $env:LOCALAPPDATA 'WinterCoopBridge')"
Write-Host "  Dota Root    : $(if ($detectedDota) { $detectedDota } else { '(specify -DotaRoot)' })"
Write-Host "  Tailscale IP : $(if ($tsIp) { $tsIp } else { '(not connected)' })"
Write-Host "  Start (TS)   : powershell -ExecutionPolicy Bypass -File `"$(Join-Path $scriptDir 'start_bridge.ps1')`" -BindMode Tailscale -Port $Port"
Write-Host "  Start (Local): powershell -ExecutionPolicy Bypass -File `"$(Join-Path $scriptDir 'start_bridge.ps1')`" -BindMode Localhost -Port $Port"
exit 0
