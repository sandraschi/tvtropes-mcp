#Requires -Version 5.1
<#
.SYNOPSIS
Builds the .mcpb bundle with the fleet pack pipeline.
Canonical implementation: mcp-central-docs/scripts/fleet-mcpb-pack.ps1
(resolved relative to this repo so naked clones on any drive keep working).
#>
param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path $RepoRoot).Path
$Central = Join-Path (Split-Path -Parent $RepoRoot) 'mcp-central-docs\scripts\fleet-mcpb-pack.ps1'
if (-not (Test-Path -LiteralPath $Central)) {
    throw "Fleet pack pipeline not found: $Central (clone mcp-central-docs next to this repo)."
}

# The pipeline copies src/tvtropes_mcp only. The server also imports scraper/, which lives at the repo root.
$stagedScraper = Join-Path $RepoRoot 'mcpb\scraper'
if (Test-Path $stagedScraper) { Remove-Item -Recurse -Force $stagedScraper }
New-Item -ItemType Directory -Path $stagedScraper | Out-Null
Copy-Item "$RepoRoot\scraper\*.py", "$RepoRoot\scraper\config.yaml" $stagedScraper
# The pipeline starts the packed server as a test: on its own port, and without crawling.
$env:TVTROPES_MCP_PORT = '39812'
$env:TVTROPES_MCP_AUTOSTART = '0'
try {
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Central -RepoRoot $RepoRoot
    if ($LASTEXITCODE -ne 0) { throw "fleet-mcpb-pack.ps1 failed (exit $LASTEXITCODE)" }
} finally {
    Remove-Item -Recurse -Force $stagedScraper
}
