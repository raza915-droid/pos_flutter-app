# Builds the Flutter web app and packs it together with the Node backend
# into a single zip (dist\pos_deploy.zip). The backend serves the frontend.
param(
  [string]$BackendDir = (Join-Path $PSScriptRoot '..\..\pos-backend'),
  [string]$OutZip = (Join-Path $PSScriptRoot '..\dist\pos_deploy.zip'),
  [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$appDir = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$BackendDir = (Resolve-Path $BackendDir).Path
$stage = Join-Path $appDir 'dist\stage'

if (-not $SkipBuild) {
  Push-Location $appDir
  flutter build web --release --base-href "/" --no-wasm-dry-run
  if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed' }
  Pop-Location
}
$webBuild = Join-Path $appDir 'build\web'
if (-not (Test-Path (Join-Path $webBuild 'index.html'))) { throw "Missing $webBuild\index.html" }

if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Path $stage | Out-Null

Copy-Item (Join-Path $BackendDir 'src') (Join-Path $stage 'src') -Recurse
foreach ($f in 'package.json', 'package-lock.json', '.env') {
  $p = Join-Path $BackendDir $f
  if (Test-Path $p) { Copy-Item $p $stage }
}
Copy-Item $webBuild (Join-Path $stage 'public') -Recurse

New-Item -ItemType Directory -Path (Split-Path $OutZip) -Force | Out-Null
if (Test-Path $OutZip) { Remove-Item $OutZip -Force }

# Entries use forward slashes so the zip extracts correctly on Linux hosting.
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($OutZip, 'Create')
try {
  Get-ChildItem $stage -Recurse -File -Force | ForEach-Object {
    $rel = $_.FullName.Substring($stage.Length + 1).Replace('\', '/')
    [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel, 'Optimal')
  }
} finally { $zip.Dispose() }

Remove-Item $stage -Recurse -Force
Write-Host "Created $OutZip ($([math]::Round((Get-Item $OutZip).Length / 1MB, 1)) MB)"
