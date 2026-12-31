@echo off
setlocal
cd /d "%~dp0backend"
set "PATH=C:\xampp\php;%PATH%"
set "APP_SHOWCASE=false"
set "APP_DEBUG=false"
if not exist ".env" copy ".env.example" ".env" >nul
if not exist "vendor\autoload.php" call composer install --prefer-dist --no-interaction
if not exist "vendor\autoload.php" goto :failed
findstr /r "^APP_KEY=.." .env >nul
if errorlevel 1 php artisan key:generate
if not exist "database\database.sqlite" type nul > "database\database.sqlite"
php artisan migrate --no-interaction || goto :failed
echo Live SMS requires the gateway credentials in backend\.env
echo Reader     http://127.0.0.1:8137/
echo Dashboard  http://127.0.0.1:8137/dashboard
start "" "http://127.0.0.1:8137/"
php -S 127.0.0.1:8137 -t public
exit /b
:failed
echo Check PHP, Composer and the message above.
pause
exit /b 1
