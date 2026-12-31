# No credential selects structural audit only. Verification never installs trust.
[CmdletBinding(DefaultParameterSetName='Audit')]
param(
    [Parameter(Mandatory,Position=0)][string]$Path,
    [ValidateSet('Console','WindowsGui')][string]$ExpectedSubsystem,
    [switch]$StrictOsUcrtOnly,
    [switch]$Verify,
    [switch]$RequireSigned,
    [string]$ExpectedPublisher,
    [Parameter(ParameterSetName='Audit')][switch]$AllowUntimestampedTestCert,
    [Parameter(Mandatory,ParameterSetName='Store')][ValidatePattern('^[A-Fa-f0-9]{40}$')][string]$CertThumbprint,
    [Parameter(Mandatory,ParameterSetName='Pfx')][ValidateNotNullOrEmpty()][string]$PfxPath,
    [Parameter(ParameterSetName='Pfx')][SecureString]$PfxPassword,
    [Parameter(Mandatory,ParameterSetName='Store')]
    [Parameter(Mandatory,ParameterSetName='Pfx')][uri]$TimestampServer,
    [Parameter(Mandatory,ParameterSetName='Test')][switch]$SelfSignedTestCert
)
$ErrorActionPreference = 'Stop'
$path = (Get-Item -LiteralPath $Path).FullName
$audit = Join-Path $PSScriptRoot 'audit_pe_crt.ps1'
$policy = @{ Path=$path; StrictOsUcrtOnly=$StrictOsUcrtOnly }
if ($ExpectedSubsystem) { $policy.ExpectedSubsystem = $ExpectedSubsystem }

function Assert-TrustedSignature($File, $Signer) {
    $sig = Get-AuthenticodeSignature -LiteralPath $File
    if ($sig.Status -ne 'Valid' -or $sig.SignatureType -ne 'Authenticode' -or !$sig.SignerCertificate) {
        throw "Authenticode rejected $File ($($sig.Status))"
    }
    $leaf = $sig.SignerCertificate
    if ($Signer -and $leaf.Thumbprint -ne $Signer.Thumbprint) { throw "Wrong signing certificate on $File" }
    if ($RequireSigned -and [string]::IsNullOrWhiteSpace($ExpectedPublisher)) {
        throw 'Supply -ExpectedPublisher with the trusted subject or thumbprint'
    }
    if ($ExpectedPublisher -and $ExpectedPublisher -ne $leaf.Thumbprint -and $ExpectedPublisher -cne $leaf.Subject) {
        throw "Unexpected publisher on $File"
    }
    if ($RequireSigned -or $Signer) {
        if ($AllowUntimestampedTestCert -and $leaf.Subject -ceq $leaf.Issuer -and
            $leaf.Subject -cmatch '^CN=Myaku Test [0-9a-f-]{36}$') {
            Write-Warning "Test-only timestamp exemption for $File"
        } else {
            if (!$sig.TimeStamperCertificate) { throw "Missing RFC 3161 timestamp on $File" }
            # Windows also reports TimeStamperCertificate for legacy countersignatures.
            # Require SignTool /tr's RFC 3161 unsigned attribute on this signer.
            $pe = & $audit @policy -RequireEmbeddedSignature -PassThru
            $bytes = [IO.File]::ReadAllBytes($File)
            $at = $pe.CertificateOffset
            $length = [BitConverter]::ToUInt32($bytes,$at)
            $cms = [Security.Cryptography.Pkcs.SignedCms]::new()
            $cms.Decode([byte[]]$bytes[($at+8)..($at+$length-1)])
            $attributes = @($cms.SignerInfos[0].UnsignedAttributes | Where-Object { $_.Oid.Value -eq '1.3.6.1.4.1.311.3.3.1' })
            if ($cms.SignerInfos.Count -ne 1 -or $cms.SignerInfos[0].Certificate.Thumbprint -ne $leaf.Thumbprint -or
                $attributes.Count -ne 1 -or $attributes[0].Values.Count -ne 1) {
                throw "Missing RFC 3161 timestamp on the expected signer of $File"
            }
            $encoded = [ReadOnlyMemory[byte]]::new($attributes[0].Values[0].RawData)
            $token = $tsa = $null
            $consumed = 0
            $certificates = [Security.Cryptography.X509Certificates.X509Certificate2Collection]::new($sig.TimeStamperCertificate)
            if (![Security.Cryptography.Pkcs.Rfc3161TimestampToken]::TryDecode($encoded,[ref]$token,[ref]$consumed) -or
                $consumed -ne $encoded.Length -or
                !$token.VerifySignatureForSignerInfo($cms.SignerInfos[0],[ref]$tsa,$certificates) -or
                $tsa.Thumbprint -ne $sig.TimeStamperCertificate.Thumbprint) {
                throw "Invalid RFC 3161 timestamp on $File"
            }
        }
    }
    "[Structural] Authenticode Valid $File signer=$($leaf.Thumbprint)"
}

# The test certificate is never trusted. Verify the fresh CMS signature and its
# SHA-256 image digest independently for the contiguous, single-signature test EXE.
# Production verification always requires the Windows trust decision above.
function Assert-TestSignature($Image, $Signer) {
    $b = [IO.File]::ReadAllBytes($Image.Path)
    $at = $Image.CertificateOffset
    if ($at+$Image.CertificateSize -ne $b.Length) { throw 'Expected terminal test certificate' }
    $cms = [System.Security.Cryptography.Pkcs.SignedCms]::new()
    $cms.Decode([byte[]]$b[($at+8)..($b.Length-1)])
    $cms.CheckSignature($true)
    if ($cms.SignerInfos.Count -ne 1 -or $cms.SignerInfos[0].Certificate.Thumbprint -ne $Signer.Thumbprint -or
        $cms.ContentInfo.ContentType.Value -ne '1.3.6.1.4.1.311.2.1.4') { throw 'Wrong test signature' }
    # Exclude CheckSum, the security directory entry and the certificate table.
    $check = $Image.OptionalHeader+64
    $security = $Image.OptionalHeader+144
    $hash = [Security.Cryptography.IncrementalHash]::CreateHash('SHA256')
    try {
        $hash.AppendData($b,0,$check)
        $hash.AppendData($b,($check+4),($security-$check-4))
        $hash.AppendData($b,($security+8),($at-$security-8))
        $digest = [Convert]::ToHexString($hash.GetHashAndReset())
    } finally { $hash.Dispose() }
    # SpcIndirectDataContent ends with a DER SHA-256 DigestInfo.
    $content = [Convert]::ToHexString($cms.ContentInfo.Content)
    if (!$content.EndsWith("3031300D060960864801650304020105000420$digest")) {
        throw 'Test Authenticode image hash mismatch'
    }
    '[Structural] Test CMS and image digest valid (untrusted, test only)'
}

if ($PSCmdlet.ParameterSetName -eq 'Audit') {
    if ($Verify -or $RequireSigned) {
        Assert-TrustedSignature $path $null
        $policy.RequireEmbeddedSignature = $true
    }
    & $audit @policy
    return
}

& $audit @policy
$cert = $null
try {
    if ($SelfSignedTestCert) {
        if ($PSVersionTable.PSVersion -lt [version]'7.4' -or $Verify -or $RequireSigned) {
            throw 'Test signing needs PowerShell 7.4+ and cannot satisfy trusted verification'
        }
        $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject "CN=Myaku Test $([guid]::NewGuid())" `
            -KeyExportPolicy NonExportable -CertStoreLocation Cert:\CurrentUser\My -NotAfter (Get-Date).AddDays(1)
    } else {
        if (!$TimestampServer.IsAbsoluteUri -or $TimestampServer.Scheme -notin 'https','http' -or $TimestampServer.UserInfo) {
            throw 'Supply an HTTP(S) RFC 3161 timestamp server without credentials'
        }
        $tool = (Get-Command signtool.exe -CommandType Application).Source
        if ($PfxPath) {
            if (!$PfxPassword) { $PfxPassword = Read-Host 'PFX password' -AsSecureString }
            $pfx = (Get-Item -LiteralPath $PfxPath).FullName
            $cert = [Security.Cryptography.X509Certificates.X509Certificate2]::new($pfx,$PfxPassword)
        } else {
            $cert = Get-Item -LiteralPath "Cert:\CurrentUser\My\$CertThumbprint"
        }
    }
    if (!$cert.HasPrivateKey) { throw 'Signing requires a private key' }
    $chain = if ($SelfSignedTestCert) { 'Signer' } else { 'NotRoot' }
    $null = Set-AuthenticodeSignature -LiteralPath $path -Certificate $cert -HashAlgorithm SHA256 -IncludeChain $chain
    $image = & $audit @policy -RequireEmbeddedSignature -PassThru
    if ($SelfSignedTestCert) {
        Assert-TestSignature $image $cert
    } else {
        # SignTool sees only the file and service URL. No PFX password on argv.
        & $tool timestamp /tr $TimestampServer.AbsoluteUri /td SHA256 $path
        if ($LASTEXITCODE) { throw "RFC 3161 timestamp failed for $path" }
        Assert-TrustedSignature $path $cert
        & $audit @policy -RequireEmbeddedSignature
    }
} finally {
    if ($cert) {
        if ($SelfSignedTestCert) { Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey -Force }
        $cert.Dispose()
    }
}
