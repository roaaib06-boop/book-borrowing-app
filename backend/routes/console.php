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
