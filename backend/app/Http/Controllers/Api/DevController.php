<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Universite;
use App\Models\Utilisateur;
use Illuminate\Http\JsonResponse;

class DevController extends Controller
{
    const EMAIL_TEST = 'test@etud.univ-pau.fr';

    /**
     * Donne directement un jeton Sanctum pour un utilisateur de test,
     * pour tester l'appli sur l'emulateur sans passer par Keycloak.
     * La route n'existe pas en preprod/prod (voir routes/api.php).
     *
     * @return JsonResponse le jeton et l'utilisateur de test, 409 si la base n'a pas ete remplie (db:seed)
     *
     * @unauthenticated
     */
    public function login(): JsonResponse
    {
        $universite = Universite::pourEmail(self::EMAIL_TEST);
        if ($universite === null) {
            abort(409, 'Aucune université pour etud.univ-pau.fr : lancez php artisan db:seed.');
        }

        $utilisateur = Utilisateur::firstOrCreate(
            ['email_universitaire' => self::EMAIL_TEST],
            [
                'identifiant_keycloak' => 'dev-utilisateur-test',
                'type_membre' => Utilisateur::TYPE_ETUDIANT,
                'role_utilisateur' => Utilisateur::ROLE_MEMBRE,
                'statut_compte' => Utilisateur::STATUT_ACTIF,
                'nom' => 'TEST',
                'prenom' => 'Utilisateur',
                'id_universite' => $universite->id_universite,
            ],
        );

        $token = $utilisateur->createToken('dev')->plainTextToken;

        return response()->json([
            'token' => $token,
            'utilisateur' => [
                'id' => $utilisateur->id_utilisateur,
                'nom' => $utilisateur->nom,
                'prenom' => $utilisateur->prenom,
                'email' => $utilisateur->email_universitaire,
                'role_utilisateur' => $utilisateur->role_utilisateur,
                'topic_push' => $utilisateur->identifiant_keycloak,
            ],
        ]);
    }
}
