# Windows x64 release builder. Omit credentials only for a local rehearsal.
[CmdletBinding(DefaultParameterSetName='Unsigned')]
param(
    [string]$OutDir,
    [string]$Version,
    [switch]$StrictOsUcrtOnly,
    [Parameter(Mandatory,ParameterSetName='Store')][ValidatePattern('^[a-fA-F0-9]{40}$')][string]$CertThumbprint,
    [Parameter(Mandatory,ParameterSetName='Pfx')][ValidateNotNullOrEmpty()][string]$PfxPath,
    [Parameter(ParameterSetName='Pfx')][SecureString]$PfxPassword,
    [Parameter(Mandatory,ParameterSetName='Store')]
    [Parameter(Mandatory,ParameterSetName='Pfx')][uri]$TimestampServer
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path (Split-Path $PSScriptRoot)
$pin = Join-Path $PSScriptRoot 'sdl3_pin.ps1'
$audit = Join-Path $PSScriptRoot 'audit_pe_crt.ps1'
$sign = Join-Path $PSScriptRoot 'sign_and_audit.ps1'

function Set-GuiSubsystem($File) {
    $pe = & $audit $File -PassThru -StrictOsUcrtOnly:$StrictOsUcrtOnly
    if ($pe.IsDll -or $pe.CertificateOffset) { throw "Expected unsigned executable at $File" }
    # Preserve Blood's CRT entry point. Change only OptionalHeader.Subsystem
    # and clear the optional checksum before signing the staged file.
    $bytes = [IO.File]::ReadAllBytes($File)
    [Array]::Clear($bytes,($pe.OptionalHeader+64),4)
    $bytes[$pe.OptionalHeader+68] = 2
    [IO.File]::WriteAllBytes($File,$bytes)
}

function Write-Bundle($Stage, $Destination, $Name, $Stamp) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zipName = "$Name.zip"
    $zipPath = Join-Path $Destination $zipName
    [string[]]$entries = foreach ($path in [IO.Directory]::GetFiles($Stage,'*',[IO.SearchOption]::AllDirectories)) {
        $path.Substring($Stage.Length+1).Replace('\','/')
    }
    [Array]::Sort($entries,[StringComparer]::Ordinal)
    $rows = [Collections.Generic.List[string]]::new()
    $zip = [IO.Compression.ZipFile]::Open($zipPath,[IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($relative in $entries) {
            $path = Join-Path $Stage $relative
            $entryName = "$Name/$relative"
            $entry = $zip.CreateEntry($entryName,[IO.Compression.CompressionLevel]::Optimal)
            $entry.LastWriteTime = $Stamp
            $entry.ExternalAttributes = 0
            $source = [IO.File]::OpenRead($path)
            try {
                $stream = $entry.Open()
                try { $source.CopyTo($stream) } finally { $stream.Dispose() }
            } finally { $source.Dispose() }
            $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
            $rows.Add("$hash  $entryName")
        }
    } finally { $zip.Dispose() }
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $rows.Add("$hash  $zipName")
    [IO.File]::WriteAllText((Join-Path $Destination 'SHA256SUMS.txt'),($rows -join "`n")+"`n")
}

if ($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess) { throw 'Use x64 Windows PowerShell' }
$manifest = [IO.File]::ReadAllText((Join-Path $root 'pkg/core/manifest.blood'))
if ($manifest -cnotmatch '(?m)^pub const ENGINE_VERSION: str = "([0-9]+\.[0-9]+\.[0-9]+)"') {
    throw 'Cannot determine ENGINE_VERSION'
}
$engineVersion = $Matches[1]
if ($Version -and $Version -cne $engineVersion) { throw "Expected ENGINE_VERSION $engineVersion" }
$name = "myaku-v$engineVersion-windows-x86_64"
if (!$OutDir) { $OutDir = Join-Path $root "dist/windows-v$engineVersion" }
$OutDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutDir)
if (Test-Path -LiteralPath $OutDir) {
    if (Get-ChildItem -LiteralPath $OutDir -Force) { throw "Choose an empty output directory: $OutDir" }
}
$epoch = if ($env:SOURCE_DATE_EPOCH) { [long]$env:SOURCE_DATE_EPOCH } else { 315532800L }
$stamp = [DateTimeOffset]::FromUnixTimeSeconds($epoch)
if ($stamp.Year -lt 1980 -or $stamp.Year -gt 2107) { throw 'SOURCE_DATE_EPOCH outside ZIP date range' }

$signing = @{}
if ($PfxPath) {
    $signing.PfxPath = (Get-Item -LiteralPath $PfxPath).FullName
    if (!$PfxPassword) { $PfxPassword = Read-Host 'PFX password' -AsSecureString }
    $signing.PfxPassword = $PfxPassword
} elseif ($CertThumbprint) { $signing.CertThumbprint = $CertThumbprint }
if ($signing.Count) { $signing.TimestampServer = $TimestampServer }
else { Write-Warning 'Unsigned rehearsal only' }

$previous = @{}
foreach ($key in 'BLOOD_TOOLCHAIN_ACTIVE','LIB','PATH','MYAKU_SDL3_CACHE','SDL3_DIR','SDL3_DLL') {
    $previous[$key] = [Environment]::GetEnvironmentVariable($key)
}
$null = [IO.Directory]::CreateDirectory($OutDir)
$scratch = [IO.Directory]::CreateDirectory((Join-Path $OutDir ".build-$([guid]::NewGuid())")).FullName
Push-Location -LiteralPath $root
try {
    $env:BLOOD_TOOLCHAIN_ACTIVE = $null
    $blood = (Get-Command blood.exe -CommandType Application).Source
    $compiler = & $blood --version
    if ($LASTEXITCODE -or "$compiler" -notmatch '^blood 0\.0\.28( |$)') { throw "Expected Blood 0.0.28, got $compiler" }
    & $pin -Verify
    & $pin -Env
    $stage = Join-Path $scratch $name
    $bin = [IO.Directory]::CreateDirectory((Join-Path $stage 'bin')).FullName
    $targets = [ordered]@{
        'myaku.exe'='apps/lab'; 'myaku-studio.exe'='apps/studio'; 'myaku-player.exe'='apps/player'
        'build_sdk.exe'='tools/build_sdk'; 'shipping_audit.exe'='tools/shipping_audit'
    }
    foreach ($target in $targets.Keys) {
        $dir = if ($targets[$target].StartsWith('apps/')) { $bin } else { $scratch }
        & $blood build --frozen --release $targets[$target] -o (Join-Path $dir $target)
        if ($LASTEXITCODE) { throw "Build failed for $target" }
    }
    Copy-Item -LiteralPath (& $pin -PrintDll) -Destination $bin
    & $pin -Verify -StagedDll "$bin/SDL3.dll"
    foreach ($gui in 'myaku-studio.exe','myaku-player.exe') { Set-GuiSubsystem (Join-Path $bin $gui) }
    $sdk = Join-Path $stage 'sdk'
    & "$scratch/build_sdk.exe" --root $root --out $sdk --version $engineVersion
    if ($LASTEXITCODE) { throw 'SDK export failed' }
    & "$scratch/shipping_audit.exe" --sdk $sdk
    if ($LASTEXITCODE) { throw 'SDK closure audit failed' }
    $notices = [IO.Directory]::CreateDirectory((Join-Path $stage 'notices')).FullName
    Copy-Item -LiteralPath 'LICENSE','THIRD_PARTY_NOTICES.md' -Destination $notices
    [IO.File]::WriteAllText("$stage/README.txt",@"
Myaku v$engineVersion for Windows 10/11 x64
Keep bin, sdk and notices together. Leave SDL3.dll beside the three programs.
Install the x64 Microsoft Visual C++ runtime if VCRUNTIME140.dll is missing.
Run bin\myaku.exe doctor, or bin\myaku.exe mcp --stdio from your project.
Prebuilt play requires no compiler. Compiling projects requires Blood 0.0.28.
"@)
    foreach ($target in 'myaku.exe','myaku-studio.exe','myaku-player.exe','SDL3.dll') {
        $policy = @{ StrictOsUcrtOnly=$StrictOsUcrtOnly }
        if ($target -ne 'SDL3.dll') {
            $policy.ExpectedSubsystem = if ($target -eq 'myaku.exe') { 'Console' } else { 'WindowsGui' }
        }
        & $sign (Join-Path $bin $target) @policy @signing
    }
    Write-Bundle $stage $scratch $name $stamp
    & "$PSScriptRoot/verify_dist.ps1" -ZipPath "$scratch/$name.zip" -StructuralOnly `
        -AllowUnsigned:(!$signing.Count) -StrictOsUcrtOnly:$StrictOsUcrtOnly
    foreach ($artifact in $name,"$name.zip",'SHA256SUMS.txt') {
        Move-Item -LiteralPath (Join-Path $scratch $artifact) -Destination $OutDir
    }
    "[Structural] Packaged $OutDir/$name.zip and detached SHA256SUMS.txt"
} finally {
    Pop-Location
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key],'Process') }
    Remove-Item -LiteralPath $scratch -Recurse -Force
}
