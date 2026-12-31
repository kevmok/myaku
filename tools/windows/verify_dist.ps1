# Verify a trusted detached manifest before opening the archive or executing code.
[CmdletBinding()]
param(
    [Parameter(Mandatory,Position=0)][string]$ZipPath,
    [string]$SumsPath,
    [switch]$RequireSigned,
    [switch]$AllowUnsigned,
    [switch]$StrictOsUcrtOnly,
    [switch]$StructuralOnly,
    [switch]$RunNegativeControls
)
$ErrorActionPreference = 'Stop'
if ($RequireSigned -and $AllowUnsigned) { throw 'Conflicting signing policies' }
if ($StructuralOnly -and $RunNegativeControls) { throw 'Negative controls require Windows execution' }
$zipFile = Get-Item -LiteralPath $ZipPath
if ($zipFile.Name -cnotmatch '^myaku-v([0-9]+\.[0-9]+\.[0-9]+)-windows-x86_64\.zip$') {
    throw 'Expected myaku-vX.Y.Z-windows-x86_64.zip'
}
$version = $Matches[1]
$name = $zipFile.BaseName
if (!$SumsPath) { $SumsPath = Join-Path $zipFile.DirectoryName 'SHA256SUMS.txt' }
$sign = Join-Path $PSScriptRoot 'sign_and_audit.ps1'
$audit = Join-Path $PSScriptRoot 'audit_pe_crt.ps1'
$payload = @('myaku.exe','myaku-studio.exe','myaku-player.exe','SDL3.dll')
$required = @('README.txt','notices/LICENSE','notices/THIRD_PARTY_NOTICES.md','sdk/sdk-manifest.json',
    'sdk/sdk.lock','sdk/LICENSE','sdk/THIRD_PARTY_NOTICES.md','sdk/shaders/cooked/manifest.json')
foreach ($file in $payload) { $required += "bin/$file" }

function Assert-Digest($File, $Expected) {
    if ((Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -ne $Expected) {
        throw "SHA-256 mismatch for $File"
    }
}

function Expand-VerifiedBundle($Zip, $Destination, $Digests) {
    Assert-Digest $Zip $Digests[$zipFile.Name]
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $reader = [IO.Compression.ZipFile]::OpenRead($Zip)
    $seen = @{}
    $total = 0L
    try {
        foreach ($entry in $reader.Entries) {
            $key = $entry.FullName
            if (!$key.StartsWith("$name/",[StringComparison]::Ordinal) -or !$Digests.ContainsKey($key) -or
                $seen.ContainsKey($key)) { throw "Unexpected or duplicate ZIP entry $key" }
            $rel = $key.Substring($name.Length+1)
            # Exact ASCII components exclude traversal, drive names, streams, UNC,
            # trailing dots and Windows device aliases. Extract regular files only.
            foreach ($part in $rel.Split('/')) {
                if ($part -cnotmatch '\A[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*\z' -or
                    $part -match '^(con|prn|aux|nul|com[0-9]|lpt[0-9])(\.|$)') { throw "Unsafe ZIP path $key" }
            }
            if ($rel -cnotin $required -and
                (!$rel.StartsWith('sdk/',[StringComparison]::Ordinal) -or $rel -match '\.(exe|dll)$')) {
                throw "Unexpected payload $rel"
            }
            $total += $entry.Length
            if ($total -gt 2GB -or $seen.Count -gt 16400) { throw 'Oversized distribution' }
            $dest = Join-Path $Destination $key
            $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$dest,$false)
            Assert-Digest $dest $Digests[$key]
            $seen[$key] = $true
        }
    } finally { $reader.Dispose() }
    if ($seen.Count+1 -ne $Digests.Count) { throw 'Detached manifest has missing or extra entries' }
    foreach ($rel in $required) {
        if (!$seen.ContainsKey("$name/$rel")) { throw "Missing $rel" }
    }
    $sdk = [IO.File]::ReadAllText("$Destination/$name/sdk/sdk-manifest.json") | ConvertFrom-Json
    if ($sdk.engine_version -cne $version -or $sdk.host_target -cne 'windows-x86_64' -or
        $sdk.compiler_version -cne '0.0.28' -or !$sdk.files.Count) { throw 'Unexpected SDK identity' }
    $indexed = @{}
    foreach ($row in $sdk.files) {
        $key = "$name/sdk/$($row.path)"
        if ($indexed.ContainsKey($key) -or $row.path -eq 'sdk-manifest.json' -or
            !$seen.ContainsKey($key) -or $Digests[$key] -ne $row.sha256) { throw "Invalid SDK entry $key" }
        $indexed[$key] = $true
    }
    foreach ($key in $seen.Keys) {
        if ($key.StartsWith("$name/sdk/",[StringComparison]::Ordinal) -and
            $key -cne "$name/sdk/sdk-manifest.json" -and !$indexed.ContainsKey($key)) {
            throw "Unindexed SDK file $key"
        }
    }
    "[Structural] Archive and $($seen.Count) payload SHA-256 digests verified, SDK $($sdk.sdk_id)"
}

function Assert-PinnedSdl($Pe) {
    # The pinned VC DLL is aligned and originally has no checksum or signature.
    # Undo only the three signing additions in memory to recover the exact pin.
    $bytes = [IO.File]::ReadAllBytes($Pe.Path)
    $length = $bytes.Length
    if ($Pe.CertificateOffset) {
        $length = $Pe.CertificateOffset
        if ($length+$Pe.CertificateSize -ne $bytes.Length) { throw 'Unexpected data after SDL signature' }
        [Array]::Clear($bytes,($Pe.OptionalHeader+64),4)
        [Array]::Clear($bytes,($Pe.OptionalHeader+144),8)
    }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = [BitConverter]::ToString($sha.ComputeHash($bytes,0,$length)).Replace('-','') }
    finally { $sha.Dispose() }
    if ($hash -ne '6cffcf8abea2d0368ac7685e1e9bdf02a4f8d02bc33f623801f5898de70c9aa1') {
        throw 'SDL3.dll does not match the pinned 3.4.22 x64 image'
    }
}

function Invoke-Probe($Exe, $Arguments, $Requests='', [int]$ExpectedExit=0) {
    $info = [Diagnostics.ProcessStartInfo]::new($Exe,$Arguments)
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $cwd
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $info.RedirectStandardOutput = $info.RedirectStandardError = $true
    $info.EnvironmentVariables.Clear()
    foreach ($key in 'SystemRoot','WINDIR','USERPROFILE','LOCALAPPDATA','APPDATA','ProgramData','COMSPEC') {
        $info.EnvironmentVariables[$key] = [Environment]::GetEnvironmentVariable($key)
    }
    $info.EnvironmentVariables['TEMP'] = $scratch
    $info.EnvironmentVariables['TMP'] = $scratch
    $info.EnvironmentVariables['PATH'] = "$env:SystemRoot\System32;$env:SystemRoot"
    $child = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $child.StandardOutput.ReadToEndAsync()
        $stderr = $child.StandardError.ReadToEndAsync()
        if ($Requests) {
            $data = [Text.Encoding]::UTF8.GetBytes($Requests)
            $child.StandardInput.BaseStream.Write($data,0,$data.Length)
        }
        $child.StandardInput.Close()
        if (!$child.WaitForExit(60000)) { $child.Kill(); $child.WaitForExit(); throw "Timeout: $Exe $Arguments" }
        if ($child.ExitCode -ne $ExpectedExit) {
            throw "$Exe $Arguments exited $($child.ExitCode), expected $ExpectedExit. $($stderr.Result) $($stdout.Result)"
        }
        $stdout.Result.Trim()
    } finally { $child.Dispose() }
}

function Test-InstalledPrograms {
    foreach ($dir in "$env:SystemRoot\System32",$env:SystemRoot,$bin,$cwd) {
        if ([IO.File]::Exists("$dir/blood.exe")) { throw "Found blood.exe in $dir" }
    }
    if ((Invoke-Probe $cli '--version') -cne "myaku $version") { throw 'CLI version mismatch' }
    foreach ($exe in $cli,"$bin/myaku-player.exe") {
        if ((Invoke-Probe $exe '--backend-version') -cne '3004022') { throw "Wrong SDL version from $exe" }
    }
    '[Observed] CLI version and CLI/player SDL 3004022 without Blood on PATH'
    $doctor = Invoke-Probe $cli 'doctor'
    if (!$doctor.Contains("myaku doctor (v$version)") -or !$doctor.Contains('READY') -or
        !$doctor.Contains('Blood toolchain: not on PATH')) { throw "Unexpected doctor result: $doctor" }
    '[Observed] doctor READY with no compiler'
    $requests = @(
        '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"myaku-verify","version":"1"}}}'
        '{"jsonrpc":"2.0","method":"notifications/initialized"}'
        '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
    )
    $output = Invoke-Probe $cli 'mcp --stdio' (($requests -join "`n")+"`n")
    $lines = @($output -split '\r?\n')
    if ($lines.Count -ne 2) { throw "Expected two MCP replies, got $output" }
    $hello = $lines[0] | ConvertFrom-Json
    $list = $lines[1] | ConvertFrom-Json
    if ($hello.jsonrpc -ne '2.0' -or $hello.id -ne 1 -or $hello.error -or
        $hello.result.serverInfo.name -cne 'myaku' -or $hello.result.serverInfo.version -cne $version -or
        !$hello.result.protocolVersion -or $list.jsonrpc -ne '2.0' -or $list.id -ne 2 -or $list.error -or
        (($list.result.tools.name | Sort-Object) -join ',') -cne 'describe,execute,search') {
        throw "Invalid MCP replies: $output"
    }
    '[Observed] MCP stdio initialize and tools/list (describe, execute, search)'
}

function Test-NegativeControls {
    $copy = Join-Path $scratch 'test.exe'
    [IO.File]::Copy($cli,$copy)
    & $sign $copy -SelfSignedTestCert -ExpectedSubsystem Console
    $bytes = [IO.File]::ReadAllBytes($copy)
    $bytes[32] = $bytes[32] -bxor 1 # Hashed DOS stub, outside parsed PE fields.
    [IO.File]::WriteAllBytes($copy,$bytes)
    try { & $sign $copy -Verify; throw 'Accepted tampered test executable' }
    catch { if ($_.Exception.Message -notlike 'Authenticode rejected * (HashMismatch)') { throw } }
    '[Causal] Signed copy rejected with Authenticode HashMismatch after one byte changed'

    $stream = [IO.File]::Open($archive,'Open',[IO.FileAccess]::ReadWrite)
    try {
        $value = $stream.ReadByte()
        $stream.Position = 0
        $stream.WriteByte($value -bxor 1)
    } finally { $stream.Dispose() }
    try { Assert-Digest $archive $digests[$zipFile.Name]; throw 'Accepted tampered ZIP' }
    catch { if ($_.Exception.Message -notlike 'SHA-256 mismatch for *') { throw } }
    '[Causal] Detached SHA-256 rejected one changed archive byte'

    # Suppress loader dialogs in the child, restoring the parent error mode immediately.
    if (!('Myaku.Loader' -as [type])) {
        Add-Type -Namespace Myaku -Name Loader -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern uint SetErrorMode(uint mode);
'@
    }
    [IO.File]::Delete("$bin/SDL3.dll")
    $old = [Myaku.Loader]::SetErrorMode(0x8003)
    try { $null = Invoke-Probe $cli '--backend-version' '' -1073741515 }
    finally { $null = [Myaku.Loader]::SetErrorMode($old) }
    '[Causal] Missing SDL3.dll produced STATUS_DLL_NOT_FOUND (0xc0000135)'
}

$digests = [Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
foreach ($line in Get-Content -LiteralPath $SumsPath -Encoding UTF8) {
    if ($line -cnotmatch '^([0-9A-Fa-f]{64})  ([A-Za-z0-9_./-]+)$') { throw 'Malformed SHA256SUMS.txt' }
    $digests.Add($Matches[2],$Matches[1])
}
if (!$digests.ContainsKey($zipFile.Name)) { throw 'Missing ZIP digest' }
$scratch = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) "myaku-$([guid]::NewGuid())")).FullName
try {
    $archive = Join-Path $scratch $zipFile.Name
    [IO.File]::Copy($zipFile.FullName,$archive)
    Expand-VerifiedBundle $archive $scratch $digests
    $bin = Join-Path $scratch "$name/bin"
    foreach ($file in $payload) {
        $path = Join-Path $bin $file
        $pe = & $audit $path -PassThru -StrictOsUcrtOnly:$StrictOsUcrtOnly -RequireEmbeddedSignature:(!$AllowUnsigned)
        if ($pe.IsDll -ne ($file -eq 'SDL3.dll')) { throw "Wrong PE image type for $file" }
        $policy = @{ StrictOsUcrtOnly=$StrictOsUcrtOnly; RequireSigned=(!$AllowUnsigned -or $pe.CertificateOffset) }
        if ($pe.IsDll) { Assert-PinnedSdl $pe }
        else {
            if ($pe.Imports -notcontains 'SDL3.dll') { throw "Missing SDL import for $file" }
            $policy.ExpectedSubsystem = if ($file -eq 'myaku.exe') { 'Console' } else { 'WindowsGui' }
        }
        & $sign $path @policy
    }
    if (!$StructuralOnly) {
        if ($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess) { throw 'Native probes need Windows x64' }
        $cwd = [IO.Directory]::CreateDirectory((Join-Path $scratch 'empty')).FullName
        $cli = Join-Path $bin 'myaku.exe'
        Test-InstalledPrograms
        if ($RunNegativeControls) { Test-NegativeControls }
    }
} finally { Remove-Item -LiteralPath $scratch -Recurse -Force }
