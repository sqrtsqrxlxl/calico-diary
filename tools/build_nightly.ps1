# Builds calico nightly for Windows and Android. It has its own name, package and
# settings folder, so it installs and runs beside calico.
param([string]$AndroidSdk = $env:ANDROID_HOME, [string]$KeyProperties = 'android/key.properties')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $projectRoot
if (-not $AndroidSdk) { throw 'Pass -AndroidSdk or set ANDROID_HOME to your Android SDK.' }
if (-not (Test-Path -LiteralPath $KeyProperties)) { throw 'Pass -KeyProperties, the path of the release key.properties.' }
$env:ANDROID_HOME = (Resolve-Path -LiteralPath $AndroidSdk).Path
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:CALICO_KEY_PROPERTIES = (Resolve-Path -LiteralPath $KeyProperties).Path
$env:CALICO_NIGHTLY = '1'
function Run-Flutter([string[]]$Arguments) {
    & flutter @Arguments
    if ($LASTEXITCODE -ne 0) { throw "flutter $Arguments failed" }
}
Run-Flutter @('build', 'windows', '--release', '--dart-define=CALICO_NIGHTLY=true')
Run-Flutter @('build', 'apk', '--release', '--split-per-abi', '--dart-define=CALICO_NIGHTLY=true')

$version = (Select-String -LiteralPath 'pubspec.yaml' -Pattern '^version:\s*([^+\s]+)').Matches[0].Groups[1].Value
$output = Join-Path $projectRoot "dist/calico-nightly-v$version"
New-Item -ItemType Directory -Path $output -Force | Out-Null
$buildTools = Get-ChildItem (Join-Path $env:ANDROID_HOME 'build-tools') -Directory | Sort-Object Name -Descending | Select-Object -First 1
foreach ($abi in 'arm64-v8a', 'armeabi-v7a', 'x86_64') {
    $apk = Join-Path $output "calico-nightly-$version-android-$abi.apk"
    Copy-Item -LiteralPath "build/app/outputs/flutter-apk/app-$abi-release.apk" -Destination $apk
    & (Join-Path $buildTools.FullName 'apksigner.bat') verify $apk
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
}
Compress-Archive -Path 'build/windows/x64/runner/Release/*' -DestinationPath (Join-Path $output "calico-nightly-$version-windows.zip") -Force
Write-Output "Nightly builds: $output"
