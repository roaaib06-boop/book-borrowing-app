<?php

use App\Models\User;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Schedule::call(fn () => \App\Models\Otp::where('expires_at', '<', now())->delete())->hourly();

// Promote only an existing verified account from the server console.
Artisan::command('library:owner {phone}', function () {
    $user = User::where('phone', $this->argument('phone'))->whereNotNull('phone_verified_at')->firstOrFail();
    if ($this->confirm('Grant owner access to '.$user->name.'?')) {
        $user->update(['role' => 'owner']);
        $user->tokens()->delete();
        $this->info('Access updated. Sign in again.');
    }
});

// Validate settings without transmitting a message or printing secrets.
Artisan::command('library:sms-status', function () {
    if (!app(\App\Services\OtpService::class)->configured()) {
        $this->warn('SMS settings are missing or disabled. No message sent.');
        return 1;
    }
    $this->info('SMS settings present. Delivery has not been tested.');
    return 0;
});
