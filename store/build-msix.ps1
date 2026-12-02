# Builds an UNSIGNED .msix for Microsoft Store submission (Microsoft signs it during certification).
# Run after: npx tauri build --no-bundle
# Needs repository variables: MSIX_IDENTITY_NAME, MSIX_PUBLISHER, MSIX_PUBLISHER_DISPLAY
# (copy them exactly from Partner Center > Product identity).
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..')

foreach ($v in 'MSIX_IDENTITY_NAME', 'MSIX_PUBLISHER', 'MSIX_PUBLISHER_DISPLAY') {
  if (-not [Environment]::GetEnvironmentVariable($v)) {
    Write-Host "::error::Missing repository variable $v. Add it under Settings > Secrets and variables > Actions > Variables, using the value from Partner Center > Product identity."
    exit 1
  }
}

$conf = Get-Content (Join-Path $root 'src-tauri/tauri.conf.json') -Raw | ConvertFrom-Json
$semver = [string]$conf.version
if ($semver -notmatch '^\d+\.\d+\.\d+$') { Write-Host "::error::Version '$semver' in tauri.conf.json must look like 1.2.3"; exit 1 }
$version = "$semver.0"

$exe = Join-Path $root 'src-tauri/target/release/folio.exe'
if (-not (Test-Path $exe)) { Write-Host "::error::$exe not found. Run 'npx tauri build --no-bundle' first."; exit 1 }

$stage = Join-Path $root 'out/msix-stage'
$outDir = Join-Path $root 'out'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path (Join-Path $stage 'Assets') | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

Copy-Item $exe (Join-Path $stage 'folio.exe')
foreach ($a in 'Square44x44Logo.png', 'Square150x150Logo.png', 'StoreLogo.png') {
  $src = Join-Path $root "src-tauri/icons/$a"
  if (-not (Test-Path $src)) { Write-Host "::error::Missing icon $src. Run 'npx tauri icon src-tauri/icons/icon.png'."; exit 1 }
  Copy-Item $src (Join-Path $stage "Assets/$a")
}

$m = Get-Content (Join-Path $root 'store/AppxManifest.template.xml') -Raw
$m = $m.Replace('__IDENTITY_NAME__', $env:MSIX_IDENTITY_NAME).Replace('__PUBLISHER__', $env:MSIX_PUBLISHER).Replace('__PUBLISHER_DISPLAY__', $env:MSIX_PUBLISHER_DISPLAY).Replace('__VERSION__', $version)
[IO.File]::WriteAllText((Join-Path $stage 'AppxManifest.xml'), $m, (New-Object Text.UTF8Encoding($false)))

$makeappx = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\makeappx.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
if (-not $makeappx) { Write-Host '::error::makeappx.exe (Windows SDK) not found on this runner.'; exit 1 }

$msix = Join-Path $outDir "Folio_$version`_x64.msix"
if (Test-Path $msix) { Remove-Item $msix -Force }
& $makeappx.FullName pack /d $stage /p $msix /nologo
if ($LASTEXITCODE -ne 0) { Write-Host "::error::makeappx failed (exit $LASTEXITCODE). See the lines above."; exit $LASTEXITCODE }

$size = [math]::Round((Get-Item $msix).Length / 1MB, 1)
Write-Host "Built $msix ($size MB), identity $($env:MSIX_IDENTITY_NAME), version $version"
if ($env:GITHUB_STEP_SUMMARY) {
  "### MSIX built`n- File: ``$(Split-Path $msix -Leaf)`` ($size MB)`n- Identity: ``$($env:MSIX_IDENTITY_NAME)``, version ``$version```n- Unsigned on purpose: upload it to Partner Center and Microsoft signs it." | Add-Content $env:GITHUB_STEP_SUMMARY
}
