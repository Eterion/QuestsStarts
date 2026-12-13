$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$providerRoot = Join-Path $projectRoot 'work/QuestieDB-provider'
$lua = Join-Path $providerRoot 'tools/lua-binary/lua.exe'
if ((Get-FileHash -LiteralPath $lua -Algorithm SHA256).Hash -ine '1e2911d6e9e29c2a0bd14a7e5477c4c42e433a3d13a5d82ff7a414d9782a7f0e') { throw 'Unexpected Lua test interpreter.' }
New-Item -ItemType Directory -Path (Join-Path $projectRoot 'work/provider-tests') -Force | Out-Null
$classes = [ordered]@{WARRIOR=1;PALADIN=2;HUNTER=3;ROGUE=4;PRIEST=5;SHAMAN=7;MAGE=8;WARLOCK=9;DRUID=11}
Push-Location $providerRoot
try {
    foreach ($mode in @('source','baked')) {
        foreach ($entry in $classes.GetEnumerator()) {
            & $lua (Join-Path $projectRoot 'tests/provider-integration.lua') $projectRoot $mode $entry.Key $entry.Value
            if ($LASTEXITCODE -ne 0) { throw "Provider integration failed: $mode $($entry.Key)" }
        }
    }
} finally { Pop-Location }
& $lua (Join-Path $projectRoot 'tests/run.lua') $projectRoot
if ($LASTEXITCODE -ne 0) { throw 'Runtime tests failed.' }
# Parse every shipped Lua chunk.
Get-ChildItem -LiteralPath (Join-Path $projectRoot 'addon/QuestsStarts') -Filter '*.lua' -Recurse | ForEach-Object {
    $env:QUESTSSTARTS_PARSE_FILE = $_.FullName
    & $lua -e 'assert(loadfile(os.getenv("QUESTSSTARTS_PARSE_FILE")))'
    if ($LASTEXITCODE -ne 0) { throw "Lua parse failed: $($_.FullName)" }
}
Remove-Item Env:QUESTSSTARTS_PARSE_FILE
[xml]$pins = Get-Content -LiteralPath (Join-Path $projectRoot 'addon/QuestsStarts/Pins.xml') -Raw
$addonRoot = Join-Path $projectRoot 'addon/QuestsStarts'
if (Test-Path -LiteralPath (Join-Path $addonRoot 'Data/Tirisfal.lua')) { throw 'Retired quest snapshot must not ship.' }
if ((Get-Content -LiteralPath (Join-Path $addonRoot 'QuestsStarts.toc') -Raw) -notmatch '(?m)^## Dependencies:.*QuestieDB') { throw 'QuestieDB must be a required dependency.' }
Get-Content -LiteralPath (Join-Path $addonRoot 'QuestsStarts.toc') | Where-Object { $_.Trim() -and -not $_.StartsWith('#') } | ForEach-Object {
    if (-not (Test-Path -LiteralPath (Join-Path $addonRoot $_))) { throw "Missing TOC file: $_" }
}
Write-Output 'Lua syntax, XML parsing, and TOC file checks passed.'
$mapsRoot = Join-Path $addonRoot 'Maps'
$mapSources = Get-Content -LiteralPath (Join-Path $mapsRoot 'ClassicBlizzardSources.json') -Raw | ConvertFrom-Json
foreach ($asset in $mapSources.files) {
    if ($asset.file -notmatch '^(WailingCaverns|BlackrockSpire)/[A-Za-z0-9_]+\.blp$') { throw 'Unexpected archived map path.' }
    $path = Join-Path $mapsRoot $asset.file
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ine $asset.sha256) {
        throw "Archived Blizzard map differs from its pinned source: $($asset.file)"
    }
    $header = [System.IO.File]::ReadAllBytes($path)
    if ([System.Text.Encoding]::ASCII.GetString($header, 0, 4) -ne 'BLP2' -or
        [BitConverter]::ToUInt32($header, 12) -ne 256 -or [BitConverter]::ToUInt32($header, 16) -ne 256) {
        throw "Expected a 256x256 Blizzard BLP2 map tile: $($asset.file)"
    }
}
Write-Output "Verified $($mapSources.files.Count) archived Blizzard map tiles against pinned hashes and dimensions."
