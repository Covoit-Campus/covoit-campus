<?php

use App\Http\Controllers\Api\AdresseController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CampusController;
use App\Http\Controllers\Api\DevController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\ItineraireController;
use App\Http\Controllers\Api\ItineraireTrajetController;
use App\Http\Controllers\Api\MesReservationsController;
use App\Http\Controllers\Api\MesTrajetsController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\PassagersTrajetController;
use App\Http\Controllers\Api\ProfilController;
use App\Http\Controllers\Api\ReservationController;
use App\Http\Controllers\Api\TrajetController;
use App\Http\Controllers\Api\VoitureController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', HealthController::class);

    // liste des campus, publique car la recherche marche aussi sans connexion
    Route::get('/campus', [CampusController::class, 'index']);

    // recherche de trajets, publique : sans jeton les infos du conducteur sont masquees (TS31)
    Route::get('/trajets', [TrajetController::class, 'index']);

    // suggestions pendant la saisie d'une adresse (TS21), publiques car la recherche marche aussi
    // sans connexion (TS32) ; 60 appels par minute par membre, ou par adresse IP sans jeton
    Route::get('/adresses', [AdresseController::class, 'index'])->middleware('throttle:adresses');

    // routes de connexion, limitees a 10 appels par minute (429 au dela)
    Route::middleware('throttle:authentification')->group(function () {
        Route::post('/auth/token', [AuthController::class, 'token']);

        // route de test, existe seulement en local (et pour phpunit), jamais en preprod/prod
        if (app()->environment(['local', 'testing'])) {
            Route::post('/dev/login', [DevController::class, 'login']);
        }
    });

    // la deconnexion marche meme si le compte a ete suspendu entre-temps
    Route::post('/auth/logout', [AuthController::class, 'logout'])->middleware('auth:sanctum');

    // routes reservees aux membres connectes dont le compte est actif
    Route::middleware(['auth:sanctum', 'compte.actif'])->group(function () {
        // topic_push : topic FCM du membre (TS40), donne seulement a lui-meme
        Route::get('/user', fn (Request $request) => [
            ...$request->user()->toArray(),
            'topic_push' => $request->user()->identifiant_keycloak,
        ]);
        Route::get('/me', [ProfilController::class, 'show']);
        Route::patch('/me', [ProfilController::class, 'update']);
        Route::get('/me/trajets', [MesTrajetsController::class, 'index']);
        // reservations du membre (passager), a venir d'abord (TS51)
        Route::get('/me/reservations', [MesReservationsController::class, 'index']);
        // notifications du membre, marquees lues une fois renvoyees (TS39)
        Route::get('/notifications', [NotificationController::class, 'index']);
        Route::post('/voitures', [VoitureController::class, 'store']);
        Route::get('/voitures/{plaque}', [VoitureController::class, 'show']);
        Route::post('/trajets', [TrajetController::class, 'store']);
        Route::get('/trajets/{trajet}', [TrajetController::class, 'show'])->whereNumber('trajet');
        // modification par le conducteur seulement (TS27)
        Route::patch('/trajets/{trajet}', [TrajetController::class, 'update'])->whereNumber('trajet');
        // annulation par le conducteur avec une raison (TS29)
        Route::post('/trajets/{trajet}/annulation', [TrajetController::class, 'annuler'])->whereNumber('trajet');
        // passagers acceptes d'un trajet, pour son conducteur seulement (TS37)
        Route::get('/trajets/{trajet}/passagers', PassagersTrajetController::class)->whereNumber('trajet');
        // demande de reservation d'un passager (TS41)
        Route::post('/trajets/{trajet}/reservations', [ReservationController::class, 'store'])->whereNumber('trajet');
        // itineraire d'un trajet pour la carte, trace calcule une seule fois (TS35)
        Route::get('/trajets/{trajet}/itineraire', ItineraireTrajetController::class)->whereNumber('trajet');
        // apercu d'itineraire sans enregistrement (TS22)
        Route::post('/itineraires', ItineraireController::class);
    });
});
