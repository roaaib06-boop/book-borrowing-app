<?php

use Illuminate\Support\Facades\Route;

Route::view('/', 'library')->name('library');
Route::view('/dashboard', 'dashboard')->name('dashboard');

Route::get('/dashboard-assets/{file}', function (string $file) {
    abort_unless(in_array($file, ['library', 'Tajawal-Regular', 'Tajawal-Bold', 'Amiri-Regular'], true), 404);
    $file .= $file === 'library' ? '.png' : '.ttf';
    $folder = $file === 'library.png' ? 'assets/' : 'assets/fonts/';
    return response(file_get_contents(base_path('../'.$folder.$file)), 200, [
        'Content-Type' => $folder === 'assets/' ? 'image/png' : 'font/ttf',
        'Cache-Control' => 'public, max-age=86400',
    ]);
});
