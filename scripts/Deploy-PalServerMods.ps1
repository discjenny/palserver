[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [string]$SourceWorkshopDir = (Join-Path $PSScriptRoot "..\mods\workshop"),
    [string]$WorkshopRootDir,
    [switch]$SkipCopy
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

$PalServerRoot = Get-FullPath -PathValue $PalServerRoot
$SourceWorkshopDir = Get-FullPath -PathValue $SourceWorkshopDir

$serverExe = Join-Path $PalServerRoot "PalServer.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'. Set -PalServerRoot to your real server path."
}

if (-not (Test-Path -LiteralPath $SourceWorkshopDir)) {
    throw "Source workshop folder not found: '$SourceWorkshopDir'."
}

$modsDir = Join-Path $PalServerRoot "Mods"
$targetWorkshopDir = if ([string]::IsNullOrWhiteSpace($WorkshopRootDir)) {
    Join-Path $modsDir "Workshop"
} else {
    Get-FullPath -PathValue $WorkshopRootDir
}

New-Item -ItemType Directory -Path $modsDir -Force | Out-Null
New-Item -ItemType Directory -Path $targetWorkshopDir -Force | Out-Null

$sourceMods = Get-ChildItem -Path $SourceWorkshopDir -Directory | Where-Object {
    Test-Path -LiteralPath (Join-Path $_.FullName "Info.json")
}

if ($sourceMods.Count -eq 0) {
    throw "No mod folders with Info.json were found in '$SourceWorkshopDir'."
}

$packageNames = New-Object System.Collections.Generic.List[string]

foreach ($modDir in $sourceMods) {
    $infoPath = Join-Path $modDir.FullName "Info.json"
    $infoRaw = Get-Content -LiteralPath $infoPath -Raw -Encoding UTF8

    try {
        $info = $infoRaw | ConvertFrom-Json
    } catch {
        throw "Info.json is not valid JSON: '$infoPath'"
    }

    if ([string]::IsNullOrWhiteSpace($info.PackageName)) {
        throw "Info.json missing PackageName: '$infoPath'"
    }

    $packageName = [string]$info.PackageName
    if (-not $packageNames.Contains($packageName)) {
        $packageNames.Add($packageName)
    }

    $rules = @($info.InstallRules)
    $hasServerRule = $false
    foreach ($rule in $rules) {
        if ($null -ne $rule -and $rule.PSObject.Properties.Name -contains "IsServer" -and $rule.IsServer) {
            $hasServerRule = $true
            break
        }
    }
    if (-not $hasServerRule) {
        Write-Warning "Mod '$($modDir.Name)' has no InstallRules.IsServer=true in Info.json. Verify it is server-compatible."
    }

    if (-not $SkipCopy) {
        $targetModDir = Join-Path $targetWorkshopDir $modDir.Name
        if (Test-Path -LiteralPath $targetModDir) {
            Remove-Item -LiteralPath $targetModDir -Recurse -Force
        }
        Copy-Item -LiteralPath $modDir.FullName -Destination $targetWorkshopDir -Recurse -Force
    }
}

$palModSettingsPath = Join-Path $modsDir "PalModSettings.ini"
$existingWorkshopRoot = $null
if (Test-Path -LiteralPath $palModSettingsPath) {
    $existingLines = Get-Content -LiteralPath $palModSettingsPath
    foreach ($line in $existingLines) {
        if ($line -match "^\s*WorkshopRootDir\s*=\s*(.+?)\s*$") {
            $existingWorkshopRoot = $Matches[1].Trim()
            break
        }
    }

    $backup = "$palModSettingsPath.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
    Copy-Item -LiteralPath $palModSettingsPath -Destination $backup -Force
    Write-Host "Backed up existing PalModSettings.ini to: $backup"
}

$resolvedWorkshopRoot = if ([string]::IsNullOrWhiteSpace($WorkshopRootDir)) {
    $existingWorkshopRoot
} else {
    Get-FullPath -PathValue $WorkshopRootDir
}

$outLines = New-Object System.Collections.Generic.List[string]
$outLines.Add("[PalModSettings]")
$outLines.Add("bGlobalEnableMod=true")
if (-not [string]::IsNullOrWhiteSpace($resolvedWorkshopRoot)) {
    $outLines.Add("WorkshopRootDir=$resolvedWorkshopRoot")
}
foreach ($pkg in $packageNames) {
    $outLines.Add("ActiveModList=$pkg")
}

Set-Content -LiteralPath $palModSettingsPath -Value $outLines -Encoding ASCII

Write-Host ""
Write-Host "Mod deployment complete."
Write-Host "Source mods: $($sourceMods.Count)"
Write-Host "Active packages: $($packageNames.Count)"
Write-Host "Target workshop dir: $targetWorkshopDir"
Write-Host "Updated: $palModSettingsPath"
