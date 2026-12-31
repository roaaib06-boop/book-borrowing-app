<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\OtpService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;

class AuthController extends Controller
{
    public function __construct(private OtpService $otpService) {}

    private function phone(Request $request): string
    {
        $input = $request->validate(['phone' => ['required', 'string', 'max:32']])['phone'];
        $number = preg_replace('/[\s().-]/u', '', strtr($input, array_combine(
            preg_split('//u', '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', -1, PREG_SPLIT_NO_EMPTY),
            str_split('01234567890123456789')
        )));
        $number = preg_replace('/^00/', '+', $number);
        abort_unless(preg_match('/^(?:\+[1-9]\d{7,14}|\d{8,15})$/D', $number), 422, 'تحقق من رقم الموبايل.');
        $prefix = config('services.lending_sms.country_code');
        if ($prefix) {
            $international = '+'.ltrim($prefix, '+');
            $local = str_starts_with($number, $international) ? '0'.substr($number, strlen($international)) : $number;
            if (preg_match('/^0[1-9]\d+$/D', $local)) {
                $full = $international.substr($local, 1);
                // Keep accounts originally registered with a local phone number.
                return User::where('phone', $local)->exists() ? $local : $full;
            }
        }
        return $number;
    }

    public function register(Request $request)
    {
        $phone = $this->phone($request);
        $data = $request->validate([
            'name' => ['required', 'string', 'max:100'],
            'password' => ['required', 'string', 'min:8', 'max:72'],
            'role' => ['sometimes', 'in:borrower'],
        ]);
        abort_if(User::where('phone', $phone)->exists(), 422, 'الرقم مسجّل. استخدم تسجيل الدخول.');
        return $this->send($phone, $data);
    }

    public function requestOtp(Request $request)
    {
        return $this->send($this->phone($request));
    }

    private function send(string $phone, ?array $registration = null)
    {
        if (!$this->otpService->configured()) {
            return response()->json(['message' => 'خدمة الرسائل غير مفعّلة في هذه النسخة. تواصل مع إدارة المكتبة.'], 503);
        }
        $key = 'sms:'.hash('sha256', $phone);
        if (!RateLimiter::attempt($key, 1, fn () => true, 60)) {
            return response()->json(['message' => 'انتظر قبل إعادة الإرسال.'], 429)
                ->header('Retry-After', RateLimiter::availableIn($key));
        }
        if (!$this->otpService->send($phone, $registration)) {
            RateLimiter::clear($key);
            return response()->json(['message' => 'تعذّر إرسال الرسالة. تحقق من اتصال خدمة الرسائل.'], 502);
        }
        return response()->json(['message' => 'تم إرسال الرمز.', 'retry_after' => 60], $registration ? 201 : 200);
    }

    public function verifyOtp(Request $request)
    {
        $phone = $this->phone($request);
        $code = $request->validate(['code' => ['required', 'string', 'regex:/^[0-9]{5}$/D']])['code'];
        $key = 'verify:'.hash('sha256', $phone);
        abort_if(RateLimiter::tooManyAttempts($key, 5), 429, 'محاولات كثيرة. أعد المحاولة لاحقًا.');
        RateLimiter::hit($key, 600);
        $result = $this->otpService->verifyOtp($phone, $code);
        if (!$result) {
            return response()->json(['message' => 'رمز التحقق غير صحيح أو منتهي الصلاحية.'], 422);
        }
        RateLimiter::clear($key);
        return response()->json($result);
    }

    public function changePassword(Request $request)
    {
        $user = $request->user();
        $data = $request->validate([
            'current_password' => [$user->needs_password ? 'nullable' : 'required', 'string', 'max:255'],
            'password' => ['required', 'string', 'confirmed', 'min:8', 'max:72', 'different:current_password'],
        ]);
        if (!$user->needs_password && !Hash::check($data['current_password'], $user->password)) {
            return response()->json(['message' => 'كلمة المرور الحالية غير صحيحة.'], 422);
        }
        $user->password = $data['password'];
        $user->needs_password = false;
        $user->save();
        $user->tokens()->where('id', '!=', $user->currentAccessToken()->getKey())->delete();
        return response()->json(['message' => 'تم حفظ كلمة المرور.']);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();
        return response()->json(['message' => 'تم تسجيل الخروج.']);
    }
}
