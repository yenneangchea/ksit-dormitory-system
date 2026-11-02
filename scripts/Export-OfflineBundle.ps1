<#
.SYNOPSIS
Creates a credential-free offline KSIT source-and-recovery bundle from committed Git source.

.EXAMPLE
.\scripts\Export-OfflineBundle.ps1

.EXAMPLE
.\scripts\Export-OfflineBundle.ps1 -DatabaseBackupFile .\backups\ksit-public-20260823-120000.sql
#>
[CmdletBinding()]
param(
    [string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) 'offline-bundles'),
    [string]$DatabaseBackupFile
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw 'git was not found. Install Git before creating an offline source bundle.'
}
if ($DatabaseBackupFile -and -not (Test-Path $DatabaseBackupFile)) {
    throw "Database backup file was not found: $DatabaseBackupFile"
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$bundleName = "ksit-dormitory-offline-$timestamp"
$bundleFile = Join-Path $OutputDirectory "$bundleName.zip"
$workspace = Join-Path ([System.IO.Path]::GetTempPath()) "$bundleName-$([Guid]::NewGuid().ToString('N'))"
$sourceZip = Join-Path $workspace 'source.zip'

try {
    New-Item -ItemType Directory -Path $workspace -Force | Out-Null
    $dirty = & git -C $repoRoot status --porcelain
    if ($dirty) { Write-Warning 'The bundle contains committed HEAD only; uncommitted changes are excluded.' }
    $commit = (& git -C $repoRoot rev-parse HEAD).Trim()
    & git -C $repoRoot archive --format=zip --output=$sourceZip HEAD
    if ($LASTEXITCODE -ne 0) { throw 'git archive failed.' }
    Expand-Archive -Path $sourceZip -DestinationPath (Join-Path $workspace 'repository') -Force
    if ($DatabaseBackupFile) {
        Copy-Item -Path $DatabaseBackupFile -Destination (Join-Path $workspace (Split-Path -Leaf $DatabaseBackupFile))
        if (Test-Path "$DatabaseBackupFile.sha256") {
            Copy-Item -Path "$DatabaseBackupFile.sha256" -Destination (Join-Path $workspace "$(Split-Path -Leaf $DatabaseBackupFile).sha256")
        }
    }
    @"
KSIT Dormitory offline recovery bundle
Created UTC: $([DateTime]::UtcNow.ToString('o'))
Git commit: $commit
Database backup included: $([bool]$DatabaseBackupFile)
Credential boundary: No .env files, private keys, database URLs, generated backups, node_modules, or build output are included.
Contents: committed source code, Supabase migrations, sample seeds, offline environment templates, backup scripts, and recovery documentation.
"@ | Set-Content -Encoding utf8 -Path (Join-Path $workspace 'BUNDLE_MANIFEST.txt')
    Compress-Archive -Path (Join-Path $workspace '*') -DestinationPath $bundleFile -Force
    $hash = Get-FileHash -Algorithm SHA256 -Path $bundleFile
    "$($hash.Hash.ToLower())  $(Split-Path -Leaf $bundleFile)" | Set-Content -Encoding ascii -Path "$bundleFile.sha256"
    Write-Host "Offline bundle created: $bundleFile"
    Write-Host "Checksum file: $bundleFile.sha256"
} finally {
    Remove-Item -Path $workspace -Recurse -Force -ErrorAction SilentlyContinue
}
