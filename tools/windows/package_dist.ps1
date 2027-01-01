# Windows x64 release builder. Omit credentials only for a local rehearsal.
[CmdletBinding(DefaultParameterSetName='Unsigned')]
param(
    [string]$OutDir,
    [string]$Version,
    [string]$DxilDir,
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

function Write-ShippingPack($BinDir, $SdkDir, $WorkDir) {
    # Use the reviewed shipping inventory as the packer's entire working tree.
    # Its flat index selects 81 DXIL stages from the verified 94-row main cook.
    foreach ($entry in Get-Content -LiteralPath "$root/tests/isolation/generic.assets.allow") {
        $relative = $entry -creplace '\.metal$', '.dxil'
        $source = if ($relative.StartsWith('shaders/')) { $SdkDir } else { $root }
        $file = Join-Path $WorkDir $relative
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
        [IO.File]::Copy((Join-Path $source $relative),$file)
    }
    Push-Location -LiteralPath $WorkDir
    try {
        & "$BinDir/myaku.exe" asset pack "$BinDir/game.mpak"
        if ($LASTEXITCODE) { throw 'DXIL asset packing failed' }
        & "$BinDir/myaku.exe" asset verify "$BinDir/game.mpak" --shipping
        if ($LASTEXITCODE) { throw 'Shipping asset verification failed' }
        # The generic player looks for assets.mpak when double-clicked.
        [IO.File]::Copy("$BinDir/game.mpak","$BinDir/assets.mpak")
    } finally { Pop-Location }
}

function Write-WebPayload($Share) {
    $runtime = [IO.Directory]::CreateDirectory("$Share/web").FullName
    foreach ($file in 'index.html','myaku_web.mjs','host.mjs','canvas2d.mjs','input2d.mjs',
                      'audio_web.mjs','audio_worklet.js','storage_web.mjs','renderer3d_webgpu.mjs') {
        [IO.File]::Copy("$root/web/$file","$runtime/$file")
    }
    $webSdk = [IO.File]::ReadAllText("$root/tools/web_sdk.json") | ConvertFrom-Json
    foreach ($pkg in $webSdk.dirs) {
        $dest = [IO.Directory]::CreateDirectory("$Share/web_sdk/pkg/$pkg").FullName
        foreach ($src in Get-ChildItem -LiteralPath "$root/pkg/$pkg" -Filter '*.blood' -File) {
            if ($src.Name -like '*_tests.blood') { continue }
            if ($src.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked web source $src" }
            [IO.File]::Copy($src.FullName,(Join-Path $dest $src.Name))
        }
    }
    $lockRaw = ([IO.File]::ReadAllText("$root/package.lock")).Replace("`r`n","`n")
    $blocks = @{}
    foreach ($m in [regex]::Matches($lockRaw, '(?m)^([ \t]*LockedDep\s*\{[\s\S]*?^\s*\})')) {
        $blk = $m.Groups[1].Value
        $nm = [regex]::Match($blk, 'name:\s*"([^"]+)"')
        if ($nm.Success -and ($webSdk.blood -contains $nm.Groups[1].Value)) {
            $depName = $nm.Groups[1].Value
            if ($blocks.ContainsKey($depName)) { throw "Duplicate LockedDep $depName in package.lock" }
            $blocks[$depName] = $blk
        }
    }
    $ordered = foreach ($depName in $webSdk.blood) {
        if (-not $blocks.ContainsKey($depName)) { throw "Missing web Blood dep $depName in package.lock" }
        $blocks[$depName]
    }
    $lockText = "Lock {`n  deps: [`n" + ($ordered -join "`n") + "`n  ]`n}`n"
    [IO.File]::WriteAllBytes("$Share/web_sdk/package.lock", [Text.UTF8Encoding]::new($false).GetBytes($lockText))
    & $blood run --frozen tools/material_cook -- --cook-web3d-shipping "$Share/web_shaders"
    if ($LASTEXITCODE) { throw 'Web3D shader cook failed' }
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

if ($DxilDir) { $DxilDir = (Get-Item -LiteralPath $DxilDir).FullName }
$publisher = $CertThumbprint
$signing = @{}
if ($PfxPath) {
    $signing.PfxPath = (Get-Item -LiteralPath $PfxPath).FullName
    if (!$PfxPassword) { $PfxPassword = Read-Host 'PFX password' -AsSecureString }
    $signing.PfxPassword = $PfxPassword
    $cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($signing.PfxPath,$PfxPassword)
    try { $publisher = $cert.Thumbprint } finally { $cert.Dispose() }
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
    if (!$DxilDir) {
        $DxilDir = Join-Path $scratch 'dxil'
        & "$PSScriptRoot/cook_dxil.ps1" -OutDir $DxilDir -SelfTest
    }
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
    $lib = [IO.Directory]::CreateDirectory("$stage/lib").FullName
    Copy-Item -LiteralPath (Join-Path (& $pin -PrintLibDir) 'SDL3.lib') -Destination $lib
    $fonts = [IO.Directory]::CreateDirectory("$stage/starter/assets/fonts").FullName
    Copy-Item -LiteralPath 'assets/fonts/JetBrainsMono-Regular.ttf','assets/fonts/OFL.txt' -Destination $fonts
    foreach ($gui in 'myaku-studio.exe','myaku-player.exe') { Set-GuiSubsystem (Join-Path $bin $gui) }
    $sdk = Join-Path $stage 'sdk'
    & "$scratch/build_sdk.exe" --root $root --out $sdk --version $engineVersion --target windows-x86_64 --dxil-dir $DxilDir
    if ($LASTEXITCODE) { throw 'SDK export failed' }
    & "$scratch/shipping_audit.exe" --sdk $sdk
    if ($LASTEXITCODE) { throw 'SDK closure audit failed' }
    Write-WebPayload "$stage/share/myaku"
    Write-ShippingPack $bin $sdk (Join-Path $scratch 'pack')
    $notices = [IO.Directory]::CreateDirectory((Join-Path $stage 'notices')).FullName
    Copy-Item -LiteralPath 'LICENSE','THIRD_PARTY_NOTICES.md' -Destination $notices
    [IO.File]::WriteAllText("$stage/README.txt",@"
Myaku v$engineVersion for Windows 10/11 x64
Keep bin, lib, sdk, share, starter and notices together. Leave SDL3.dll beside the three programs.
Run bin\myaku-player.exe --strict-pak --pak bin\game.mpak to play the shipping sandbox.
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
        -ExpectedPublisher $publisher -AllowUnsigned:(!$signing.Count) -StrictOsUcrtOnly:$StrictOsUcrtOnly
    foreach ($artifact in $name,"$name.zip",'SHA256SUMS.txt') {
        Move-Item -LiteralPath (Join-Path $scratch $artifact) -Destination $OutDir
    }
    "[Structural] Packaged $OutDir/$name.zip and detached SHA256SUMS.txt"
} finally {
    Pop-Location
    foreach ($key in $previous.Keys) { [Environment]::SetEnvironmentVariable($key,$previous[$key],'Process') }
    Remove-Item -LiteralPath $scratch -Recurse -Force
}
