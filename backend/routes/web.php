<?php

use App\Http\Controllers\Auth\KeycloakController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

// connexion avec keycloak (ouverte dans le navigateur integre de l'appli)
Route::middleware('throttle:authentification')->group(function () {
    Route::get('/auth/keycloak', [KeycloakController::class, 'redirection'])->name('keycloak.redirection');
    Route::get('/auth/keycloak/callback', [KeycloakController::class, 'callback'])->name('keycloak.callback');
});
