<?php

use App\Http\Controllers\Api\DevController;
use App\Http\Controllers\Api\HealthController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('/health', HealthController::class);

    // route de test, existe seulement en local (et pour phpunit), jamais en preprod/prod
    if (app()->environment(['local', 'testing'])) {
        Route::post('/dev/login', [DevController::class, 'login']);
    }

    Route::get('/user', fn (Request $request) => $request->user())->middleware('auth:sanctum');
});
