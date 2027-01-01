@echo off
setlocal
cd /d "%~dp0backend"
set "PATH=C:\xampp\php;%PATH%"
set "APP_SHOWCASE=true"
set "APP_ENV=local"
set "DB_CONNECTION=sqlite"
set "SESSION_DRIVER=database"
set "CACHE_STORE=database"
set "SESSION_COOKIE=waraq_showcase"
set "APP_DEBUG=false"
set "APP_CONFIG_CACHE=bootstrap/cache/laptop-config.php"
set "APP_ROUTES_CACHE=bootstrap/cache/laptop-routes.php"
set "APP_URL=http://127.0.0.1:8138"
where php >nul 2>nul || goto :missing
if not exist ".env" copy ".env.example" ".env" >nul
if not exist "vendor\autoload.php" call composer install --prefer-dist --no-interaction
if not exist "vendor\autoload.php" goto :missing
findstr /r "^APP_KEY=.." .env >nul
if errorlevel 1 (
  php artisan key:generate || goto :failed
)
if not exist "database\showcase.sqlite" type nul > "database\showcase.sqlite"
php artisan migrate --no-interaction || goto :failed
php artisan db:seed --class=ShowcaseSeeder --no-interaction || goto :failed
if /I "%~1"=="--prepare" exit /b 0
if /I "%~1"=="--check" exit /b 0
echo WARAQ - laptop presentation
echo Reader     http://127.0.0.1:8138/
echo Dashboard  http://127.0.0.1:8138/dashboard
echo Leave this window open during the presentation. Press Ctrl+C to stop.
start "" "http://127.0.0.1:8138/dashboard"
start "" "http://127.0.0.1:8138/"
php -S 127.0.0.1:8138 -t public
exit /b
:missing
echo Please install PHP 8.3+ and Composer first.
:failed
echo Could not start Waraq. Read the message above.
pause
exit /b 1
