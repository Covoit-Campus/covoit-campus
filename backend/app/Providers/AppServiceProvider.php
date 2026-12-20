<?php

namespace App\Providers;

use App\Socialite\KeycloakProvider;
use Dedoc\Scramble\Scramble;
use Dedoc\Scramble\Support\Generator\OpenApi;
use Dedoc\Scramble\Support\Generator\SecurityScheme;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use SocialiteProviders\Manager\SocialiteWasCalled;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // ajoute le fournisseur "keycloak" a Socialite
        Event::listen(function (SocialiteWasCalled $event) {
            $event->extendSocialite('keycloak', KeycloakProvider::class);
        });

        // routes de connexion : 10 appels par minute et par adresse ip, 429 au dela
        RateLimiter::for('authentification', function (Request $request) {
            return Limit::perMinute(10)->by($request->ip());
        });

        // suggestions d'adresses : 60 appels par minute par membre, ou par adresse IP sans jeton (route publique, TS32),
        // pour proteger l'api de l'ign (TS21)
        RateLimiter::for('adresses', function (Request $request) {
            return Limit::perMinute(60)->by('adresses:'.($request->user('sanctum')?->getAuthIdentifier() ?? $request->ip()));
        });

        // doc scramble : les routes demandent le jeton sanctum (bouton "Authorize" sur /docs/api)
        Scramble::configure()->withDocumentTransformers(function (OpenApi $openApi) {
            $openApi->secure(SecurityScheme::http('bearer'));
        });
    }
}
