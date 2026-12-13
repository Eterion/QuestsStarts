$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$target = Get-Content (Join-Path $PSScriptRoot 'provider-test-target.json') -Raw | ConvertFrom-Json
$source = Join-Path $projectRoot 'work/QuestieDB-provider'
if (-not (Test-Path -LiteralPath (Join-Path $source '.git'))) {
    git init $source
    if ($LASTEXITCODE -ne 0) { throw 'Provider test checkout creation failed.' }
    git -C $source fetch --depth 1 https://github.com/Questie/QuestieDB.git $target.revision
    if ($LASTEXITCODE -ne 0) { throw 'Provider test checkout download failed.' }
    git -C $source checkout --detach FETCH_HEAD
    if ($LASTEXITCODE -ne 0) { throw 'Provider test checkout failed.' }
}
if ((git -C $source rev-parse HEAD).Trim() -ne $target.revision) { throw 'Unexpected provider test revision.' }
$zip = Join-Path $projectRoot ('work/'+$target.filename)
if (-not (Test-Path -LiteralPath $zip)) {
    Invoke-WebRequest ('https://github.com/Questie/QuestieDB/releases/download/v'+$target.version+'/'+$target.filename) -OutFile $zip
}
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ine $target.sha256) { throw 'Provider test package checksum mismatch.' }
$package = Join-Path $projectRoot 'work/QuestieDB-provider-package'
Expand-Archive -LiteralPath $zip -DestinationPath $package -Force
Write-Output "Prepared source and released Forever package for QuestieDB $($target.version). This is a test target, not a runtime snapshot."
