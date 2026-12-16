<?php

return [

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

    'keycloak' => [
        'base_url' => env('KEYCLOAK_BASE_URL', 'http://keycloak:8080'),
        'public_url' => env('KEYCLOAK_PUBLIC_URL', 'http://localhost:8080'),
        'realms' => env('KEYCLOAK_REALM', 'covoitcampus'),
        'client_id' => env('KEYCLOAK_CLIENT_ID'),
        'client_secret' => env('KEYCLOAK_CLIENT_SECRET'),
        'redirect' => env('KEYCLOAK_REDIRECT_URI'),
        // deep link de l'appli ou on revient apres la connexion
        'app_redirect' => env('KEYCLOAK_APP_REDIRECT', 'covoitcampus://auth'),
    ],

    // calcul d'itineraire (TS22, CGT V2 parties 3.5 et 9.4)
    // par defaut le serveur public de demonstration : a remplacer par un serveur osrm du projet en production
    'osrm' => [
        'url' => env('OSRM_URL', 'https://router.project-osrm.org'),
        'profil' => env('OSRM_PROFIL', 'driving'),
        // attente maximum d'osrm (en secondes) avant de repondre 503
        'delai' => (int) env('OSRM_DELAI', 5),
    ],

    // suggestions d'adresses : API de geocodage de l'IGN, gratuite et sans cle (TS21, CGT V2 partie 3.5)
    'geocodage' => [
        'url' => env('GEOCODAGE_URL', 'https://data.geopf.fr/geocodage'),
        // departements cherches en premier, separes par des virgules : Pyrenees-Atlantiques et Landes
        'departements' => env('GEOCODAGE_DEPARTEMENTS', '64,40'),
        // point de reference : Bayonne, entre les campus partenaires
        'latitude' => (float) env('GEOCODAGE_LATITUDE', 43.4929),
        'longitude' => (float) env('GEOCODAGE_LONGITUDE', -1.4748),
        // attente maximum de l'ign (en secondes) avant de repondre 503
        'delai' => (int) env('GEOCODAGE_DELAI', 3),
    ],

];
