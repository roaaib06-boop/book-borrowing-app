@echo off
setlocal
cd /d "%~dp0backend"
set "PATH=C:\xampp\php;%PATH%"
set "APP_SHOWCASE=false"
set "APP_DEBUG=false"
set "APP_CONFIG_CACHE=bootstrap/cache/laptop-config.php"
set "APP_ROUTES_CACHE=bootstrap/cache/laptop-routes.php"
if not exist ".env" copy ".env.example" ".env" >nul
if not exist "vendor\autoload.php" call composer install --prefer-dist --no-interaction
if not exist "vendor\autoload.php" goto :failed
findstr /r "^APP_KEY=.." .env >nul
if errorlevel 1 (
  php artisan key:generate || goto :failed
)
if not exist "database\database.sqlite" type nul > "database\database.sqlite"
php artisan migrate --no-interaction || goto :failed
php artisan library:sms-status
if /I "%~1"=="--prepare" exit /b 0
if /I "%~1"=="--check" exit /b %errorlevel%
if not errorlevel 1 goto :ready
echo Configure the existing gateway in backend\.env or use SMSGate for this session.
choice /C YN /M "Enter SMSGate credentials for this session only"
if errorlevel 2 goto :ready
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $name=Read-Host 'SMSGate username'; $secret=Read-Host 'SMSGate password' -AsSecureString; if ([string]::IsNullOrWhiteSpace($name) -or $secret.Length -eq 0) { exit 1 }; Start-Process 'http://127.0.0.1:8137/dashboard'; $env:LENDING_SMS_DRIVER='smsgate'; $env:SMSGATE_USERNAME=$name; $env:SMSGATE_PASSWORD=([System.Net.NetworkCredential]::new('', $secret)).Password; php -S 127.0.0.1:8137 -t public; exit $LASTEXITCODE"
if errorlevel 1 goto :failed
exit /b
:ready
echo Reader     http://127.0.0.1:8137/
echo Dashboard  http://127.0.0.1:8137/dashboard
start "" "http://127.0.0.1:8137/dashboard"
php -S 127.0.0.1:8137 -t public
exit /b
:failed
echo Check PHP, Composer and the message above.
pause
exit /b 1
