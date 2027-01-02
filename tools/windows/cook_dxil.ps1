# Offline. Put matching dxc.exe, dxil.dll and dxv.exe together on PATH or pass -DxcDir.
# Example: .\tools\windows\cook_dxil.ps1 -OutDir "$env:TEMP\dxil" -SelfTest
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutDir,
    [string]$DxcDir,
    [switch]$SelfTest
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Split-Path (Split-Path $PSScriptRoot)
$src = Join-Path $root 'shaders/src'
if (!$DxcDir) {
    $dxcCandidates = @(Get-Command dxc.exe -CommandType Application | ForEach-Object { Split-Path $_.Source })
    $DxcDir = @($dxcCandidates | Where-Object {
        (Test-Path -LiteralPath "$_\dxv.exe") -and (Test-Path -LiteralPath "$_\dxil.dll")
    }) | Select-Object -First 1
    if (!$DxcDir -and $dxcCandidates.Count -gt 0) { $DxcDir = $dxcCandidates[0] }
}
$dxc = (Get-Item -LiteralPath "$DxcDir\dxc.exe").FullName
$dxv = (Get-Item -LiteralPath "$DxcDir\dxv.exe").FullName
$null = Get-Item -LiteralPath "$DxcDir\dxil.dll"
$OutDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutDir)

function Get-Fnv1a64([byte[]]$Bytes) {
    # Multiply two 32-bit limbs by 2^40 + 435. Avoid PS floating-point
    # promotion on UInt64 overflow. All intermediates fit in Int64.
    $hi = 3421674724L
    $lo = 2216829733L
    foreach ($b in $Bytes) {
        $lo = $lo -bxor $b
        $product = $lo * 435
        $hi = ($hi * 435 + ($lo -shl 8) + ($product -shr 32)) -band 4294967295L
        $lo = $product -band 4294967295L
    }
    '{0:x8}{1:x8}' -f $hi,$lo
}
if ((Get-Fnv1a64 ([Text.Encoding]::ASCII.GetBytes('hello'))) -cne 'a430d84680aabd0b') {
    throw 'FNV-1a known-answer test failed'
}

function Invoke-Compile($Row, $Source, $Blob) {
    $profile = if ($Row.stage -eq 'vertex') { 'vs_6_0' } else { 'ps_6_0' }
    $log = & $dxc -T $profile -E $Row.entrypoint -I $src -Fo $Blob $Source
    if ($LASTEXITCODE) { throw "DXC failed for $Source $log" }
    $log = & $dxv $Blob
    if ($LASTEXITCODE) { throw "dxv rejected $Blob $log" }
}

function Get-ShaderReflection($Blob) {
    $dump = & $dxc -dumpbin $Blob
    if ($LASTEXITCODE) { throw "DXC reflection failed for $Blob" }
    $dump
}

function Get-ReflectedBindings($Blob, $Dump) {
    $start = [array]::IndexOf($dump, '; Resource Bindings:')
    if ($start -lt 0 -or $dump[$start+2] -notmatch 'HLSL Bind\s+Count') {
        throw "Missing resource table in $Blob"
    }
    for ($i = $start+4; $i -lt $dump.Count; $i++) {
        if ($dump[$i] -match '^;\s*$') { return }
        $fields = $dump[$i].Trim() -split '\s+'
        if ($fields.Length -ne 8 -or $fields[7] -ne '1') { throw "Unexpected binding $($dump[$i])" }
        $slot = $fields[6]
        if (!$slot.Contains(',')) { $slot += ',space0' }
        $kind = $fields[2]
        if ($fields[3] -eq 'struct' -and $fields[4] -eq 'r/o') { $kind = 'storage' }
        "$kind $slot"
    }
    throw "Truncated resource table in $Blob"
}

function Assert-Bindings($Row, [string[]]$Actual) {
    # SDL GPU reserves separate uniform spaces. Storage follows sampled SRVs.
    $space = if ($Row.stage -eq 'vertex') { 0 } else { 2 }
    $expected = @(
        for ($i=0; $i -lt $Row.num_uniform_buffers; $i++) { "cbuffer cb$i,space$($space+1)" }
        for ($i=0; $i -lt $Row.num_samplers; $i++) {
            "sampler s$i,space$space"
            "texture t$i,space$space"
        }
        for ($i=0; $i -lt $Row.num_storage_buffers; $i++) {
            "storage t$($Row.num_samplers+$i),space$space"
        }
    )
    if ((($expected | Sort-Object) -join '/') -cne (($Actual | Sort-Object) -join '/')) {
        throw "SDL binding mismatch for $($Row.id) expected [$expected] got [$Actual]"
    }
}

function Assert-RasterLinkage($Row, $Dump) {
    if ($Row.stage -eq 'vertex') { return }
    # The vertex shaders put SV_Position in register 0. A pixel shader with
    # varyings that omits that input shifts their registers and fails at link.
    $start = [array]::IndexOf($Dump, '; Input signature:')
    if ($start -lt 0 -or $Dump[$start+2] -notmatch 'Name\s+Index\s+Mask\s+Register') {
        throw "Missing input signature for $($Row.id)"
    }
    $position = $varyings = $false
    for ($i = $start+4; $i -lt $Dump.Count; $i++) {
        if ($Dump[$i] -match '^;\s*$') {
            if ($varyings -and !$position) { throw "D3D12 register mismatch for $($Row.id), SV_Position must come first" }
            return
        }
        $fields = $Dump[$i].Trim(';',' ') -split '\s+'
        if ($fields[0] -eq 'SV_Position') { $position = $fields[3] -eq '0' }
        elseif ($fields[0] -notlike 'SV_*' -and $fields[0] -ne 'no') { $varyings = $true }
    }
    throw "Truncated input signature for $($Row.id)"
}

function Test-NegativeControls($Row, $Pixel, $Stage) {
    $bytes = [IO.File]::ReadAllBytes("$Stage\debug_draw.vert.dxil")
    # Find the LLVM bitcode signature inside the DXIL part, past reflection.
    $offset = 0
    for ($i=0; $i -lt [BitConverter]::ToUInt32($bytes,28); $i++) {
        $pos = [BitConverter]::ToUInt32($bytes,32+4*$i)
        if ([Text.Encoding]::ASCII.GetString($bytes,$pos,4) -ceq 'DXIL') {
            $offset = $pos + 16 + [BitConverter]::ToUInt32($bytes,$pos+24)
        }
    }
    if ([Text.Encoding]::ASCII.GetString($bytes,$offset,2) -cne 'BC') { throw 'Missing bitcode' }
    $bytes[$offset] = $bytes[$offset] -bxor 1
    [IO.File]::WriteAllBytes("$Stage\bad.dxil",$bytes)
    $log = & $dxv "$Stage\bad.dxil"
    if ($LASTEXITCODE -ne 1 -or "$log" -notmatch 'Invalid bitcode signature') {
        throw "Expected dxv bitcode rejection, got $LASTEXITCODE $log"
    }
    $text = [IO.File]::ReadAllText((Join-Path $root $Row.source))
    [IO.File]::WriteAllText("$Stage\shift.hlsl",$text.Replace('register(t0, space0)','register(t1, space0)'))
    Invoke-Compile $Row "$Stage\shift.hlsl" "$Stage\shift.dxil"
    $actual = @(Get-ReflectedBindings "$Stage\shift.dxil" @(Get-ShaderReflection "$Stage\shift.dxil"))
    if ($actual -cnotcontains 'storage t1,space0') { throw 'Control did not shift storage' }
    try {
        Assert-Bindings $Row $actual
        throw 'Shifted storage accepted'
    } catch {
        if ($_.Exception.Message -notlike 'SDL binding mismatch*') { throw }
    }
    $source = [IO.File]::ReadAllText((Join-Path $root $Pixel.source))
    [IO.File]::WriteAllText("$Stage\varying.hlsl",$source.Replace('MYAKU_RASTER_POSITION ', ''))
    Invoke-Compile $Pixel "$Stage\varying.hlsl" "$Stage\varying.dxil"
    try {
        Assert-RasterLinkage $Pixel @(Get-ShaderReflection "$Stage\varying.dxil")
        throw 'Shifted pixel inputs accepted'
    } catch {
        if ($_.Exception.Message -notlike 'D3D12 register mismatch*') { throw }
    }
    '[Causal] 3/3 rejected (one corrupt bitcode byte, storage t0 -> t1, omitted SV_Position)'
}

# Reuse the two inventories emitted by cook_shaders.sh. Keep logical IDs,
# groups and resource counts, replacing all target-dependent fields.
$seen = @{}
$vertex = $storage = 0
$stageDir = [IO.Directory]::CreateDirectory("$OutDir\.cook-$([guid]::NewGuid())").FullName
try {
    $outputs = foreach ($bundle in 'manifest','studio') {
        $rows = (Get-Content -LiteralPath "$root\shaders\cooked\$bundle.json" -Raw | ConvertFrom-Json).shaders
        $studio = $bundle -eq 'studio'
        $count = if ($studio) { 4 } else { 97 }
        if ($rows.Count -ne $count) { throw "Wrong $bundle inventory" }
        foreach ($row in $rows) {
            $vs = $row.stage -ceq 'vertex'
            $suffix = if ($vs) { 'vert' } else { 'frag' }
            $stem = "$($row.name).$suffix"
            if ($row.name -cnotmatch '^[a-z0-9_]+$' -or $row.stage -cnotin 'vertex','fragment' -or
                $row.id -cne "$($row.name).$($row.stage)" -or $seen.ContainsKey($row.id) -or
                !$row.group -or ($row.group -ceq 'StudioDev') -ne $studio -or $row.layout_version -ne 1 -or
                $row.source -cne "shaders/src/$stem.hlsl" -or !$row.entrypoint -or
                $null -eq $row.num_samplers -or $null -eq $row.num_uniform_buffers) { throw "Bad row $stem" }
            $seen[$row.id] = $row
            if ($vs) { $vertex++ }
            if ($null -eq $row.num_storage_buffers) { $row | Add-Member NoteProperty num_storage_buffers 0 }
            if ($row.num_storage_buffers) {
                if (!$vs -or $row.num_storage_buffers -ne 1) { throw "Unexpected storage $stem" }
                $storage++
            }
            $blob = "$stageDir\$stem.dxil"
            Invoke-Compile $row "$src\$stem.hlsl" $blob
            $reflection = @(Get-ShaderReflection $blob)
            Assert-Bindings $row @(Get-ReflectedBindings $blob $reflection)
            Assert-RasterLinkage $row $reflection
            $row.format = 'dxil'
            $row.cooked = "shaders/cooked/$stem.dxil"
            $row.sha256 = (Get-FileHash -LiteralPath $blob -Algorithm SHA256).Hash.ToLowerInvariant()
            $row.fnv1a = Get-Fnv1a64 ([IO.File]::ReadAllBytes($blob))
            "$stem.dxil"
        }
        $file = if ($studio) { 'studio_dxil_manifest.json' } else { 'dxil_manifest.json' }
        $json = [ordered]@{format='dxil'; manifest=@{shaders=$rows}} | ConvertTo-Json -Depth 6 -Compress
        [IO.File]::WriteAllText("$stageDir\$file",$json)
        $file
    }
    $pbr = $seen['pbr3d.fragment']
    if ($vertex -ne 45 -or $storage -ne 25 -or $pbr.num_samplers -ne 10 -or $pbr.num_uniform_buffers -ne 3) {
        throw 'Unexpected vertex, storage or PBR inventory'
    }
    if ($SelfTest) { Test-NegativeControls $seen['debug_draw.vertex'] $seen['sky.fragment'] $stageDir }
    foreach ($file in $outputs) {
        Move-Item -LiteralPath "$stageDir\$file" -Destination "$OutDir\$file" -Force
    }
    "[Structural] DXC 101/101, dxv 101/101, SDL D3D12 reflection 101/101, storage 25/25 in space0. $OutDir"
} finally {
    Remove-Item -LiteralPath $stageDir -Recurse -Force
}
