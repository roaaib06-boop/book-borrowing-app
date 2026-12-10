<?php

namespace App\Services;

use App\Models\Otp;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

class OtpService
{
    public function createOtp(string $phone): string
    {
        $code = $this->localCode($phone) ?? (string) random_int(10000, 99999);

        DB::transaction(function () use ($phone, $code): void {
            Otp::where('phone', $phone)->where('used', false)->update(['used' => true]);
            Otp::create([
                'phone' => $phone,
                'otp' => $code,
                'used' => false,
                'expires_at' => now()->addMinutes(10),
            ]);
        });

        return $code;
    }

    public function attemptSendOtp(string $phone, string $otp): bool
    {
        if ($this->localCode($phone) !== null) {
            return true;
        }

        $url = config('services.lending_sms.url');
        $key = config('services.lending_sms.key');
        if (!is_string($url) || parse_url($url, PHP_URL_SCHEME) !== 'https' || !$key) {
            return false;
        }

        try {
            return Http::withHeaders(['Authorization' => $key])
                ->acceptJson()
                ->timeout(8)
                ->post($url, ['to' => $phone, 'message' => "رمز التحقق الخاص بك: $otp"])
                ->successful();
        } catch (\Illuminate\Http\Client\ConnectionException) {
            return false;
        }
    }

    // [AUTH] Consume an unexpired code once, then issue the session token.
    public function verifyOtp(string $phone, string $code): array|string
    {
        return DB::transaction(function () use ($phone, $code) {
            $otp = Otp::where('phone', $phone)
                ->where('otp', $code)
                ->where('used', false)
                ->where('expires_at', '>', now())
                ->latest('id')
                ->lockForUpdate()
                ->first();

            if (!$otp || !Otp::whereKey($otp->id)->where('used', false)->update(['used' => true])) {
                return __('auth.otp_invalid');
            }

            $user = User::where('phone', $phone)->firstOrFail();

            return [
                'token' => $user->createToken('auth_token')->plainTextToken,
                'user' => $user,
            ];
        });
    }

    private function localCode(string $phone): ?string
    {
        $code = config('services.lending_sms.local_code');
        $phones = explode(',', (string) config('services.lending_sms.local_phones'));

        return app()->environment('local')
            && config('database.default') === 'sqlite'
            && in_array($phone, array_map('trim', $phones), true)
            && is_string($code)
            && preg_match('/^\d{5}$/D', $code)
                ? $code
                : null;
    }
}
