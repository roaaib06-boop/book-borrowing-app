<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\LibraryController;
use App\Http\Controllers\Api\CartController;
use Illuminate\Support\Facades\Route;

// [AUTH] Registration and OTP are public. The session token protects writes.
// المصادقة
Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:12,1');
Route::post('/auth/request-otp', [AuthController::class, 'requestOtp'])->middleware('throttle:12,1');
Route::post('/auth/verify-otp', [AuthController::class, 'verifyOtp'])->middleware('throttle:12,1');

// [BOOKS] Public reads for the catalog, search, categories, and details.
// التصنيفات والكتب (عرض، بحث، فلترة، تفاصيل)
Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/books', [BookController::class, 'index']);
Route::get('/books/{book}', [BookController::class, 'show']);

// المسارات المحمية بالتوكن
Route::middleware('auth:sanctum')->group(function () {
    Route::patch('/auth/password', [AuthController::class, 'changePassword'])->middleware('throttle:6,1');
    Route::get('/inventory', [BookController::class, 'inventory']);
    Route::get('/cart', [CartController::class, 'index']);
    Route::put('/cart/{book}', [CartController::class, 'put']);
    Route::delete('/cart/{book}', [CartController::class, 'remove'])->whereNumber('book');

    Route::get('/favorites', [LibraryController::class, 'favorites']);
    Route::put('/favorites/{book}', [LibraryController::class, 'save']);
    Route::delete('/favorites/{book}', [LibraryController::class, 'remove']);
    Route::get('/report', [LibraryController::class, 'report']);
    Route::get('/alerts', [LibraryController::class, 'alerts']);

    Route::post('/auth/logout', [AuthController::class, 'logout']);

    // التصنيفات
    Route::post('/categories', [CategoryController::class, 'store']);

    // الكتب (إضافة، تعديل، حذف - للمدير/صاحب المكتبة فقط)
    Route::post('/books', [BookController::class, 'store']);
    Route::put('/books/{book}', [BookController::class, 'update']);
    Route::delete('/books/{book}', [BookController::class, 'destroy']);

    // [ORDERS] Sanctum authenticates the user. The controller checks each action.
    // الطلبات (عرض، إنشاء، تعديل، حذف، تحديث الحالة والدفع)
    Route::get('/orders', [OrderController::class, 'index']);
    Route::post('/orders', [OrderController::class, 'store']);
    Route::put('/orders/{order}', [OrderController::class, 'update']);
    Route::delete('/orders/{order}', [OrderController::class, 'destroy']);
    Route::patch('/orders/{order}/status', [OrderController::class, 'updateStatus']);
    Route::patch('/orders/{order}/payment-status', [OrderController::class, 'updatePaymentStatus']);
});
