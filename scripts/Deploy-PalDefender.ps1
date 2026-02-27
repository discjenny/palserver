[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [string]$SourcePalDefenderDir = (Join-Path $PSScriptRoot "..\mods\paldefender\package"),
    [switch]$AllowMissingExpectedFiles
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

$PalServerRoot = Get-FullPath -PathValue $PalServerRoot
$SourcePalDefenderDir = Get-FullPath -PathValue $SourcePalDefenderDir

$serverExe = Join-Path $PalServerRoot "PalServer.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'. Set -PalServerRoot correctly."
}

if (-not (Test-Path -LiteralPath $SourcePalDefenderDir)) {
    throw "Source PalDefender folder not found: '$SourcePalDefenderDir'."
}

$win64Dir = Join-Path $PalServerRoot "Pal\Binaries\Win64"
if (-not (Test-Path -LiteralPath $win64Dir)) {
    throw "Win64 binaries folder not found: '$win64Dir'."
}

$expectedFiles = @("d3d9.dll", "PalDefender.dll")
if (-not $AllowMissingExpectedFiles) {
    foreach ($file in $expectedFiles) {
        $src = Join-Path $SourcePalDefenderDir $file
        if (-not (Test-Path -LiteralPath $src)) {
            throw "Expected file missing in source: '$src'. Use -AllowMissingExpectedFiles to bypass."
        }
    }
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupRoot = Join-Path $win64Dir "palworld-mod-backups"
$backupDir = Join-Path $backupRoot "paldefender-$timestamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

$sourceItems = Get-ChildItem -Path $SourcePalDefenderDir -Force | Where-Object {
    -not (
        -not $_.PSIsContainer -and
        $_.Name -imatch "^readme(\..*)?$"
    )
}
if ($sourceItems.Count -eq 0) {
    throw "No files found in '$SourcePalDefenderDir'."
}

foreach ($item in $sourceItems) {
    $target = Join-Path $win64Dir $item.Name
    if (Test-Path -LiteralPath $target) {
        $backupTarget = Join-Path $backupDir $item.Name
        Copy-Item -LiteralPath $target -Destination $backupTarget -Recurse -Force
        Remove-Item -LiteralPath $target -Recurse -Force
    }
    Copy-Item -LiteralPath $item.FullName -Destination $target -Recurse -Force
}

Write-Host ""
Write-Host "PalDefender deployment complete."
Write-Host "Source: $SourcePalDefenderDir"
Write-Host "Target Win64: $win64Dir"
Write-Host "Backup dir: $backupDir"

foreach ($file in $expectedFiles) {
    $deployed = Join-Path $win64Dir $file
    if (Test-Path -LiteralPath $deployed) {
        $hash = Get-FileHash -LiteralPath $deployed -Algorithm SHA256
        Write-Host "$($hash.Path) SHA256=$($hash.Hash)"
    }
}
