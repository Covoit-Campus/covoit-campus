<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Str;

class DevController extends Controller
{
    /**
     * Donne directement un jeton Sanctum pour un utilisateur de test,
     * pour tester l'appli sur l'emulateur sans passer par Keycloak.
     * La route n'existe pas en preprod/prod (voir routes/api.php).
     *
     * TODO : passer sur la table utilisateur quand TS03 sera fusionnee
     *
     * @return JsonResponse le jeton et l'utilisateur de test
     */
    public function login(): JsonResponse
    {
        $user = User::firstOrCreate(
            ['email' => 'test@etud.univ-pau.fr'],
            ['name' => 'Utilisateur Test', 'password' => Str::random(32)],
        );

        $token = $user->createToken('dev')->plainTextToken;

        return response()->json([
            'token' => $token,
            'utilisateur' => [
                'id' => $user->id,
                'nom' => $user->name,
                'email' => $user->email,
            ],
        ]);
    }
}
