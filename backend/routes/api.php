<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\LibraryController;
use App\Http\Controllers\Api\CartController;
use Illuminate\Support\Facades\Route;

// Presentation uses a separate database, a local-only flag and non-dialable sample accounts.
if (config('app.showcase')) {
    Route::post('/showcase/{role}', function (\Illuminate\Http\Request $request, string $role) {
        abort_unless(app()->environment('local') && in_array($request->ip(), ['127.0.0.1', '::1'], true)
            && in_array($request->getHost(), ['127.0.0.1', 'localhost'], true)
            && \Illuminate\Support\Facades\DB::connection()->getDriverName() === 'sqlite'
            && \Illuminate\Support\Facades\DB::connection()->getDatabaseName() === database_path('showcase.sqlite'), 404);
        $phone = $role === 'owner' ? 'showcase-library' : 'showcase-reader';
        $user = \App\Models\User::where('phone', $phone)->where('role', $role)->firstOrFail();
        $token = $user->createToken('laptop-presentation', ['*'], now()->addHours(2))->plainTextToken;
        return response()->json(['token' => $token, 'user' => $user]);
    })->whereIn('role', ['owner', 'borrower'])->middleware('throttle:10,1');
} else {
    // [AUTH] Registration and OTP are public. The session token protects writes.
    // المصادقة
    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:12,1');
    Route::post('/auth/request-otp', [AuthController::class, 'requestOtp'])->middleware('throttle:12,1');
    Route::post('/auth/verify-otp', [AuthController::class, 'verifyOtp'])->middleware('throttle:12,1');
}

// [BOOKS] Public reads for the catalog, search, categories, and details.
// التصنيفات والكتب (عرض، بحث، فلترة، تفاصيل)
Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/books', [BookController::class, 'index']);
Route::get('/books/{book}', [BookController::class, 'show']);

// المسارات المحمية بالتوكن
Route::middleware('auth:sanctum')->group(function () {
    Route::get('/auth/me', fn (\Illuminate\Http\Request $request) => ['user' => $request->user()]);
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
    Route::patch('/categories/{category}', [CategoryController::class, 'update']);
    Route::delete('/categories/{category}', [CategoryController::class, 'destroy']);
    Route::post('/categories', [CategoryController::class, 'store']);

    // الكتب (إضافة، تعديل، حذف - للمدير/صاحب المكتبة فقط)
    Route::post('/books', [BookController::class, 'store']);
    Route::put('/books/{book}', [BookController::class, 'update']);
    Route::delete('/books/{book}', [BookController::class, 'destroy']);

    // [ORDERS] Sanctum authenticates the user. The controller checks each action.
    // الطلبات (عرض، إنشاء، تعديل، حذف، تحديث الحالة والدفع)
    Route::get('/orders', [OrderController::class, 'index']);
    Route::post('/orders', [OrderController::class, 'store']);
    Route::get('/orders/{order}', [OrderController::class, 'show']);
    Route::post('/orders/{order}/items/{item}/return', [OrderController::class, 'receiveReturn']);
    Route::post('/orders/{order}/items/{item}/extension', [OrderController::class, 'extension']);
    Route::put('/orders/{order}', [OrderController::class, 'update']);
    Route::delete('/orders/{order}', [OrderController::class, 'destroy']);
    Route::patch('/orders/{order}/status', [OrderController::class, 'updateStatus']);
    Route::patch('/orders/{order}/payment-status', [OrderController::class, 'updatePaymentStatus']);
});
