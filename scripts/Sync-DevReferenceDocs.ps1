[CmdletBinding()]
param(
    [string]$OutputDir = (Join-Path $PSScriptRoot "..\docs\dev-reference\upstream"),
    [int]$TimeoutSec = 30
)

$ErrorActionPreference = "Stop"

function Get-FullPath {
    param([Parameter(Mandatory = $true)][string]$PathValue)
    return [System.IO.Path]::GetFullPath($PathValue)
}

function Get-SafeFileName {
    param([Parameter(Mandatory = $true)][string]$Value)
    $invalid = [System.IO.Path]::GetInvalidFileNameChars()
    $safe = $Value
    foreach ($c in $invalid) {
        $safe = $safe.Replace($c, '-')
    }
    return $safe
}

function Download-Reference {
    param(
        [Parameter(Mandatory = $true)][string]$Url,
        [Parameter(Mandatory = $true)][string]$DestinationPath,
        [Parameter(Mandatory = $true)][int]$TimeoutSec
    )

    $attemptUrls = New-Object System.Collections.Generic.List[string]
    $attemptUrls.Add($Url)
    if (-not $Url.EndsWith("/")) {
        $attemptUrls.Add("$Url/")
    }

    $lastError = $null
    foreach ($attemptUrl in $attemptUrls) {
        try {
            Invoke-WebRequest -Uri $attemptUrl -OutFile $DestinationPath -TimeoutSec $TimeoutSec -MaximumRedirection 8 | Out-Null
            return @{ status = "ok"; error = $null; resolved_url = $attemptUrl }
        } catch {
            $lastError = $_.Exception.Message
        }
    }

    return @{ status = "error"; error = $lastError; resolved_url = $null }
}

$OutputDir = Get-FullPath -PathValue $OutputDir
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

$sources = @(
    @{ Id = "palworld-mod"; Type = "official"; Url = "https://tech.palworldgame.com/settings-and-operation/mod" },
    @{ Id = "palworld-pvp"; Type = "official"; Url = "https://tech.palworldgame.com/settings-and-operation/pvp" },
    @{ Id = "palworld-config"; Type = "official"; Url = "https://tech.palworldgame.com/settings-and-operation/configuration" },
    @{ Id = "palworld-commands"; Type = "official"; Url = "https://tech.palworldgame.com/settings-and-operation/commands" },
    @{ Id = "palworld-rest-api"; Type = "official"; Url = "https://tech.palworldgame.com/api/rest-api/palwold-rest-api" },
    @{ Id = "ue4ss-docs-home"; Type = "official"; Url = "https://docs.ue4ss.com" },
    @{ Id = "ue4ss-lua-mod"; Type = "official"; Url = "https://docs.ue4ss.com/dev/guides/creating-a-lua-mod.html" },
    @{ Id = "ue4ss-cpp-mod"; Type = "official"; Url = "https://docs.ue4ss.com/dev/guides/creating-a-c++-mod.html" },
    @{ Id = "ue4ss-registerhook"; Type = "official"; Url = "https://docs.ue4ss.com/dev/lua-api/global-functions/registerhook.html" },
    @{ Id = "ue4ss-releases"; Type = "official"; Url = "https://github.com/UE4SS-RE/RE-UE4SS/releases" },
    @{ Id = "ue4ss-palworld-experimental"; Type = "community"; Url = "https://github.com/Okaetsu/RE-UE4SS/releases/tag/experimental-palworld" },
    @{ Id = "paldefender-repo"; Type = "official"; Url = "https://github.com/Ultimeit/PalDefender" },
    @{ Id = "paldefender-releases"; Type = "official"; Url = "https://github.com/Ultimeit/palguard/releases" },
    @{ Id = "palschema-docs"; Type = "community"; Url = "https://okaetsu.github.io/PalSchema/docs/gettingstarted" },
    @{ Id = "palworld-modding-kit"; Type = "community"; Url = "https://github.com/localcc/PalworldModdingKit" }
)

$results = New-Object System.Collections.Generic.List[object]
$fetchedAtUtc = (Get-Date).ToUniversalTime().ToString("o")

foreach ($source in $sources) {
    $name = "{0}-{1}.html" -f $source.Type, $source.Id
    $fileName = Get-SafeFileName -Value $name
    $dest = Join-Path $OutputDir $fileName

    $download = Download-Reference -Url $source.Url -DestinationPath $dest -TimeoutSec $TimeoutSec

    $results.Add([PSCustomObject]@{
        id = $source.Id
        type = $source.Type
        url = $source.Url
        fetched_at_utc = $fetchedAtUtc
        resolved_url = $download.resolved_url
        status = $download.status
        error = $download.error
        file = if ($download.status -eq "ok") { $dest } else { $null }
    })
}

$manifestPath = Join-Path $OutputDir "manifest.json"
$results | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding ASCII

Write-Host "Downloaded $($results.Count) references to: $OutputDir"
Write-Host "Manifest: $manifestPath"
