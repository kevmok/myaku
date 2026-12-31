# Windows x64 creator distribution

## Build a portable ZIP

From the checkout root use x64 PowerShell 7.4+, Blood 0.0.28 with its locked
packages cached, an MSVC-compatible Clang/LLD and the Windows SDK. Use an
empty output directory on a short local path. The version comes from
`pkg/core/manifest.blood`. Pass `-Version X.Y.Z` to check it against a release.

```powershell
$tools = '.\tools\windows'
& "$tools\sdl3_pin.ps1" -Fetch
blood pkg fetch
$env:SOURCE_DATE_EPOCH = git log -1 --format=%ct
& "$tools\package_dist.ps1" -OutDir C:\dist\rehearsal
$zip = (Get-ChildItem C:\dist\rehearsal\*.zip).FullName
& "$tools\verify_dist.ps1" $zip -AllowUnsigned -StructuralOnly
```

For a **signed build**, put Windows SDK `signtool.exe` on PATH. Supply the
thumbprint of a trusted code-signing certificate with a private key in
`Cert:\CurrentUser\My` and your RFC 3161 service URL.

```powershell
& "$tools\package_dist.ps1" -OutDir C:\dist\signed `
    -CertThumbprint $thumbprint -TimestampServer $tsa
$zip = (Get-ChildItem C:\dist\signed\*.zip).FullName
& "$tools\verify_dist.ps1" $zip -RequireSigned -RunNegativeControls
```

Alternatively replace `-CertThumbprint $thumbprint` with `-PfxPath $pfx`.
Enter the password at the secure prompt or supply `-PfxPassword` as a
`SecureString`. Only the file and public timestamp service URL go to
[SignTool](https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool).
Each of the three EXEs and SDL3.dll receives a SHA-256 Authenticode signature,
a SHA-256 timestamp and a Windows trust check. Signing needs network access.

The build exports `myaku-vX.Y.Z-windows-x86_64/`, its ZIP and detached
`SHA256SUMS.txt`. Keep the four files in `bin/` together alongside `sdk/`,
`notices/` and `README.txt`. The build runs `build_sdk` and
`shipping_audit --sdk` before packing. Neither tool ships. ZIP entries are in
ordinal order with UTC timestamps from `SOURCE_DATE_EPOCH` (default 1980-01-01,
two-second ZIP precision). Repacking identical bytes on the same toolchain is
repeatable. New signatures and timestamps change the bytes. Promote the exact
verified ZIP with its manifest of final payload and archive hashes.

## Verify on clean Windows 10 and 11 x64 hosts

Bring the ZIP, trusted detached manifest and the three verification scripts
(`verify_dist.ps1`, `sign_and_audit.ps1`, `audit_pe_crt.ps1`). No source tree,
Blood installation or SDL cache is needed. Authenticate the manifest through
the release channel before running anything. Use `-SumsPath` if it is separate
from the ZIP. Signed verification is the default. Use `-AllowUnsigned` only
for a local rehearsal. It still checks signatures on signed files.

- **[Structural]** Check the ZIP hash before extraction, then inventory,
  payload hashes, SDK index, SDL pin, subsystems, imports and Authenticode.
  `-StructuralOnly` stops here. The SDL pin is checked before signing and
  recovered in memory from the signed DLL by excluding the appended certificate
  and restoring the two original zero header fields.
- **[Observed]** Run CLI version, CLI and player backend version (`3004022`),
  live `doctor` and MCP stdio initialization plus `tools/list` from an empty
  directory with only Windows system directories on PATH. This needs a working
  GPU driver. The MCP server currently falls back to `/tmp` for artifacts.
  Record a missing temporary directory as a failed host probe.
- **[Causal]** `-RunNegativeControls` checks a fresh self-signed copy's CMS
  signature and image digest, flips one byte and requires Windows
  `HashMismatch`. The ephemeral certificate and key are removed from
  `CurrentUser\My` in `finally`. No root trust is added. It also requires
  rejection of a one-byte ZIP edit and loader status `0xc0000135` without SDL.

## Audit a single image

```powershell
& "$tools\audit_pe_crt.ps1" "$stage\myaku.exe" -ExpectedSubsystem Console
& "$tools\audit_pe_crt.ps1" "$stage\myaku-player.exe" -ExpectedSubsystem WindowsGui
& "$tools\sign_and_audit.ps1" "$stage\myaku.exe" -Verify
```

The pure PowerShell 5.1/7+ reader checks AMD64 PE32+, direct and delay imports
and nonzero PE checksums. Omit `-ExpectedSubsystem` to report either supported
subsystem. The CLI keeps CONSOLE (3) for MCP stdio. Before signing, the builder
sets the staged Studio and player subsystem field to WINDOWS (2), preserves
Blood's CRT entry point and clears the optional checksum. The
`-RequireEmbeddedSignature` check inspects the certificate table only. Use
`-Verify` or `-RequireSigned` on the signing wrapper for Windows trust.

Windows 10/11 supply UCRT (`ucrtbase.dll` and `api-ms-win-crt-*-l1-1-0.dll`).
Blood 0.0.28 also imports **VCRUNTIME140.dll** on Thor. Install the x64
Microsoft Visual C++ runtime on the target. The ZIP does not redistribute it.
Use `-StrictOsUcrtOnly` to reject this dependency when Blood supports `/MT`.
Only the system DLLs enumerated in the audit and the pinned app-local SDL3.dll
are otherwise allowed. Debug CRTs, MinGW runtimes and unknown imports fail.

**W24a evidence so far.** macOS PowerShell 7.5.4 passed syntax checks,
synthetic PE controls, the official AMD64 SDL DLL and repeatable fixture ZIP
verification with a Blood-exported SDK. Native Windows builds, production
signing and timestamping, clean Windows 10/11 startup and the Windows tamper
and loader controls remain pending. Earlier Thor probes below cover W12a.

## SDL 3.4.22

Place the official SDL3-devel-3.4.22-VC.zip in
`$env:LOCALAPPDATA\myaku\sdl3-3.4.22` or set `MYAKU_SDL3_CACHE` to a private
directory outside the checkout. Only the explicit first command needs network
access if the ZIP is absent. A mismatched ZIP or binary stops verification.

```powershell
$pin = '.\tools\windows\sdl3_pin.ps1'
& $pin -Fetch
& $pin -Verify
& $pin -Env
# Build the Windows package here. Stage the verified DLL with the executable.
Copy-Item -LiteralPath (& $pin -PrintDll) -Destination $stage
& $pin -Verify -StagedDll "$stage\SDL3.dll"
& .\tools\windows\audit_pe_crt.ps1 "$stage\player.exe","$stage\SDL3.dll"
```

`-PrintLibDir` returns the x64 directory. `-Env` prepends it to this process's
LIB and PATH. `-GitHubEnv` prints equivalent key=value lines for GITHUB_ENV.
Launch staged smoke tests with the development PATH removed to avoid fallback.
Verify the actual loaded module path independently.

## DXIL

Use the x64 DXC distribution (tested with 1.10.2611.19), including its signed
dxil.dll and dxv.exe. Set `-DxcDir` to the binary directory or put it on PATH.
Use a dedicated output directory. No shader compiler ships in the player.

```powershell
$out = Join-Path $env:TEMP 'myaku-dxil'
.\tools\windows\cook_dxil.ps1 -OutDir $out -SelfTest
.\tools\windows\test_dxil.ps1 -OutDir $out
```

The cooker reads the main and Studio JSON inventories generated by
`tools/cook_shaders.sh`, compiles HLSL directly and validates register type,
index, space and count from DXC reflection. Only MSL shifts storage bindings.
The two output documents each decode as `TargetShaderManifest`. Pass their
`.manifest` field to the corresponding main or Studio resolver. Paths inside
the documents are relative to the game root, under `shaders/cooked/`.

By default, the Blood test copies tracked `.blood` files and `package.lock`
from the working tree, including uncommitted edits. Add new files to Git
before testing. Use `-WorkingTree` to request this explicitly or `-Ref HEAD`
to test a committed revision with Git and Windows tar. `-DxilDir` is an alias
for `-OutDir`. The test stages the fixture and DXIL in a temporary directory
and checks both inventories, DXBC envelopes and both digests with the actual
draw package. Populate Blood's dependency cache first.

## W12a observations on Thor

The isolated Blood host used a disposable native FFI fixture for SDL and
D3D12 COM calls. These measurements apply to the probe at base a5465e18,
before Windows player integration.

- **Structural** — Blood's canonical Archive target is `windows-x64`.
  Plain paths and file URLs were rejected. Cold HTTPS archives were blocked
  by both `--offline` and `--frozen`. Explicit `blood pkg fetch` verified and
  unpacked the ZIP, but automatic library lookup stopped at lib and missed
  lib/x64/SDL3.lib. Use `windows: Link { libs: ["SDL3"] }` and the verified
  LIB directory. This passed a frozen offline build and a runtime SDL version
  assertion without a native Archive dependency.
- **Observed** — Windows 11 Pro 25H2 x64 build 26200.10251, Ryzen 7 3700X,
  NVIDIA RTX 3060 Ti driver 32.0.16.2147. The system runtime reported FL 12_2,
  binding tier 3 and SM 6.8. The SDL backend requires FL 11_0 and tier 2 by
  default, plus SM 6.0 for DXIL. Lower hardware and OS limits remain untested.
- **Observed** — SDL direct3d12 on the RTX returned 1024/1024 exact RGBA8
  pixels each for a textured quad (32,96,224,255) and emissive PBR
  (32,48,56,255). One display at 100% matched logical and physical extents
  at 320x180, 480x270 and 640x360. A virtual gamepad button worked. Physical
  controllers and 150%/200% display scales remain untested.
- **Observed** — SDL 3.4.22 has no SDL GPU D3D12 WARP hint.
  `SDL_PROP_GPU_DEVICE_CREATE_PREFERLOWPOWER_BOOLEAN` still chose NVIDIA.
  Direct DXGI `EnumWarpAdapter` selected Microsoft Basic Render Driver
  (1414:008c, software flag set, FL 12_1, tier 3, SM 6.8). Native D3D12
  matched 64/64 quadrant pixels with the DXIL uniform pattern. SDL on
  a WARP-only machine remains untested.
- **Open** — SDL debug mode was requested. D3D12GetDebugInterface returned
  0x887a002d (SDK component missing) and no ID3D12InfoQueue was available,
  including with app-local Agility SDK components. A runner with Graphics
  Tools is still needed for a zero-debug-error claim.
- **Causal** — The dummy audio driver rejected an invalid device ID. Startup
  continued silently through both render passes. With a clean PATH the loader
  rejected missing (0xc0000135) and x86 (0xc000007b) SDL DLLs. Staging checks
  rejected both before launch.
