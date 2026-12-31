<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Mailgun, Postmark, AWS and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'mailgun' => [
        'domain' => env('MAILGUN_DOMAIN'),
        'secret' => env('MAILGUN_SECRET'),
        'endpoint' => env('MAILGUN_ENDPOINT', 'api.mailgun.net'),
        'scheme' => 'https',
    ],

    'postmark' => [
        'token' => env('POSTMARK_TOKEN'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    'paystack' => [
        'public_key' => env('PAYSTACK_PUBLIC_KEY'),
        'secret_key' => env('PAYSTACK_SECRET_KEY'),
    ],

    'firebase' => [
        'project_id' => env('FIREBASE_PROJECT_ID'),
        'credentials' => env('FCM_SERVICE_ACCOUNT_PATH'),
    ],

    'chat' => [
        'url' => env('CHAT_SERVER_URL', 'http://127.0.0.1:5001'),
        'key' => env('CHAT_API_KEY'),
    ],

    'laravel' => [
        'api_key' => env('LARAVEL_API_KEY'),
    ],

    'mailtrap-sdk' => [
        'host' => env('MAILTRAP_HOST', 'send.api.mailtrap.io'),
        'apiKey' => env('MAILTRAP_API_KEY', env('MAIL_PASSWORD')),
        'inboxId' => env('MAILTRAP_INBOX_ID'),
    ],

    'google' => [
        // Web Client ID acts as serverClientId / primary audience for mobile ID tokens.
        'client_id' => env('GOOGLE_OAUTH_CLIENT_ID', '718795415484-0m9pq5uslau0gspetu9k8pe595ip0jsk.apps.googleusercontent.com'),
        'allowed_client_ids' => array_filter(array_map('trim', explode(',', env(
            'GOOGLE_OAUTH_ALLOWED_CLIENT_IDS',
            '718795415484-0m9pq5uslau0gspetu9k8pe595ip0jsk.apps.googleusercontent.com,718795415484-0hsiqn8tu7qhaoe7qdt9he4ptfjusiu6.apps.googleusercontent.com,718795415484-hu21fisddap7kl59i5schtot2ubbb62n.apps.googleusercontent.com,718795415484-ri325otdgu4j7ndkmeu9djevfc26a3cs.apps.googleusercontent.com,718795415484-lltb25mufelge3rceub334cqn7ec0vgg.apps.googleusercontent.com'
        )))),
    ],

];
