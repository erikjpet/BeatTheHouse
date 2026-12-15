# Godot’s headless CLI cannot fetch export templates.

param(
    [string]$Version = "4.6-stable",
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$toolRoot = Join-Path $root ".tools"
New-Item -ItemType Directory -Force -Path $toolRoot | Out-Null

# Godot’s template folder uses 4.6.stable for the 4.6-stable tag.
$verDir = $Version -replace "-", "."
$templatesRoot = Join-Path $env:APPDATA "Godot/export_templates"
$targetDir = Join-Path $templatesRoot $verDir
$marker = Join-Path $targetDir "web_release.zip"

if ((Test-Path $marker) -and -not $Force) {
    Write-Host "Export templates already installed at: $targetDir"
    Write-Host "(use -Force to reinstall)"
    return
}

$archive = Join-Path $toolRoot "export_templates_$Version.zip"
$extractDir = Join-Path $toolRoot "export_templates_$Version"
$downloadUrl = "https://github.com/godotengine/godot/releases/download/$Version/Godot_v${Version}_export_templates.tpz"

if ($Force -and (Test-Path $archive)) { Remove-Item $archive -Force }
if (-not (Test-Path $archive)) {
    Write-Host "Downloading export templates for $Version (large, ~700 MB)..."
    Invoke-WebRequest -Uri $downloadUrl -OutFile $archive
}

if (Test-Path $extractDir) { Remove-Item $extractDir -Recurse -Force }
Write-Host "Extracting..."
# Expand-Archive requires the .zip suffix, even for a .tpz payload.
Expand-Archive -LiteralPath $archive -DestinationPath $extractDir -Force

$inner = Join-Path $extractDir "templates"
if (-not (Test-Path $inner)) {
    throw "Unexpected archive layout: a 'templates' folder was not found in $extractDir."
}

New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
Copy-Item -Path (Join-Path $inner "*") -Destination $targetDir -Recurse -Force

if (-not (Test-Path $marker)) {
    throw "Install finished but web_release.zip is missing in $targetDir."
}

Write-Host ""
Write-Host "Export templates installed at: $targetDir" -ForegroundColor Green
Write-Host "You can now run: .\tools\export_itch.ps1"
