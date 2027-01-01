<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Hash;

// A local operator may nominate the first owner before the first sign-in.
// The invitation is not an account, a session or an alternative to SMS.
final class FirstOwner
{
    private const KEY = 'waraq:first-owner:pending:v1';

    public static function invite(string $phone): bool
    {
        if (!app()->runningInConsole() || config('app.showcase') ||
            !preg_match('/^\+[1-9]\d{7,14}$/D', $phone) ||
            User::whereRole('owner')->exists() || User::wherePhone($phone)->exists()) {
            return false;
        }

        return Cache::put(self::KEY, Hash::make($phone), now()->addHours(24));
    }

    public static function cancel(): void
    {
        Cache::forget(self::KEY);
    }

    // Called only inside the successful OTP transaction while creating a new user.
    public static function claim(string $verifiedPhone): bool
    {
        if (config('app.showcase')) return false;
        $hash = Cache::get(self::KEY);
        if (!$hash || !Hash::check($verifiedPhone, $hash) || User::whereRole('owner')->exists()) {
            return false;
        }

        return Cache::forget(self::KEY);
    }
}
