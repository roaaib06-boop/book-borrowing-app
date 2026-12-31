<?php

use Illuminate\Support\Facades\Route;

Route::view('/', 'dashboard');
Route::view('/dashboard', 'dashboard')->name('dashboard');

Route::get('/dashboard-assets/{file}', function (string $file) {
    abort_unless(in_array($file, ['library.png', 'Tajawal-Regular.ttf', 'Tajawal-Bold.ttf', 'Amiri-Regular.ttf'], true), 404);
    $folder = $file === 'library.png' ? 'assets/' : 'assets/fonts/';
    return response()->file(base_path('../'.$folder.$file), ['Cache-Control' => 'public, max-age=86400']);
});
