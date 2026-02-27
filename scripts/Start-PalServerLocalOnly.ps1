[CmdletBinding()]
param(
    [string]$PalServerRoot = "C:\Program Files (x86)\Steam\steamapps\common\PalServer",
    [int]$Port = 8211,
    [int]$Players = 16,
    [string[]]$AdditionalArgs = @()
)

$ErrorActionPreference = "Stop"

$PalServerRoot = [System.IO.Path]::GetFullPath($PalServerRoot)
$serverExe = Join-Path $PalServerRoot "PalServer.exe"

if (-not (Test-Path -LiteralPath $serverExe)) {
    throw "PalServer.exe not found at '$serverExe'."
}

$windowsServerConfigDir = Join-Path $PalServerRoot "Pal\Saved\Config\WindowsServer"
$palWorldSettings = Join-Path $windowsServerConfigDir "PalWorldSettings.ini"
$defaultSettings = Join-Path $PalServerRoot "DefaultPalWorldSettings.ini"

if (-not (Test-Path -LiteralPath $palWorldSettings) -and (Test-Path -LiteralPath $defaultSettings)) {
    New-Item -ItemType Directory -Path $windowsServerConfigDir -Force | Out-Null
    Copy-Item -LiteralPath $defaultSettings -Destination $palWorldSettings -Force
    Write-Host "Created missing PalWorldSettings.ini from default template."
}

$args = @(
    "-port=$Port",
    "-players=$Players",
    "-useperfthreads",
    "-NoAsyncLoadingThread",
    "-UseMultithreadForDS",
    "-logformat=text"
)

if ($AdditionalArgs.Count -gt 0) {
    $args += $AdditionalArgs
}

Write-Host "Launching PalServer locally on 127.0.0.1:$Port"
Write-Host "Args: $($args -join ' ')"
Write-Host "Note: This script intentionally does not add -publiclobby."

Start-Process -FilePath $serverExe -ArgumentList $args -WorkingDirectory $PalServerRoot
