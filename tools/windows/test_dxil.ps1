# Check a staged cook against the actual Blood draw package at HEAD.
# Keep the test fixture, package database and cooked files out of the checkout.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$OutDir)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$out = (Get-Item -LiteralPath $OutDir).FullName
$scratch = Join-Path ([IO.Path]::GetTempPath()) "myaku-dxil-$([guid]::NewGuid())"
$null = [IO.Directory]::CreateDirectory($scratch)
try {
    & git -C $root archive --format=tar "--output=$scratch\source.tar" HEAD '*.blood' package.lock
    if ($LASTEXITCODE) { throw 'Cannot snapshot Blood sources' }
    & tar.exe -xf "$scratch\source.tar" -C $scratch
    if ($LASTEXITCODE) { throw 'Cannot extract Blood sources' }
    Copy-Item -LiteralPath "$PSScriptRoot\dxil_tests.blood" -Destination "$scratch\pkg\draw\dxil_tests.blood"
    $dest = [IO.Directory]::CreateDirectory("$scratch\shaders\cooked").FullName
    foreach ($file in 'dxil_manifest.json','studio_dxil_manifest.json') {
        Copy-Item -LiteralPath "$out\$file" -Destination $dest
    }
    $blobs = @(Get-ChildItem -LiteralPath $out -File -Filter '*.dxil')
    if ($blobs.Count -ne 98) { throw "Expected 98 blobs in $out" }
    foreach ($file in $blobs) { Copy-Item -LiteralPath $file.FullName -Destination $dest }
    Push-Location -LiteralPath $scratch
    try {
        & blood.exe test --frozen --offline pkg/draw/dxil_tests.blood
        if ($LASTEXITCODE) { throw 'Blood rejected the staged DXIL cook' }
    } finally {
        Pop-Location
    }
} finally {
    Remove-Item -LiteralPath $scratch -Recurse -Force
}
