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
        $isTailscale = ($nic.Name -match '(?i)tailscale') -or ($nic.Description -match '(?i)tailscale')
        if (-not $isTailscale) { continue }
        $props = $nic.GetIPProperties()
        foreach ($ua in $props.UnicastAddresses) {
            $addr = $ua.Address
            if ($addr.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { continue }
            $bytes = $addr.GetAddressBytes()
            if ($bytes[0] -eq 100 -and $bytes[1] -ge 64 -and $bytes[1] -le 127) {
                [void]$found.Add([pscustomobject]@{
                    Interface            = $nic.Name
                    InterfaceAlias       = $nic.Name
                    InterfaceDescription = $nic.Description
                    Ip                   = $addr.ToString()
                })
            }
        }
    }
    return @($found)
}

function ConvertTo-PsSingleQuoted {
    param([string]$Value)
    return "'" + ($Value -replace "'", "''") + "'"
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

# 3. Detect Tailscale IPv4 (100.64.0.0/10) strictly on Tailscale adapters
$tsAddrs = @(Find-TailscaleIpv4)
$tsIp = ""
$tsAlias = ""
if ($tsAddrs.Count -gt 0) {
    $tsIp = $tsAddrs[0].Ip
    $tsAlias = $tsAddrs[0].InterfaceAlias
    Write-Host "[OK] Tailscale IPv4 detected: $tsIp (InterfaceAlias='$tsAlias', Desc='$($tsAddrs[0].InterfaceDescription)')"
    if ($tsAddrs.Count -gt 1) {
        Write-Host "[INFO] Additional Tailscale IPs: $(($tsAddrs | Select-Object -Skip 1 | ForEach-Object { $_.Ip + ' (' + $_.InterfaceAlias + ')' }) -join ', ')"
    }
} else {
    Write-Host "[WARN] No active Tailscale adapter with IPv4 (100.64.0.0/10) detected. Localhost mode still works."
}

# 4. Check Windows Firewall rule (read-only unless -ConfigureFirewall + Admin)
$ruleName = "WinterCoopDotaBridge_Tailscale_$Port"
$fwRuleExists = $false
$fwRuleHealthy = $false
$fwIssues = New-Object System.Collections.ArrayList
try {
    $existing = @(Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue)
    if ($existing.Count -gt 0) {
        $fwRuleExists = $true
        $rule = $existing[0]
        if ([string]$rule.Enabled -ne "True") { [void]$fwIssues.Add("Enabled=$($rule.Enabled)") }
        if ([string]$rule.Action -ne "Allow") { [void]$fwIssues.Add("Action=$($rule.Action)") }
        if ([string]$rule.Direction -ne "Inbound") { [void]$fwIssues.Add("Direction=$($rule.Direction)") }
        $addrFilter = $rule | Get-NetFirewallAddressFilter -ErrorAction SilentlyContinue
        $appFilter = $rule | Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue
        $portFilter = $rule | Get-NetFirewallPortFilter -ErrorAction SilentlyContinue
        $ifFilter = $rule | Get-NetFirewallInterfaceFilter -ErrorAction SilentlyContinue
        $remoteAddrs = if ($addrFilter) { @($addrFilter.RemoteAddress) } else { @() }
        $hasTsRange = ($remoteAddrs -contains "100.64.0.0/10") -or ($remoteAddrs -contains "100.64.0.0/255.192.0.0")
        if (-not $hasTsRange) { [void]$fwIssues.Add("RemoteAddress=$($remoteAddrs -join ',')") }
        if (-not $appFilter -or [string]$appFilter.Program -ine $OutExe) { [void]$fwIssues.Add("Program=$(if ($appFilter) { $appFilter.Program } else { '' })") }
        if (-not $portFilter -or [string]$portFilter.LocalPort -ne "$Port") { [void]$fwIssues.Add("LocalPort=$(if ($portFilter) { $portFilter.LocalPort } else { '' })") }
        if ($tsAlias) {
            $ifAliases = if ($ifFilter) { @($ifFilter.InterfaceAlias) } else { @() }
            if (-not ($ifAliases -contains $tsAlias)) {
                [void]$fwIssues.Add("InterfaceAlias=$($ifAliases -join ',') (expected '$tsAlias')")
            }
        }
        $fwRuleHealthy = ($fwIssues.Count -eq 0)
    }
} catch {
    Write-Host "[INFO] Unable to query Windows Firewall rules (non-admin or cmdlet unavailable)."
}

$aliasDisplay = if ($tsAlias) { $tsAlias } else { "<TailscaleInterfaceAlias>" }
$fwCmd = "New-NetFirewallRule -DisplayName $(ConvertTo-PsSingleQuoted $ruleName) -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress '100.64.0.0/10' -InterfaceAlias $(ConvertTo-PsSingleQuoted $aliasDisplay) -Program $(ConvertTo-PsSingleQuoted $OutExe) -Profile Any"

if ($fwRuleExists -and $fwRuleHealthy) {
    Write-Host "[OK] Firewall rule verified: $ruleName (RemoteAddress=100.64.0.0/10, InterfaceAlias='$tsAlias', Program='$OutExe')"
} elseif ($fwRuleExists) {
    Write-Host "[WARN] Existing firewall rule '$ruleName' does not match strict settings: $($fwIssues -join '; ')" -ForegroundColor Yellow
    Write-Host "       Review/remove it and re-run as Admin:"
    Write-Host "         $fwCmd"
} elseif ($ConfigureFirewall) {
    if (-not $tsAlias) {
        Write-Error "No active Tailscale adapter detected; refusing to create a broad Firewall rule without -InterfaceAlias."
        exit 2
    }
    if (-not (Test-IsAdmin)) {
        Write-Error "-ConfigureFirewall requires an elevated Administrator PowerShell session. Run this command as Admin:`n  $fwCmd"
        exit 2
    }
    New-NetFirewallRule -DisplayName $ruleName -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress "100.64.0.0/10" -InterfaceAlias $tsAlias -Program $OutExe -Profile Any | Out-Null
    Write-Host "[OK] Created Tailscale-scoped inbound Firewall rule: $ruleName (InterfaceAlias='$tsAlias')"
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
