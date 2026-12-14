<?php

namespace App\Http\Middleware;

use App\Models\Utilisateur;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Bloque un membre suspendu ou banni, meme s'il a encore un jeton valide.
 * A mettre apres auth:sanctum sur toutes les routes des membres connectes.
 */
class CompteActif
{
    public function handle(Request $request, Closure $next): Response
    {
        $utilisateur = $request->user();

        if ($utilisateur instanceof Utilisateur && ! $utilisateur->estActif()) {
            // ses jetons ne doivent plus servir, sur aucun appareil
            $utilisateur->tokens()->delete();

            return response()->json(['message' => 'Votre compte est suspendu ou banni.'], 403);
        }

        return $next($request);
    }
}
