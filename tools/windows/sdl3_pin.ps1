# Seed the cache with the official archive or run once with -Fetch.
# -Env sets process-local link/loader paths. Copy -PrintDll beside the exe.
# For Actions, append -GitHubEnv output to GITHUB_ENV as UTF-8.
[CmdletBinding(DefaultParameterSetName='Verify')]
param(
    [switch]$Fetch,
    [Parameter(ParameterSetName='Verify')][switch]$Verify,
    [Parameter(ParameterSetName='Verify')][string]$StagedDll,
    [Parameter(ParameterSetName='Lib')][switch]$PrintLibDir,
    [Parameter(ParameterSetName='Dll')][switch]$PrintDll,
    [Parameter(ParameterSetName='Env')][switch]$Env,
    [Parameter(ParameterSetName='GitHub')][switch]$GitHubEnv
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$version = '3.4.22'
$archive = "SDL3-devel-$version-VC.zip"
$digest = '8e2abf2c6a0d91593b1cc9af6da5368f916da7fc8defae1bb1921247ba30954b'
$pins = @{
    'SDL3.dll' = '6cffcf8abea2d0368ac7685e1e9bdf02a4f8d02bc33f623801f5898de70c9aa1'
    'SDL3.lib' = '80695134c2b3b93d0719cfc4b7bcdc700677e76066d53d5fe1c9922f393751bd'
}
if (($env:SDL3_VERSION -and $env:SDL3_VERSION -ne $version) -or
    ($env:SDL3_SHA256 -and $env:SDL3_SHA256 -ne $digest)) { throw 'Workflow SDL3 pin mismatch' }
$cache = $env:MYAKU_SDL3_CACHE
if (!$cache) { $cache = Join-Path $env:LOCALAPPDATA "myaku\sdl3-$version" }
$cache = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($cache)
$root = Split-Path (Split-Path $PSScriptRoot)
if ($cache -notmatch '^[A-Za-z]:\\[^;\r\n:]+$' -or
    "$cache\".StartsWith("$root\",[StringComparison]::OrdinalIgnoreCase)) { throw "Invalid private cache $cache" }
$zip = Join-Path $cache $archive
$lib = Join-Path $cache 'lib\x64'
$dll = Join-Path $lib 'SDL3.dll'

function Assert-PlainPath($Path) {
    if ($Path -ne [IO.Path]::GetPathRoot($Path)) { Assert-PlainPath ([IO.Path]::GetDirectoryName($Path)) }
    if ((Test-Path -LiteralPath $Path) -and
        ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Refusing reparse point $Path"
    }
}
function Assert-Digest($Path, $Expected) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "SHA-256 mismatch for $Path"
    }
}
function Assert-Amd64Library($Path) {
    # COFF archives have linker indexes followed by full and short import objects.
    $bytes = [IO.File]::ReadAllBytes($Path)
    $ascii = [Text.Encoding]::ASCII
    if ($ascii.GetString($bytes,0,8) -cne "!<arch>`n") { throw "Invalid COFF archive $Path" }
    $objects = 0
    for ($pos=8; $pos -lt $bytes.Length; $pos+=60+$size+($size%2)) {
        $size = [int]$ascii.GetString($bytes,$pos+48,10)
        if ($ascii.GetString($bytes,$pos,16).Trim() -eq '/') { continue }
        $start = $pos+60
        if ([BitConverter]::ToUInt16($bytes,$start) -eq 0) { $start += 6 }
        if ([BitConverter]::ToUInt16($bytes,$start) -ne 0x8664) { throw "Non-AMD64 import in $Path" }
        $objects++
    }
    if (!$objects) { throw "Empty import library $Path" }
}

Assert-PlainPath $zip
foreach ($name in $pins.Keys) { Assert-PlainPath "$lib\$name" }
if (![IO.File]::Exists($zip)) {
    if (!$Fetch) { throw "Missing $zip. Seed the cache or explicitly pass -Fetch." }
    $null = [IO.Directory]::CreateDirectory($cache)
    $tmp = "$zip.$([guid]::NewGuid())"
    try {
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/libsdl-org/SDL/releases/download/release-$version/$archive" -OutFile $tmp
        Assert-Digest $tmp $digest
        [IO.File]::Move($tmp,$zip)
    } finally {
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    }
}
Assert-Digest $zip $digest
Add-Type -AssemblyName System.IO.Compression.FileSystem
$null = [IO.Directory]::CreateDirectory($lib)
$reader = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    foreach ($name in $pins.Keys) {
        $file = Join-Path $lib $name
        if (![IO.File]::Exists($file)) {
            $entry = $reader.GetEntry("SDL3-$version/lib/x64/$name")
            if (!$entry) { throw "Missing x64 $name in $zip" }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$file,$false)
        }
        Assert-Digest $file $pins[$name]
    }
} finally {
    $reader.Dispose()
}
Assert-Amd64Library "$lib\SDL3.lib"
if ($PSBoundParameters.ContainsKey('StagedDll')) {
    $staged = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($StagedDll)
    Assert-PlainPath $staged
    if (![IO.File]::Exists($staged)) { throw "Missing staged SDL3.dll at $staged" }
    Assert-Digest $staged $pins['SDL3.dll']
    "[Structural] Verified staged x64 SDL3.dll at $staged"
}
$pe = [IO.File]::ReadAllBytes($dll)
$offset = [BitConverter]::ToInt32($pe,60)
if ([BitConverter]::ToUInt16($pe,0) -ne 0x5a4d -or [BitConverter]::ToUInt32($pe,$offset) -ne 0x4550 -or
    [BitConverter]::ToUInt16($pe,$offset+4) -ne 0x8664) { throw "Expected AMD64 PE $dll" }

if ($PrintLibDir) { return $lib }
if ($PrintDll) { return $dll }
if ($Env -or $GitHubEnv) {
    $values = [ordered]@{MYAKU_SDL3_CACHE=$cache; SDL3_DIR=$cache; SDL3_DLL=$dll}
    foreach ($key in 'LIB','PATH') {
        $old = [Environment]::GetEnvironmentVariable($key)
        $values[$key] = (@($lib) + @($old -split ';' | Where-Object { $_ -and $_ -ne $lib })) -join ';'
    }
    foreach ($key in $values.Keys) {
        if ($GitHubEnv) {
            if ($values[$key] -match '[\r\n]') { throw "Invalid $key for GITHUB_ENV" }
            "$key=$($values[$key])"
        } else {
            [Environment]::SetEnvironmentVariable($key,$values[$key],'Process')
        }
    }
} else {
    "[Structural] SDL $version AMD64 SHA-256 $digest, $dll"
}
