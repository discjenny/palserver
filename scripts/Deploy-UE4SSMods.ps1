[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [string]$SourceUE4SSModsDir = (Join-Path $PSScriptRoot "..\mods\ue4ss"),
    [string]$TargetUE4SSRootDir,
    [switch]$SkipCopy
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

$PalServerRoot = Get-FullPath -PathValue $PalServerRoot
$SourceUE4SSModsDir = Get-FullPath -PathValue $SourceUE4SSModsDir

$serverExe = Join-Path $PalServerRoot "PalServer.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'. Set -PalServerRoot correctly."
}

if (-not (Test-Path -LiteralPath $SourceUE4SSModsDir)) {
    throw "Source UE4SS mod folder not found: '$SourceUE4SSModsDir'."
}

$win64Dir = Join-Path $PalServerRoot "Pal\Binaries\Win64"
if (-not (Test-Path -LiteralPath $win64Dir)) {
    throw "Win64 binaries folder not found: '$win64Dir'."
}

$targetModsDir = if ([string]::IsNullOrWhiteSpace($TargetUE4SSRootDir)) {
    Join-Path $win64Dir "ue4ss\Mods"
} else {
    Join-Path (Get-FullPath -PathValue $TargetUE4SSRootDir) "Mods"
}

$targetUE4SSRoot = Split-Path -Path $targetModsDir -Parent
if (-not (Test-Path -LiteralPath $targetUE4SSRoot)) {
    throw "UE4SS runtime root not found: '$targetUE4SSRoot'. Deploy runtime first with .\scripts\Deploy-UE4SSRuntime.ps1."
}
New-Item -ItemType Directory -Path $targetModsDir -Force | Out-Null

$sourceMods = Get-ChildItem -Path $SourceUE4SSModsDir -Directory
$sourceModsTxt = Join-Path $SourceUE4SSModsDir "mods.txt"
$hasSourceModsTxt = Test-Path -LiteralPath $sourceModsTxt

if ($sourceMods.Count -eq 0 -and -not $hasSourceModsTxt) {
    throw "No UE4SS mod folders or mods.txt were found in '$SourceUE4SSModsDir'."
}

if (-not $SkipCopy) {
    foreach ($modDir in $sourceMods) {
        $targetModDir = Join-Path $targetModsDir $modDir.Name
        if (Test-Path -LiteralPath $targetModDir) {
            Remove-Item -LiteralPath $targetModDir -Recurse -Force
        }
        Copy-Item -LiteralPath $modDir.FullName -Destination $targetModsDir -Recurse -Force
    }

    if ($hasSourceModsTxt) {
        $targetModsTxt = Join-Path $targetModsDir "mods.txt"
        Copy-Item -LiteralPath $sourceModsTxt -Destination $targetModsTxt -Force
    }
}

Write-Host ""
Write-Host "UE4SS mod deployment complete."
Write-Host "Source mods: $($sourceMods.Count)"
Write-Host "Applied mods.txt: $hasSourceModsTxt"
Write-Host "Target UE4SS root: $targetUE4SSRoot"
Write-Host "Target mods dir: $targetModsDir"
