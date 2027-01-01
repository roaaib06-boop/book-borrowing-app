param([ValidateSet('Live','Showcase')][string]$Mode = 'Live')
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root
$demo = $Mode -eq 'Showcase'
$port = if ($demo) { 8138 } else { 8137 }
$base = "http://127.0.0.1:$port"
$env:PATH = "C:\xampp\php;C:\flutter\bin;$env:PATH"
$env:APP_DEBUG = 'false'
$env:APP_ENV = 'local'
$env:APP_SHOWCASE = if ($demo) { 'true' } else { 'false' }
$env:APP_URL = $base
$env:DB_CONNECTION = 'sqlite'
$env:SESSION_COOKIE = "waraq_$Mode"
$env:APP_CONFIG_CACHE = 'bootstrap/cache/laptop-config.php'
$env:APP_ROUTES_CACHE = 'bootstrap/cache/laptop-routes.php'
if ($demo) {
    $env:SESSION_DRIVER = 'database'
    $env:CACHE_STORE = 'database'
}
$php = (Get-Command php.exe -ErrorAction Stop).Source
$sdk = $env:ANDROID_HOME
if (!$sdk) { $sdk = $env:ANDROID_SDK_ROOT }
if (!$sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$env:ANDROID_HOME = $sdk
$adb = Join-Path $sdk 'platform-tools\adb.exe'
$emulator = Join-Path $sdk 'emulator\emulator.exe'
$apk = Join-Path $root "Waraq-$Mode.apk"
function Find-WaraqEmulator {
    $serials = @(& $adb devices | ForEach-Object {
        if ($_ -match '^(emulator-\d+)\s+device$') { $Matches[1] }
    })
    if ($serials.Count -gt 1) { throw 'Keep exactly one emulator open. Physical devices are ignored.' }
    if ($serials.Count -eq 1) { return $serials[0] }
}
$server = $null
try {
    $existing = $null
    try { $existing = Invoke-RestMethod -Uri "$base/api/client" -TimeoutSec 2 } catch {}
    if ($null -eq $existing) {
        $server = Start-Process -FilePath $php -ArgumentList @('-S',"127.0.0.1:$port",'-t','public') -WorkingDirectory (Join-Path $root 'backend') -WindowStyle Hidden -PassThru
        for ($i=0; $i -lt 24; $i++) {
            Start-Sleep -Milliseconds 500
            if ($server.HasExited) { throw "Cannot start PHP on $port. Check port availability." }
            try { $existing = Invoke-RestMethod -Uri "$base/api/client" -TimeoutSec 3; break } catch {}
        }
    }
    if ($null -eq $existing -or $existing.showcase -ne $demo) { throw 'Unexpected server or presentation mode. Check the Laravel log.' }
    Write-Host "Waraq $Mode | $base/dashboard | Emulator http://10.0.2.2:$port"
    Start-Process -FilePath "$base/dashboard"
    if (!(Test-Path -LiteralPath $adb)) { throw 'Install Android SDK Platform Tools or set ANDROID_HOME.' }
    & $adb start-server
    $serial = Find-WaraqEmulator
    if (!$serial) {
        $avds = @(& $emulator -list-avds | Where-Object { $_ -match '^[A-Za-z0-9._-]+$' })
        if (!$avds.Count) { throw 'Create an Android Virtual Device in Android Studio Device Manager.' }
        Write-Host "Starting $($avds[0])"
        Start-Process -FilePath $emulator -ArgumentList @('-avd',$avds[0])
    }
    $booted = $false
    for ($i=0; $i -lt 120; $i++) {
        $serial = Find-WaraqEmulator
        if ($serial -and ((& $adb -s $serial shell getprop sys.boot_completed) -join '').Trim() -eq '1') { $booted = $true; break }
        Start-Sleep -Seconds 2
    }
    if (!$booted) { throw 'Emulator did not boot in four minutes. Check Device Manager and hardware acceleration.' }
    if (Test-Path -LiteralPath $apk) {
        & $adb -s $serial install -r $apk
        if ($LASTEXITCODE -ne 0) { throw 'APK install failed. Check the signature. Existing app data was not removed.' }
        & $adb -s $serial shell am start -n 'com.example.book_borrowing_app/.MainActivity'
    } else {
        & flutter.bat pub get
        if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency setup failed.' }
        & flutter.bat run --no-resident -d $serial "--dart-define=BOOK_LENDING_API_URL=http://10.0.2.2:$port"
    }
    if ($LASTEXITCODE -ne 0) { throw 'Could not start the Android app.' }
    if ($server) { [void](Read-Host 'Keep this window open. Press Enter to stop this Laravel instance') }
} finally {
    if ($server -and !$server.HasExited) { Stop-Process -Id $server.Id }
}
