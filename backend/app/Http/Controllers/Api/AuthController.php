<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\EchangeCodeRequest;
use App\Models\Utilisateur;
use App\Services\ConnexionKeycloak;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    /**
     * Echanger le code de connexion contre un jeton.
     *
     * Derniere etape de la connexion Keycloak : l'appli envoie le code recu dans le deep link
     * et recoit son jeton Sanctum. Le code ne marche qu'une fois et seulement pendant 60 secondes.
     * Le role sert a l'appli pour afficher le bon accueil.
     *
     * 401 si le code est inconnu, expire ou deja utilise, 403 si le compte a ete suspendu ou banni,
     * 429 apres 10 essais en une minute.
     *
     * @unauthenticated
     */
    public function token(EchangeCodeRequest $request, ConnexionKeycloak $connexion): JsonResponse
    {
        $utilisateur = $connexion->echangerCode($request->validated('code'));

        if ($utilisateur === null) {
            return response()->json(['message' => 'Code de connexion invalide ou expiré.'], 401);
        }

        // le compte a pu etre banni entre le retour de keycloak et cet appel
        if (! $utilisateur->estActif()) {
            return response()->json(['message' => 'Votre compte est suspendu ou banni.'], 403);
        }

        // un jeton par appareil : on remplace l'ancien s'il y en avait un
        $appareil = $request->validated('appareil', 'mobile');
        $utilisateur->tokens()->where('name', $appareil)->delete();

        $minutes = config('sanctum.expiration');
        $expireLe = $minutes ? now()->addMinutes((int) $minutes) : null;
        $jeton = $utilisateur->createToken($appareil, ['*'], $expireLe);

        return response()->json([
            'token' => $jeton->plainTextToken,
            'type' => 'Bearer',
            'expire_le' => $expireLe?->toIso8601String(),
            'role' => $utilisateur->role_utilisateur,
        ]);
    }

    /**
     * Se deconnecter.
     *
     * Supprime le jeton de cet appareil (les autres telephones du membre restent connectes).
     * Renvoie aussi l'adresse de deconnexion de Keycloak : l'appli l'ouvre dans le navigateur integre
     * pour fermer la session Keycloak, sinon la prochaine connexion se ferait sans mot de passe.
     *
     * 401 sans jeton valide.
     */
    public function logout(Request $request, ConnexionKeycloak $connexion): JsonResponse
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // seulement le jeton envoye avec cette requete
        $utilisateur->currentAccessToken()->delete();

        return response()->json([
            'message' => 'Vous êtes déconnecté.',
            'keycloak_logout_url' => $connexion->adresseDeconnexionKeycloak(),
        ]);
    }
}
