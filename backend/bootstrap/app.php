<?php

use App\Exceptions\AdressesIndisponiblesException;
use App\Exceptions\ItineraireIndisponibleException;
use App\Http\Middleware\CompteActif;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'compte.actif' => CompteActif::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        // format commun des erreurs de l'api : {"message": "..."} (+ "errors" pour les 422)
        $exceptions->render(function (Throwable $e, Request $request) {
            if (! $request->is('api/*')) {
                return null;
            }

            if ($e instanceof ValidationException) {
                return response()->json([
                    'message' => 'Les données envoyées sont invalides.',
                    'errors' => $e->errors(),
                ], 422);
            }

            $status = 500;
            $headers = [];
            if ($e instanceof AuthenticationException) {
                $status = 401;
            } elseif ($e instanceof HttpExceptionInterface) {
                $status = $e->getStatusCode();
                $headers = $e->getHeaders();
            }

            $messages = [
                401 => 'Vous devez être connecté.',
                403 => 'Action non autorisée.',
                404 => 'Ressource introuvable.',
                405 => 'Méthode non autorisée.',
                409 => 'Conflit avec les données existantes.',
                429 => 'Trop de requêtes, réessayez plus tard.',
                500 => 'Erreur interne du serveur.',
                503 => 'Service indisponible.',
            ];
            $message = $messages[$status] ?? 'Erreur.';

            // pour les erreurs metier (ex : abort(409, 'Plus de place')) on garde notre message
            if (in_array($status, [400, 409]) && $e->getMessage() !== '') {
                $message = $e->getMessage();
            }

            // message lisible quand osrm (TS22) ou l'ign (TS21) est indisponible
            if ($e instanceof ItineraireIndisponibleException || $e instanceof AdressesIndisponiblesException) {
                $message = $e->getMessage();
            }

            $reponse = ['message' => $message];
            if ($status === 500 && config('app.debug')) {
                $reponse['debug'] = $e->getMessage();
            }

            return response()->json($reponse, $status, $headers);
        });
    })->create();
