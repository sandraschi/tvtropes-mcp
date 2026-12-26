$ErrorActionPreference = "Stop"
# The installed app's own backend port (WEBAPP_PORTS.md). Same value as BACKEND_PORT in src/backend.rs.
$OperatorPort = 11344
$Root = Split-Path -Parent $PSScriptRoot
$RepoName = Split-Path -Leaf $Root
$Triple = "x86_64-pc-windows-msvc"
$ResourceDir = "$PSScriptRoot\resources"
$DevDir = "$PSScriptRoot\binaries"
New-Item -ItemType Directory -Force -Path $ResourceDir, $DevDir | Out-Null

Write-Host "=== ${RepoName} Tauri Release Build ===" -ForegroundColor Cyan

# Step 1: TypeScript lint gate + frontend build
$frontendDirs = @("web_sota", "webapp/frontend", "webapp")
foreach ($dir in $frontendDirs) {
    $frontend = Join-Path $Root $dir
    if (Test-Path "$frontend\package.json") {
        Write-Host "-> [1/4] Building frontend ($dir)..." -ForegroundColor Yellow
        Push-Location $frontend
        npm ci --silent
        if ($LASTEXITCODE -ne 0) { throw "npm ci failed" }

        Write-Host "  tsc --noEmit..." -ForegroundColor Gray
        $tscOut = npx tsc --noEmit 2>&1
        $tscExit = $LASTEXITCODE
        if ($tscExit -ne 0) {
            Write-Host "  TypeScript compilation FAILED - fix errors before building NSIS" -ForegroundColor Red
            Write-Host $tscOut
            throw "TypeScript compilation failed - fix all errors before building NSIS installer"
        }

        # The window has no dev proxy, so the backend address is built in.
        $env:VITE_API_BASE = "http://127.0.0.1:$OperatorPort"
        npm run build
        if ($LASTEXITCODE -ne 0) { throw "Frontend build failed" }
        Pop-Location
        break
    }
}

# Step 2: PyInstaller backend (onefile)
Write-Host "-> [2/4] PyInstaller backend..." -ForegroundColor Yellow
$specFile = "$Root\${RepoName}-backend.spec"
if (Test-Path $specFile) {
    Push-Location $Root
    # Patch fastmcp to not crash on missing metadata (dist-info stripped below)
    $fm = "$Root\.venv\Lib\site-packages\fastmcp\__init__.py"
    if (Test-Path $fm) {
        $c = Get-Content $fm -Raw
        if ($c -match 'except PackageNotFoundError:\s+    __version__ = _version\("fastmcp"\)') {
            $c = $c -replace 'except PackageNotFoundError:\s+    __version__ = _version\("fastmcp"\)', 'except PackageNotFoundError:
    try:
        __version__ = _version("fastmcp")
    except PackageNotFoundError:
        __version__ = "0.0.0"'
            Set-Content $fm -Value $c -Encoding utf8
            Write-Host "  Patched fastmcp metadata fallback" -ForegroundColor Yellow
        }
    }
    $pyinstaller = "$Root\.venv\Scripts\pyinstaller.exe"
    if (-not (Test-Path $pyinstaller)) { throw "PyInstaller not found at $pyinstaller - run 'uv sync --all-extras --all-groups'" }
    & $pyinstaller "$specFile" --clean --noconfirm
    if ($LASTEXITCODE -ne 0) { throw "PyInstaller failed with exit code $LASTEXITCODE" }
    Pop-Location
} else {
    Write-Host "  WARNING: spec file not found at $specFile - using existing backend exe if present" -ForegroundColor DarkYellow
}

# Step 3: Embed in Tauri resources (+ dev fallback)
Write-Host "-> [3/4] Embedding backend..." -ForegroundColor Yellow
$src = "$Root\dist\${RepoName}-backend.exe"
if (-not (Test-Path $src)) { throw "Backend exe not found at $src - PyInstaller step failed" }
$sizeMB = (Get-Item $src).Length / 1MB
if ($sizeMB -lt 5) {
    throw "Backend exe is only $([math]::Round($sizeMB, 1)) MB at $src - PyInstaller produced an empty/broken binary"
}
$probe = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
$probe.Start(); $testPort = $probe.LocalEndpoint.Port; $probe.Stop()
Write-Host "  Smoke-testing frozen binary on port $testPort..." -ForegroundColor Yellow
$smokeLog = "$Root\dist\smoke-stderr.log"
$smokeData = Join-Path $env:TEMP "$RepoName-smoke-$testPort"
New-Item -ItemType Directory -Force -Path $smokeData | Out-Null
$env:MCP_PORT = "$testPort"; $env:TVTROPES_MCP_AUTOSTART = "0"; $env:TVTROPES_MCP_DATA_DIR = $smokeData
$testProc = Start-Process -FilePath $src -WindowStyle Hidden -PassThru -RedirectStandardError $smokeLog
Remove-Item Env:\MCP_PORT, Env:\TVTROPES_MCP_AUTOSTART, Env:\TVTROPES_MCP_DATA_DIR
$passed = @()
try {
    foreach ($path in @("/api/health", "/api/status")) {
        for ($i = 0; $i -lt 120 -and -not $testProc.HasExited; $i++) {
            try {
                $r = Invoke-WebRequest "http://127.0.0.1:$testPort$path" -UseBasicParsing -TimeoutSec 10
                if ($r.StatusCode -eq 200) { $null = $r.Content | ConvertFrom-Json; $passed += $path; break }
            } catch { Start-Sleep -Milliseconds 500 }
        }
    }
} finally {
    # /T: a onefile exe is a launcher plus the real server
    if (-not $testProc.HasExited) { & taskkill.exe /F /T /PID $testProc.Id 2>&1 | Out-Null }
}
if ($passed.Count -ne 2) {
    throw "Frozen binary did not answer all smoke routes on port $testPort (passed: $passed):`n$(Get-Content $smokeLog -Raw)"
}
Remove-Item $smokeLog -Force -ErrorAction SilentlyContinue
Remove-Item $smokeData -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "  Frozen binary smoke test PASSED ($($passed -join ', ') returned 200)" -ForegroundColor Green

Copy-Item $src "$ResourceDir\${RepoName}-backend.exe" -Force
Copy-Item $src "$DevDir\${RepoName}-backend-$Triple.exe" -Force
Write-Host "  Backend exe: $([math]::Round($sizeMB, 1)) MB" -ForegroundColor Green

# Bundle .env.example (NEVER the real .env - contains developer API keys)
$envExample = "$Root\.env.example"
if (Test-Path $envExample) {
    Copy-Item $envExample "$ResourceDir\.env.example" -Force
    Write-Host "  Bundled .env.example ($((Get-Item $envExample).Length) bytes)" -ForegroundColor Green
} else {
    throw ".env.example not found at $envExample"
}

# Step 4: Single NSIS installer
Write-Host "-> [4/4] Tauri NSIS bundle..." -ForegroundColor Yellow
Push-Location $PSScriptRoot
$env:Path = "$env:USERPROFILE\.cargo\bin;$env:Path"
npx @tauri-apps/cli build --bundles nsis
if ($LASTEXITCODE -ne 0) { throw "Tauri build failed with exit code $LASTEXITCODE" }
Pop-Location
$shell = "$PSScriptRoot\target\release\$RepoName-native.exe"
if ([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($shell)).Contains("VCRUNTIME140.dll")) {
    throw "$shell needs VCRUNTIME140.dll and would not start on a clean PC (see .cargo/config.toml)"
}

# Stage to repo dist/
$distDir = Join-Path $Root "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$nsisDir = "$PSScriptRoot\target\release\bundle\nsis"
$version = (Get-Content "$PSScriptRoot\tauri.conf.json" -Raw | ConvertFrom-Json).version
$built = @(Get-ChildItem "$nsisDir\*_${version}_x64-setup.exe")
if ($built.Count -ne 1) { throw "Expected one installer for $version in $nsisDir, found $($built.Count)" }
$installer = "$distDir\$RepoName-$version-setup.exe"
Copy-Item $built[0].FullName $installer -Force
$strayExe = "$PSScriptRoot\target\release\tvtropes-mcp-backend.exe"
if (Test-Path $strayExe) { Remove-Item $strayExe -Force; Write-Host "  Cleaned stray: $strayExe" -ForegroundColor DarkGray }

Write-Host "=== Build complete ===" -ForegroundColor Green
Write-Host "Ship: $installer"

