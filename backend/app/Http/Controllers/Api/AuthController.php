<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Services\OtpService;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    public function __construct(private OtpService $otpService)
    {
    }

    /**
     * 1. إنشاء حساب جديد بكافة المعلومات (بما فيها password) وإرسال كود OTP
     */
    public function register(Request $request)
    {
        $data = $request->validate([
            'name'     => ['required', 'string', 'max:100'],
            'phone'    => ['required', 'string', 'min:8', 'max:20', 'unique:users,phone'],
            'password' => ['required', 'string', 'min:6'],
            'role'     => ['required', 'in:borrower,owner,manager'],
        ]);

        $role = $data['role'] === 'manager' ? 'owner' : $data['role'];

        $user = new User();
        $user->name     = $data['name'];
        $user->phone    = $data['phone'];
        $user->password = $data['password'];
        $user->role     = $role;
        $user->save();

        $otp  = $this->otpService->createOtp($user->phone);
        $sent = $this->otpService->attemptSendOtp($user->phone, $otp);

        if (! $sent) {
            return response()->json([
                'message' => __('auth.otp_failed'),
                'user'    => $user,
            ], 502);
        }

        return response()->json([
            'message' => __('auth.register_success') . ' ' . __('auth.otp_sent'),
            'user'    => $user,
        ], 201);
    }

    /**
     * 2. طلب كود OTP لتسجيل الدخول (بالرقم فقط)
     */
    public function requestOtp(Request $request)
    {
        $data = $request->validate([
            'phone' => ['required', 'string', 'exists:users,phone'],
        ]);

        $otp  = $this->otpService->createOtp($data['phone']);
        $sent = $this->otpService->attemptSendOtp($data['phone'], $otp);

        if (! $sent) {
            return response()->json([
                'message' => __('auth.otp_failed'),
            ], 502);
        }

        return response()->json([
            'message' => __('auth.otp_sent'),
        ]);
    }

    /**
     * 3. التحقق من كود OTP وتسجيل الدخول
     */
    public function verifyOtp(Request $request)
    {
        $data = $request->validate([
            'phone' => ['required', 'string'],
            'code'  => ['required', 'string'],
        ]);

        $result = $this->otpService->verifyOtp($data['phone'], $data['code']);

        if (is_string($result)) {
            return response()->json([
                'message' => $result,
            ], 422);
        }

        return response()->json([
            'message' => __('auth.login_success'),
            'token'   => $result['token'],
            'user'    => $result['user'],
        ]);
    }

    /**
     * 4. تسجيل الخروج
     */
    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json([
            'message' => __('auth.logout_success'),
        ]);
    }
}