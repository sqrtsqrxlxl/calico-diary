$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$keyDirectory = Join-Path $projectRoot '.signing'
$keyFile = Join-Path $keyDirectory 'kronoblok-release.jks'
$propertiesFile = Join-Path $projectRoot 'android/key.properties'
if ((Test-Path -LiteralPath $keyFile) -or (Test-Path -LiteralPath $propertiesFile)) {
    throw 'Signing files already exist. Preserve and reuse them for updates.'
}
New-Item -ItemType Directory -Path $keyDirectory -Force | Out-Null
$keytool = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin/keytool.exe' } else { (Get-Command keytool).Source }
$passwordBytes = New-Object byte[] 32
[System.Security.Cryptography.RandomNumberGenerator]::Fill($passwordBytes)
$signingPassword = [Convert]::ToBase64String($passwordBytes)
$env:KRONOBLOK_SIGNING_PASSWORD = $signingPassword
try {
    & $keytool -genkeypair -keystore $keyFile -storetype JKS -alias kronoblok -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Kronoblok, O=Kronoblok, C=GB' -storepass:env KRONOBLOK_SIGNING_PASSWORD -keypass:env KRONOBLOK_SIGNING_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'Release key generation failed.' }
    @(
        'storeFile=../../.signing/kronoblok-release.jks'
        "storePassword=$signingPassword"
        'keyAlias=kronoblok'
        "keyPassword=$signingPassword"
    ) | Set-Content -LiteralPath $propertiesFile -Encoding utf8
} finally {
    Remove-Item Env:KRONOBLOK_SIGNING_PASSWORD -ErrorAction SilentlyContinue
    $signingPassword = $null
}
Write-Output 'Created the local release key. Back up .signing/ and android/key.properties privately; both are excluded from Git.'
