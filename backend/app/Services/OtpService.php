<?php

namespace App\Services;

use App\Models\Otp;
use App\Models\User;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class OtpService
{
    public function configured(): bool
    {
        if (config('app.showcase')) {
            return false;
        }
        $url = config('services.lending_sms.url') ?: config('services.sms.url');
        $key = config('services.lending_sms.key') ?: config('services.sms.key');

        return match (config('services.lending_sms.driver', 'custom')) {
            'smsgate' => filled(config('services.lending_sms.username')) && filled(config('services.lending_sms.password')),
            'custom' => filled($key) && is_string($url) && parse_url($url, PHP_URL_SCHEME) === 'https'
                && filled(parse_url($url, PHP_URL_HOST)),
            default => false,
        };
    }

    // [SMS] All sign-ins use the team's gateway. No phone whitelist or fixed codes.
    public function send(string $phone, ?array $registration = null): bool
    {
        if (!$this->configured()) {
            return false;
        }
        $driver = config('services.lending_sms.driver', 'custom');
        $client = Http::acceptJson()->connectTimeout(3)->timeout(8)->withoutRedirecting();
        $code = (string) random_int(10000, 99999);
        $destination = $phone;
        $prefix = config('services.lending_sms.country_code');
        if ($prefix && preg_match('/^0[1-9]\d+$/D', $phone)) {
            $destination = '+'.ltrim($prefix, '+').substr($phone, 1);
        }

        try {
            $text = "رمز دخول مكتبتك: $code. صالح لعشر دقائق. لا تشاركه.";
            if ($driver === 'smsgate') {
                $username = config('services.lending_sms.username');
                $password = config('services.lending_sms.password');
                $response = $client->withBasicAuth($username, $password)
                    ->post('https://api.sms-gate.app/3rdparty/v1/messages', [
                        'phoneNumbers' => [$destination],
                        'textMessage' => ['text' => $text],
                    ]);
            } elseif ($driver === 'custom') {
                $url = config('services.lending_sms.url') ?: config('services.sms.url');
                $key = config('services.lending_sms.key') ?: config('services.sms.key');
                $response = $client->withHeaders(['Authorization' => $key])
                    ->post($url, ['to' => $destination, 'message' => $text]);
            } else {
                return false;
            }
            if (!$response->successful() || $response->json('success') === false
                || in_array(strtolower((string) $response->json('status')), ['failed', 'error'], true)
                || strtolower((string) $response->json('state')) === 'failed') {
                return false;
            }
        } catch (ConnectionException) {
            return false;
        }

        // A failed resend must not consume the last successfully sent code.
        DB::transaction(function () use ($phone, $code, $registration) {
            Otp::where('phone', $phone)->delete();
            $otp = new Otp();
            $otp->phone = $phone;
            $otp->otp = Hash::make($code);
            $otp->reader_name = $registration['name'] ?? null;
            $otp->reader_password = $registration ? Hash::make($registration['password']) : null;
            $otp->expires_at = now()->addMinutes(10);
            $otp->used = false;
            $otp->save();
        });

        return true;
    }

    // [AUTH] Only a verified phone can create a borrower. Existing roles are preserved.
    public function verifyOtp(string $phone, string $code): ?array
    {
        return DB::transaction(function () use ($phone, $code) {
            $otp = Otp::where('phone', $phone)->where('used', false)
                ->where('expires_at', '>', now())->latest('id')->lockForUpdate()->first();
            if (!$otp || !Hash::check($code, $otp->otp)
                || !Otp::whereKey($otp->id)->where('used', false)->delete()) {
                return null;
            }

            $user = User::firstOrNew(['phone' => $phone]);
            if (!$user->exists) {
                $user->role = 'borrower';
                $user->name = $otp->reader_name ?? 'قارئ';
                $user->needs_password = !$otp->reader_password;
                $user->password = $otp->reader_password ?? Str::random(48);
            }
            $user->phone_verified_at = now();
            $user->save();

            return [
                'token' => $user->createToken('auth_token')->plainTextToken,
                'user' => $user,
            ];
        });
    }
}
