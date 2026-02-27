[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [string]$SourceUE4SSRuntimeDir = (Join-Path $PSScriptRoot "..\mods\ue4ss-runtime\package"),
    [switch]$AllowMissingExpectedFiles,
    [switch]$SkipLegacyCleanup
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

function Backup-Path {
    param(
        [Parameter(Mandatory = $true)][string]$PathValue,
        [Parameter(Mandatory = $true)][string]$BackupRoot,
        [Parameter(Mandatory = $true)][string]$BaseRoot
    )

    if (-not (Test-Path -LiteralPath $PathValue)) {
        return
    }

    $relative = $PathValue.Substring($BaseRoot.Length).TrimStart('\', '/')
    $backupTarget = Join-Path $BackupRoot $relative
    $backupParent = Split-Path -Path $backupTarget -Parent
    New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
    Copy-Item -LiteralPath $PathValue -Destination $backupTarget -Recurse -Force
}

$PalServerRoot = Get-FullPath -PathValue $PalServerRoot
$SourceUE4SSRuntimeDir = Get-FullPath -PathValue $SourceUE4SSRuntimeDir

$serverExe = Join-Path $PalServerRoot "PalServer.exe"
if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'. Set -PalServerRoot correctly."
}

if (-not (Test-Path -LiteralPath $SourceUE4SSRuntimeDir)) {
    throw "Source UE4SS runtime folder not found: '$SourceUE4SSRuntimeDir'."
}

$win64Dir = Join-Path $PalServerRoot "Pal\Binaries\Win64"
if (-not (Test-Path -LiteralPath $win64Dir)) {
    throw "Win64 binaries folder not found: '$win64Dir'."
}

$sourceItems = Get-ChildItem -Path $SourceUE4SSRuntimeDir -Force | Where-Object {
    -not (
        -not $_.PSIsContainer -and
        $_.Name -imatch "^readme(\..*)?$"
    )
}
if ($sourceItems.Count -eq 0) {
    throw "No files found in '$SourceUE4SSRuntimeDir'."
}

$sourceUE4SSDir = Join-Path $SourceUE4SSRuntimeDir "ue4ss"
$expectedUE4SSFiles = @(
    "UE4SS.dll",
    "UE4SS-settings.ini",
    "MemberVariableLayout.ini"
)
$proxyNames = @("dwmapi.dll", "xinput1_3.dll", "dinput8.dll")
$sourceProxies = $proxyNames | ForEach-Object {
    $proxyPath = Join-Path $SourceUE4SSRuntimeDir $_
    if (Test-Path -LiteralPath $proxyPath) {
        $proxyPath
    }
}
$sourceProxyNames = @($sourceProxies | ForEach-Object { [System.IO.Path]::GetFileName($_).ToLowerInvariant() })

if (-not $AllowMissingExpectedFiles) {
    if (-not (Test-Path -LiteralPath $sourceUE4SSDir)) {
        throw "UE4SS runtime package missing required folder: '$sourceUE4SSDir'."
    }
    $missingUE4SSFiles = @()
    foreach ($requiredFile in $expectedUE4SSFiles) {
        $requiredPath = Join-Path $sourceUE4SSDir $requiredFile
        if (-not (Test-Path -LiteralPath $requiredPath)) {
            $missingUE4SSFiles += $requiredFile
        }
    }
    if ($missingUE4SSFiles.Count -gt 0) {
        throw "UE4SS runtime package missing required file(s) under 'ue4ss': $($missingUE4SSFiles -join ', ')."
    }
    if ($sourceProxies.Count -eq 0) {
        throw "UE4SS runtime package missing proxy DLL (dwmapi.dll/xinput1_3.dll/dinput8.dll)."
    }
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupRoot = Join-Path $win64Dir "palworld-mod-backups"
$backupDir = Join-Path $backupRoot "ue4ss-runtime-$timestamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

if (-not $SkipLegacyCleanup) {
    $legacyTargets = @(
        "UE4SS.dll",
        "UE4SS-settings.ini",
        "UE4SS.log",
        "Changelog.md",
        "Mods",
        "UE4SS"
    )
    foreach ($legacy in $legacyTargets) {
        $legacyPath = Join-Path $win64Dir $legacy
        if (Test-Path -LiteralPath $legacyPath) {
            Backup-Path -PathValue $legacyPath -BackupRoot $backupDir -BaseRoot $win64Dir
            Remove-Item -LiteralPath $legacyPath -Recurse -Force
        }
    }
}

foreach ($proxy in $proxyNames) {
    $targetProxy = Join-Path $win64Dir $proxy
    if ((-not $SkipLegacyCleanup) -and (Test-Path -LiteralPath $targetProxy) -and ($sourceProxyNames -notcontains $proxy.ToLowerInvariant())) {
        Backup-Path -PathValue $targetProxy -BackupRoot $backupDir -BaseRoot $win64Dir
        Remove-Item -LiteralPath $targetProxy -Recurse -Force
    }
}

foreach ($sourceProxy in $sourceProxies) {
    $targetProxy = Join-Path $win64Dir ([System.IO.Path]::GetFileName($sourceProxy))
    if (Test-Path -LiteralPath $targetProxy) {
        Backup-Path -PathValue $targetProxy -BackupRoot $backupDir -BaseRoot $win64Dir
        Remove-Item -LiteralPath $targetProxy -Force
    }
    Copy-Item -LiteralPath $sourceProxy -Destination $targetProxy -Force
}

if (Test-Path -LiteralPath $sourceUE4SSDir) {
    $targetUE4SSDir = Join-Path $win64Dir "ue4ss"
    if (Test-Path -LiteralPath $targetUE4SSDir) {
        Backup-Path -PathValue $targetUE4SSDir -BackupRoot $backupDir -BaseRoot $win64Dir
        Remove-Item -LiteralPath $targetUE4SSDir -Recurse -Force
    }
    Copy-Item -LiteralPath $sourceUE4SSDir -Destination $win64Dir -Recurse -Force
}

Write-Host ""
Write-Host "UE4SS runtime deployment complete."
Write-Host "Source: $SourceUE4SSRuntimeDir"
Write-Host "Target Win64: $win64Dir"
Write-Host "Backup dir: $backupDir"

@(
    (Join-Path $win64Dir "dwmapi.dll"),
    (Join-Path $win64Dir "xinput1_3.dll"),
    (Join-Path $win64Dir "dinput8.dll"),
    (Join-Path $win64Dir "ue4ss\UE4SS.dll"),
    (Join-Path $win64Dir "ue4ss\MemberVariableLayout.ini")
) | ForEach-Object {
    if (Test-Path -LiteralPath $_) {
        $hash = Get-FileHash -LiteralPath $_ -Algorithm SHA256
        Write-Host "$($hash.Path) SHA256=$($hash.Hash)"
    }
}
