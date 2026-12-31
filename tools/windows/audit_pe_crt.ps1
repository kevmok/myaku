# Pure PowerShell 5.1/7+ PE32+ audit. An embedded certificate is not proof of trust.
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position=0)][string[]]$Path,
    [ValidateSet('Console','WindowsGui')][string]$ExpectedSubsystem,
    [switch]$StrictOsUcrtOnly,
    [switch]$RequireEmbeddedSignature,
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
$system = @(
    'kernel32.dll','user32.dll','gdi32.dll','shell32.dll','ole32.dll','oleaut32.dll',
    'advapi32.dll','ws2_32.dll','bcrypt.dll','ntdll.dll','dxgi.dll','d3d12.dll',
    'winmm.dll','imm32.dll','version.dll','setupapi.dll','cfgmgr32.dll',
    'uxtheme.dll','dwmapi.dll','api-ms-win-core-synch-l1-2-0.dll'
)

function Read-U16([int]$At) { [BitConverter]::ToUInt16($bytes,$At) }
function Read-U32([int]$At) { [long][BitConverter]::ToUInt32($bytes,$At) }

# A virtual tail has no backing bytes. Never read through it into the next section.
function Resolve-Rva([long]$Rva, [long]$Length) {
    foreach ($section in $sections) {
        $delta = $Rva - $section.Rva
        if ($delta -ge 0 -and $delta + $Length -le $section.Size) {
            return @{ Offset = $section.Raw + $delta; Remaining = $section.Size - $delta }
        }
    }
    throw "Unmapped RVA $Rva (size $Length) in $file"
}

function Read-Imports([int]$Index, [int]$Width) {
    if ($directoryCount -le $Index) { return }
    $entry = $directories + 8*$Index
    $rva = Read-U32 $entry
    $size = Read-U32 ($entry+4)
    if (!$rva -and !$size) { return }
    if (!$rva -or $size -lt $Width) { throw "Invalid import directory in $file" }
    $start = (Resolve-Rva $rva $size).Offset
    for ($at=$start; $at+$Width -le $start+$size; $at+=$Width) {
        $zero = $true
        for ($i=0; $i -lt $Width; $i+=4) {
            if (Read-U32 ($at+$i)) { $zero = $false; break }
        }
        if ($zero) { return }
        if ($Index -eq 13) {
            # Only RVA-based delay descriptors are valid for this PE32+ policy.
            if ((Read-U32 $at) -ne 1) { throw "Unsupported delay import in $file" }
            $nameRva = Read-U32 ($at+4)
        } else {
            $nameRva = Read-U32 ($at+12)
        }
        $name = Resolve-Rva $nameRva 1
        $limit = [Math]::Min([long]256, $name.Remaining)
        $length = [Array]::IndexOf($bytes,[byte]0,[int]$name.Offset,[int]$limit) - $name.Offset
        if ($length -le 0) { throw "Invalid or unterminated import name in $file" }
        [Text.Encoding]::ASCII.GetString($bytes,$name.Offset,$length)
    }
    throw "Unterminated import directory in $file"
}

function Test-PeChecksum([int]$At) {
    $stored = Read-U32 $At
    if (!$stored) { return } # Optional for ordinary user-mode images.
    # End-around carry over little-endian 16-bit words is reduction mod 65535.
    # The extra zero byte makes BigInteger unsigned, including for an odd file size.
    Add-Type -AssemblyName System.Numerics
    $copy = [byte[]]::new($bytes.Length + 1)
    [Array]::Copy($bytes,$copy,$bytes.Length)
    [Array]::Clear($copy,$At,4)
    $sum = [int]([System.Numerics.BigInteger]::new($copy) % 65535)
    if (!$sum) { $sum = 65535 } # A PE image always contains nonzero words.
    if ($stored -ne $sum + $bytes.Length) { throw "PE checksum mismatch in $file" }
}

foreach ($item in $Path) {
    $file = (Get-Item -LiteralPath $item).FullName
    $bytes = [IO.File]::ReadAllBytes($file)
    if ($bytes.Length -lt 64 -or (Read-U16 0) -ne 0x5a4d) { throw "Invalid MZ in $file" }
    $pe = Read-U32 60
    if ($pe -lt 64 -or $pe+24 -gt $bytes.Length -or (Read-U32 $pe) -ne 0x4550 -or
        (Read-U16 ($pe+4)) -ne 0x8664) { throw "Expected AMD64 PE in $file" }
    $count = Read-U16 ($pe+6)
    $optional = $pe+24
    $headerSize = Read-U16 ($pe+20)
    $table = $optional+$headerSize
    if (!$count -or $count -gt 96 -or $headerSize -lt 112 -or $table+40*$count -gt $bytes.Length -or
        (Read-U16 $optional) -ne 0x020b) { throw "Invalid PE32+ headers in $file" }
    $directories = $optional+112
    $directoryCount = Read-U32 ($optional+108)
    if ($directoryCount*8+112 -gt $headerSize) { throw "Truncated data directories in $file" }
    $sub = switch (Read-U16 ($optional+68)) {
        3 { 'Console' }
        2 { 'WindowsGui' }
        default { throw "Unsupported PE subsystem in $file" }
    }
    if ($ExpectedSubsystem -and $ExpectedSubsystem -ne $sub) {
        throw "Expected subsystem $ExpectedSubsystem, found $sub in $file"
    }
    $headers = Read-U32 ($optional+60)
    $image = Read-U32 ($optional+56)
    $fileAlign = Read-U32 ($optional+36)
    $sectionAlign = Read-U32 ($optional+32)
    if ($headers -lt $table+40*$count -or $headers -gt $bytes.Length -or
        $fileAlign -lt 512 -or $fileAlign -gt 65536 -or ($fileAlign -band ($fileAlign-1)) -or
        $sectionAlign -lt $fileAlign -or ($sectionAlign -band ($sectionAlign-1)) -or
        $headers%$fileAlign -or $image%$sectionAlign -or $image -le $headers) {
        throw "Invalid PE image or header alignment in $file"
    }
    $end = $headers
    $sections = [Collections.Generic.List[object]]::new()
    for ($i=0; $i -lt $count; $i++) {
        $at = $table+40*$i
        $virtual = Read-U32 ($at+8)
        $rva = Read-U32 ($at+12)
        $size = Read-U32 ($at+16)
        $raw = Read-U32 ($at+20)
        # RVAs are bounded by SizeOfImage. Virtual zero-fill (including
        # .bss) can extend past EOF, but can never supply an import byte.
        $limit = $rva + [Math]::Max($virtual,$size)
        if (!$virtual -or $rva -lt $headers -or $rva%$sectionAlign -or $limit -gt $image -or
            $raw+$size -gt $bytes.Length -or $raw%$fileAlign -or $size%$fileAlign -or
            ($size -and $raw -lt $headers) -or (!$size -and $raw)) {
            throw "Invalid PE section bounds in $file"
        }
        foreach ($other in $sections) {
            if ($rva -lt $other.Limit -and $other.Rva -lt $limit) { throw "Overlapping PE virtual sections in $file" }
            if ($size -and $other.Size -and $raw -lt $other.RawEnd -and $other.Raw -lt $raw+$size) {
                throw "Overlapping PE raw sections in $file"
            }
        }
        $end = [Math]::Max($end,$raw+$size)
        $sections.Add(@{ Rva=$rva; Limit=$limit; Raw=$raw; RawEnd=$raw+$size; Size=[Math]::Min($size,$virtual) })
    }
    $imports = @((Read-Imports 1 20); (Read-Imports 13 32)) | Sort-Object -Unique
    $report = foreach ($name in $imports) {
        $kind = if ($name -eq 'SDL3.dll') { 'stage pinned SDL beside executable' }
        elseif ($name -eq 'VCRUNTIME140.dll' -and !$StrictOsUcrtOnly) { 'MSVC redistributable required' }
        elseif ($name -match '\Aapi-ms-win-crt-[a-z0-9]+-l1-1-0\.dll\z' -or $name -eq 'ucrtbase.dll') { 'OS UCRT' }
        elseif ($name -in $system) { 'Windows' }
        else { throw "Unexpected import $name in $file" }
        "  $name ($kind)"
    }

    # IMAGE_DIRECTORY_ENTRY_SECURITY uses a file offset, not an RVA.
    $cert = $certSize = 0
    if ($directoryCount -gt 4) {
        $cert = Read-U32 ($directories+32)
        $certSize = Read-U32 ($directories+36)
    }
    if ($cert -or $certSize) {
        if ($cert -lt $end -or $cert%8 -or $certSize -lt 16 -or $certSize%8 -or $cert+$certSize -ne $bytes.Length) {
            throw "Invalid certificate table bounds in $file"
        }
        for ($at=$cert; $at -lt $bytes.Length; $at=$next) {
            $length = Read-U32 $at
            $next = $at + $length + ((8-$length%8)%8)
            if ($length -le 8 -or $next -gt $bytes.Length -or
                (Read-U16 ($at+4)) -ne 0x200 -or (Read-U16 ($at+6)) -ne 2) {
                throw "Invalid WIN_CERTIFICATE in $file"
            }
            for ($j=$at+$length; $j -lt $next; $j++) {
                if ($bytes[$j]) { throw "Nonzero WIN_CERTIFICATE padding in $file" }
            }
        }
    } elseif ($RequireEmbeddedSignature) { throw "Missing embedded signature in $file" }
    Test-PeChecksum ($optional+64)
    if ($PassThru) {
        [pscustomobject]@{ Path=$file; Subsystem=$sub; OptionalHeader=$optional; CertificateOffset=$cert
            CertificateSize=$certSize; Imports=@($imports); IsDll=[bool]((Read-U16 ($pe+22)) -band 0x2000) }
    } else {
        "[Structural] $file AMD64 PE32+ $sub embedded=$([bool]$cert)"
        $report
    }
}
