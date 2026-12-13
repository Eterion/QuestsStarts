$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'setup-tests.ps1')
& (Join-Path $PSScriptRoot 'test.ps1')
