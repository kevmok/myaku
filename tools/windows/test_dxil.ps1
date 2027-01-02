# Check a staged cook against the working tree or a specified Git revision.
# Keep the test fixture, package database and cooked files out of the checkout.
[CmdletBinding(DefaultParameterSetName = 'WorkingTree')]
param(
    [Parameter(Mandatory, Position = 0)][Alias('DxilDir')][string]$OutDir,
    [Parameter(ParameterSetName = 'WorkingTree')][switch]$WorkingTree,
    [Parameter(Mandatory, ParameterSetName = 'Revision')][ValidateNotNullOrEmpty()][string]$Ref
)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$out = (Get-Item -LiteralPath $OutDir).FullName
$scratch = Join-Path ([IO.Path]::GetTempPath()) "myaku-dxil-$([guid]::NewGuid())"
$null = [IO.Directory]::CreateDirectory($scratch)
try {
    if ($PSCmdlet.ParameterSetName -eq 'Revision') {
        $tree = & git -C $root rev-parse --verify --end-of-options "$Ref^{tree}"
        if ($LASTEXITCODE) { throw "Cannot resolve $Ref" }
        $archive = Join-Path $scratch 'source.tar'
        & git -C $root archive --format=tar "--output=$archive" $tree -- '*.blood' package.lock
        if ($LASTEXITCODE) { throw 'Cannot snapshot Blood sources' }
        & tar.exe -xf $archive -C $scratch
        if ($LASTEXITCODE) { throw 'Cannot extract Blood sources' }
    } else {
        $paths = & git -C $root -c core.quotePath=false ls-files -- '*.blood' package.lock
        if ($LASTEXITCODE) { throw 'Cannot list tracked Blood sources' }
        foreach ($path in $paths) {
            $source = Join-Path $root $path
            if (!(Test-Path -LiteralPath $source -PathType Leaf)) { continue }
            $target = Join-Path $scratch $path
            $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
            [IO.File]::Copy($source, $target)
        }
    }
    Copy-Item -LiteralPath "$scratch\tools\windows\dxil_tests.blood" -Destination "$scratch\pkg\draw\dxil_tests.blood"
    $dest = [IO.Directory]::CreateDirectory((Join-Path $scratch 'shaders/cooked')).FullName
    foreach ($file in 'dxil_manifest.json','studio_dxil_manifest.json') {
        Copy-Item -LiteralPath "$out\$file" -Destination $dest
    }
    $blobs = @(Get-ChildItem -LiteralPath $out -File -Filter '*.dxil')
    if ($blobs.Count -ne 101) { throw "Expected 101 blobs in $out" }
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
