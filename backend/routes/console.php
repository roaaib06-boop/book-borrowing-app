<?php

use App\Models\User;
use App\Services\StarterCatalog;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Schedule::call(fn () => \App\Models\Otp::where('expires_at', '<', now())->delete())->hourly();

// Promote only an existing verified account from the server console.
Artisan::command('library:owner {phone} {--catalog : Also add the starter books}', function () {
    $user = User::where('phone', $this->argument('phone'))->whereNotNull('phone_verified_at')->first();
    if (!$user) {
        $this->error('Sign in by SMS first. Use the exact number shown under your profile.');
        return 1;
    }
    $catalog = $this->option('catalog');
    $question = 'Grant owner access to '.$user->name.($catalog ? ' and add starter books' : '').'?';
    if ($this->confirm($question)) {
        \Illuminate\Support\Facades\DB::transaction(function () use ($user, $catalog) {
            $user->update(['role' => 'owner']);
            if ($catalog) {
                app(StarterCatalog::class)->addTo($user);
            }
            $user->tokens()->delete();
        });
        $this->info('Access updated. Sign in again.');
    }
    return 0;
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
