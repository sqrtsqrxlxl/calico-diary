param([string]$AndroidSdk = $env:ANDROID_HOME, [switch]$SkipChecks)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $projectRoot
if (-not (Test-Path -LiteralPath 'android/key.properties')) {
    throw 'Create or restore the release key and android/key.properties first.'
}
if (-not $AndroidSdk) { throw 'Pass -AndroidSdk or set ANDROID_HOME to your Android SDK.' }
$env:ANDROID_HOME = (Resolve-Path -LiteralPath $AndroidSdk).Path
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
function Run-Flutter([string[]]$Arguments) {
    & flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "flutter $Arguments failed" }
}
Run-Flutter @('pub', 'get')
if (-not $SkipChecks) {
    Run-Flutter @('analyze')
    Run-Flutter @('test')
}
Run-Flutter @('build', 'apk', '--release')
Run-Flutter @('build', 'appbundle', '--release')

$versionLine = (Select-String -LiteralPath 'pubspec.yaml' -Pattern '^version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
$releaseVersion = $versionLine.Split('+')[0]
$outputDirectory = Join-Path $projectRoot "dist/calico-v$releaseVersion"
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
$apk = Join-Path $outputDirectory "calico-$releaseVersion-android.apk"
$bundle = Join-Path $outputDirectory "calico-$releaseVersion-android.aab"
Copy-Item -LiteralPath 'build/app/outputs/flutter-apk/app-release.apk' -Destination $apk
Copy-Item -LiteralPath 'build/app/outputs/bundle/release/app-release.aab' -Destination $bundle
$buildTools = Get-ChildItem (Join-Path $env:ANDROID_HOME 'build-tools') -Directory | Sort-Object Name -Descending | Select-Object -First 1
& (Join-Path $buildTools.FullName 'apksigner.bat') verify --verbose --print-certs $apk
if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
& (Join-Path $buildTools.FullName 'zipalign.exe') -c -P 16 -v 4 $apk
if ($LASTEXITCODE -ne 0) { throw 'APK alignment verification failed.' }
$javaTools = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin' } else { Split-Path -Parent (Get-Command java).Source }
& (Join-Path $javaTools 'jarsigner.exe') -verify $bundle
if ($LASTEXITCODE -ne 0) { throw 'App bundle signature verification failed.' }
@($apk, $bundle) | ForEach-Object {
    $hash = (Get-FileHash -LiteralPath $_ -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $([System.IO.Path]::GetFileName($_))"
} | Set-Content -LiteralPath (Join-Path $outputDirectory 'SHA256SUMS.txt') -Encoding utf8
Copy-Item -LiteralPath 'CHANGELOG.md' -Destination (Join-Path $outputDirectory 'CHANGELOG.md')
Write-Output "Signed release artifacts: $outputDirectory"
