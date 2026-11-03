param([string]$FlutterSdk)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$tooling = Join-Path $projectRoot '.tooling'
New-Item -ItemType Directory -Path $tooling -Force | Out-Null
if (-not $FlutterSdk) {
    $FlutterSdk = Split-Path -Parent (Split-Path -Parent (Get-Command flutter).Source)
}

function Get-VerifiedArchive([string]$Url, [string]$Path, [string]$Hash, [string]$Algorithm) {
    if (-not (Test-Path -LiteralPath $Path)) { Invoke-WebRequest -Uri $Url -OutFile $Path }
    if ((Get-FileHash -LiteralPath $Path -Algorithm $Algorithm).Hash -ne $Hash) {
        throw "Archive checksum failed: $Path"
    }
}

$platformZip = Join-Path $tooling 'platform-36.zip'
Get-VerifiedArchive 'https://dl.google.com/android/repository/platform-36_r02.zip' $platformZip '2C1A80DD4D9F7D0E6DD336EC603D9B5C55A6F576' 'SHA1'
$androidJar = Join-Path $tooling 'android-platform/android-36/android.jar'
if (-not (Test-Path -LiteralPath $androidJar)) {
    Expand-Archive -LiteralPath $platformZip -DestinationPath (Join-Path $tooling 'android-platform') -Force
}

$kotlinZip = Join-Path $tooling 'kotlin-compiler.zip'
Get-VerifiedArchive 'https://github.com/JetBrains/kotlin/releases/download/v2.3.20/kotlin-compiler-2.3.20.zip' $kotlinZip '222BA516CDC4052CE0BE9D2EC6ADF3C5C64FC53156D7DD91D1F5317809431B98' 'SHA256'
$kotlinDirectory = Join-Path $tooling 'kotlin/kotlinc'
if (-not (Test-Path -LiteralPath (Join-Path $kotlinDirectory 'lib/kotlin-compiler.jar'))) {
    Expand-Archive -LiteralPath $kotlinZip -DestinationPath (Join-Path $tooling 'kotlin') -Force
}

$lifecycleJar = Join-Path $tooling 'lifecycle-common.jar'
if (-not (Test-Path -LiteralPath $lifecycleJar)) {
    Invoke-WebRequest -Uri 'https://dl.google.com/dl/android/maven2/androidx/lifecycle/lifecycle-common/2.7.0/lifecycle-common-2.7.0.jar' -OutFile $lifecycleJar
}
$flutterJar = Join-Path $FlutterSdk 'bin/cache/artifacts/engine/android-arm64/flutter.jar'
if (-not (Test-Path -LiteralPath $flutterJar)) { throw 'Run flutter precache --android first.' }
$java = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin/java.exe' } else { (Get-Command java).Source }
$classpath = "$androidJar;$flutterJar;$lifecycleJar"
$source = Join-Path $projectRoot 'android/app/src/main/kotlin/app/kronoblok/kronoblok/MainActivity.kt'
& $java -cp "$kotlinDirectory/lib/*" org.jetbrains.kotlin.cli.jvm.K2JVMCompiler -kotlin-home $kotlinDirectory $source -classpath $classpath -jvm-target 17 -Werror -d (Join-Path $tooling 'android-native-check.jar')
if ($LASTEXITCODE -ne 0) { throw 'Android native compilation failed.' }
Write-Output 'Android native bridge compiled successfully against Android API 36 and Flutter.'
