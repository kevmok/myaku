# Structural PE audit. Run on each EXE and DLL, including staged SDL3.dll.
# Import names cannot establish the path or availability of a loaded module.
[CmdletBinding()]
param([Parameter(Mandatory,Position=0)][string[]]$Path)
$ErrorActionPreference = 'Stop'
$readobj = (Get-Command llvm-readobj.exe -CommandType Application).Source

# Windows 10/11 system DLLs used by the Blood runtime, SDL VC build and
# D3D12 probe. UCRT API sets are OS components. VCRUNTIME140 is a distinct
# MSVC redistributable requirement and must be accounted for by packaging.
$system = @(
    'KERNEL32.dll','api-ms-win-core-synch-l1-2-0.dll','ucrtbase.dll',
    'ADVAPI32.dll','GDI32.dll','IMM32.dll','OLE32.dll','OLEAUT32.dll',
    'SETUPAPI.dll','SHELL32.dll','USER32.dll','VERSION.dll','WINMM.dll',
    'D3D12.dll','DXGI.dll'
)
$failed = @()
foreach ($item in $Path) {
    $file = (Get-Item -LiteralPath $item).FullName
    $dump = & $readobj --file-headers --coff-imports $file
    if ($LASTEXITCODE) { throw "llvm-readobj failed for $file" }
    $machine = @($dump -match '^\s*Machine: ')
    $sub = @($dump -match '^\s*Subsystem: ')
    if ($machine.Count -ne 1 -or $machine[0] -notmatch 'Machine: IMAGE_FILE_MACHINE_AMD64 \(0x8664\)' -or
        $sub.Count -ne 1 -or $sub[0] -notmatch 'Subsystem: IMAGE_SUBSYSTEM_WINDOWS_(CUI|GUI) ') {
        throw "Expected one AMD64 Windows image in $file ($machine $sub)"
    }
    $subsystem = if ($Matches[1] -eq 'CUI') { 'CONSOLE' } else { 'WINDOWS' }
    "[Structural] $file IMAGE_FILE_MACHINE_AMD64 $subsystem"
    # Both Import and DelayImport records carry one Name. Fail closed on
    # changed LLVM output instead of silently dropping a dependency.
    $imports = @($dump -match '^\s*Name: ' -replace '^\s*Name: ','')
    if ($imports.Count -ne @($dump -match '^(Delay)?Import \{').Count -or
        (!$imports.Count -and ($dump -match '^\s*(Delay)?ImportTableRVA: 0x[1-9a-f]'))) {
        throw "Cannot account for all imports in $file"
    }
    foreach ($name in $imports | Sort-Object -Unique) {
        $kind = if ($name -eq 'SDL3.dll') { 'stage pinned SDL beside executable' }
        elseif ($name -eq 'VCRUNTIME140.dll') { 'MSVC redistributable required' }
        elseif ($name -match '^api-ms-win-crt-[a-z0-9]+-l1-1-0\.dll$' -or $name -eq 'ucrtbase.dll') { 'OS UCRT' }
        elseif ($name -in $system) { 'Windows' }
        else {
            $failed += "$file -> $name"
            'UNEXPECTED'
        }
        "  $name ($kind)"
    }
}
if ($failed.Count) { throw "Unexpected imports: $($failed -join ', ')" }
