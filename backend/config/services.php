<?php

return [
    'lending_sms' => [
        'url' => env('LENDING_SMS_URL'),
        'key' => env('LENDING_SMS_KEY'),
        'local_phones' => env('LENDING_LOCAL_OTP_PHONES'),
        'local_code' => env('LENDING_LOCAL_OTP_CODE'),
    ],

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

    'sms' => [
    'url'                => env('SMS_API_URL'),
    'key'                => env('SMS_API_KEY'),
    'apple_review_phone' => env('APPLE_REVIEW_PHONE'),
    'apple_static_otp'   => env('APPLE_STATIC_OTP'),
    'fcm_device_token'   => env('FCM_DEVICE_TOKEN'),
],

];
