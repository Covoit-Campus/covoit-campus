<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProfilResource;
use App\Models\Utilisateur;
use Illuminate\Http\Request;

class ProfilController extends Controller
{
    /**
     * Consulter son profil.
     *
     * Renvoie le profil du membre connecte avec son universite, son campus et ses voitures.
     * Sert a l'ecran Profil de l'appli (US04, maquettes 12 a 14).
     *
     * @return ProfilResource 200 avec le profil, 401 sans jeton valide
     */
    public function show(Request $request): ProfilResource
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // les trois relations sont chargees ici en une fois (une requete par relation, pas de N+1)
        $utilisateur->load(['universite', 'campus', 'voitures']);

        return new ProfilResource($utilisateur);
    }
}
