<?php

use App\Http\Controllers\Api\DevController;
use App\Http\Controllers\Api\HealthController;
use App\Http\Controllers\Api\ProfilController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', HealthController::class);

    // route de test, existe seulement en local (et pour phpunit), jamais en preprod/prod
    if (app()->environment(['local', 'testing'])) {
        Route::post('/dev/login', [DevController::class, 'login']);
    }

    Route::get('/user', fn (Request $request) => $request->user())->middleware('auth:sanctum');

    // routes reservees aux membres connectes
    // le middleware "compte actif" arrivera avec TS07, il faudra l'ajouter a ce groupe
    Route::middleware('auth:sanctum')->group(function () {
        Route::get('/me', [ProfilController::class, 'show']);
    });
});
