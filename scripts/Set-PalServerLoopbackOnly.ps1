[CmdletBinding()]
param(
    [int]$Port = 8211,
    [string]$RuleName = "Palworld Dedicated Server - Block UDP Inbound"
)

$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).
    IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    throw "Run this script in an elevated (Administrator) PowerShell session."
}

$existing = Get-NetFirewallRule -DisplayName $RuleName -ErrorAction SilentlyContinue
if ($null -ne $existing) {
    Remove-NetFirewallRule -DisplayName $RuleName
}

New-NetFirewallRule `
    -DisplayName $RuleName `
    -Direction Inbound `
    -Action Block `
    -Protocol UDP `
    -LocalPort $Port `
    -Profile Any | Out-Null

Write-Host "Created inbound block rule '$RuleName' for UDP port $Port."
Write-Host "Local loopback (127.0.0.1) should still work for same-machine testing."
