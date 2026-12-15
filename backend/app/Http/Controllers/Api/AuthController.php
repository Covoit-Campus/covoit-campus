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
        $code = $request->validated('code');
        $utilisateur = $connexion->echangerCode($code);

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
        $jeton->accessToken->forceFill(['jeton_keycloak' => $connexion->reprendreJetonKeycloak($code)])->save();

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
     * Ferme aussi la session Keycloak de cette connexion, sinon la prochaine se ferait sans mot de passe.
     * keycloak_logout_url reste renvoyee pour un client qui voudrait la fermer lui-meme dans un navigateur.
     *
     * 401 sans jeton valide.
     */
    public function logout(Request $request, ConnexionKeycloak $connexion): JsonResponse
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // seulement le jeton envoye avec cette requete
        $jeton = $utilisateur->currentAccessToken();
        $jetonKeycloak = $jeton->getAttribute('jeton_keycloak');
        $jeton->delete();

        if ($jetonKeycloak !== null) {
            $connexion->fermerSessionKeycloak($jetonKeycloak);
        }

        return response()->json([
            'message' => 'Vous êtes déconnecté.',
            'keycloak_logout_url' => $connexion->adresseDeconnexionKeycloak(),
        ]);
    }
}
