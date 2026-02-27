[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [string]$ConfigOverlayDir = (Join-Path $PSScriptRoot "..\config\overlay"),
    [switch]$SkipConfigOverlay,
    [switch]$SkipOfficialMods,
    [switch]$SkipUE4SSRuntime,
    [switch]$SkipUE4SSMods,
    [switch]$SkipPalDefender,
    [switch]$AllowMissingExpectedFiles,
    [switch]$ContinueOnError
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

function Invoke-Step {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][scriptblock]$Action,
        [switch]$CanSkip
    )

    try {
        & $Action
        Write-Host "[OK] $Name"
    } catch {
        if ($CanSkip) {
            Write-Warning "[SKIP] $Name - $($_.Exception.Message)"
            return
        }
        if ($ContinueOnError) {
            Write-Warning "[FAIL] $Name - $($_.Exception.Message)"
            return
        }
        throw
    }
}

function Copy-OverlayToServer {
    param(
        [Parameter(Mandatory = $true)][string]$OverlayDir,
        [Parameter(Mandatory = $true)][string]$ServerRoot
    )

    if (-not (Test-Path -LiteralPath $OverlayDir)) {
        Write-Warning "Config overlay folder does not exist: '$OverlayDir'"
        return
    }

    $overlayFiles = Get-ChildItem -Path $OverlayDir -Recurse -File | Where-Object {
        $_.Name -notmatch "^readme(\..*)?$"
    }

    if ($overlayFiles.Count -eq 0) {
        Write-Host "No config overlay content found in '$OverlayDir'."
        return
    }

    $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $backupDir = Join-Path $ServerRoot "palworld-repo-backups\config-overlay-$timestamp"
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

    foreach ($file in $overlayFiles) {
        $relative = $file.FullName.Substring($OverlayDir.Length).TrimStart('\', '/')
        $target = Join-Path $ServerRoot $relative
        if (Test-Path -LiteralPath $target) {
            $backupTarget = Join-Path $backupDir $relative
            New-Item -ItemType Directory -Path (Split-Path -Path $backupTarget -Parent) -Force | Out-Null
            Copy-Item -LiteralPath $target -Destination $backupTarget -Recurse -Force
        }
        New-Item -ItemType Directory -Path (Split-Path -Path $target -Parent) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
    }

    Write-Host "Config overlay deployed from '$OverlayDir'."
    Write-Host "Config backup saved to '$backupDir'."
}

function Has-OfficialMods {
    param([Parameter(Mandatory = $true)][string]$WorkspaceRoot)
    $source = Join-Path $WorkspaceRoot "mods\workshop"
    if (-not (Test-Path -LiteralPath $source)) {
        return $false
    }
    return (Get-ChildItem -Path $source -Directory | Where-Object {
        Test-Path -LiteralPath (Join-Path $_.FullName "Info.json")
    }).Count -gt 0
}

function Has-UE4SSMods {
    param([Parameter(Mandatory = $true)][string]$WorkspaceRoot)
    $source = Join-Path $WorkspaceRoot "mods\ue4ss"
    if (-not (Test-Path -LiteralPath $source)) {
        return $false
    }
    $hasModDirs = (Get-ChildItem -Path $source -Directory | Where-Object {
        $_.Name -notmatch '^(?i)sample|template$'
    }).Count -gt 0
    $hasModsTxt = Test-Path -LiteralPath (Join-Path $source "mods.txt")
    return $hasModDirs -or $hasModsTxt
}

$workspaceRoot = Get-FullPath -PathValue (Join-Path $PSScriptRoot "..")
$PalServerRoot = Get-FullPath -PathValue $PalServerRoot
$ConfigOverlayDir = Get-FullPath -PathValue $ConfigOverlayDir

$serverExe = Join-Path $PalServerRoot "PalServer.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'. Set -PalServerRoot correctly."
}

Write-Host "Deploying from workspace: $workspaceRoot"
Write-Host "Target server: $PalServerRoot"
Write-Host ""

if (-not $SkipConfigOverlay) {
    Invoke-Step -Name "Config overlay" -Action {
        Copy-OverlayToServer -OverlayDir $ConfigOverlayDir -ServerRoot $PalServerRoot
    } -CanSkip
}

if (-not $SkipUE4SSRuntime) {
    Invoke-Step -Name "UE4SS runtime" -Action {
        $params = @{
            PalServerRoot = $PalServerRoot
        }
        if ($AllowMissingExpectedFiles) {
            $params["AllowMissingExpectedFiles"] = $true
        }
        & (Join-Path $PSScriptRoot "Deploy-UE4SSRuntime.ps1") @params
    }
}

if (-not $SkipUE4SSMods) {
    Invoke-Step -Name "UE4SS mods" -Action {
        if (-not (Has-UE4SSMods -WorkspaceRoot $workspaceRoot)) {
            throw "No UE4SS mod folders found in '$workspaceRoot\mods\ue4ss'."
        }
        & (Join-Path $PSScriptRoot "Deploy-UE4SSMods.ps1") -PalServerRoot $PalServerRoot
    } -CanSkip
}

if (-not $SkipPalDefender) {
    Invoke-Step -Name "PalDefender" -Action {
        $params = @{
            PalServerRoot = $PalServerRoot
        }
        if ($AllowMissingExpectedFiles) {
            $params["AllowMissingExpectedFiles"] = $true
        }
        & (Join-Path $PSScriptRoot "Deploy-PalDefender.ps1") @params
    }
}

if (-not $SkipOfficialMods) {
    Invoke-Step -Name "Official server mods" -Action {
        if (-not (Has-OfficialMods -WorkspaceRoot $workspaceRoot)) {
            throw "No official mod folders with Info.json found in '$workspaceRoot\mods\workshop'."
        }
        & (Join-Path $PSScriptRoot "Deploy-PalServerMods.ps1") -PalServerRoot $PalServerRoot
    } -CanSkip
}

Write-Host ""
Write-Host "Deploy-All finished."
