<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MonTrajetResource;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class MesTrajetsController extends Controller
{
    // US09 : la liste est paginee par 20
    const PAR_PAGE = 20;

    /**
     * Consulter ses trajets.
     *
     * Renvoie les trajets publies par le membre connecte, et seulement les siens (US09, maquette 33).
     * Les trajets a venir sont en haut, du plus proche au plus lointain. Les trajets passes, termines
     * ou annules suivent, du plus recent au plus ancien. 20 trajets par page (?page=2 pour la suite).
     * Une liste vide n'est pas une erreur : l'appli affiche alors « Publier un trajet » (A1).
     *
     * @return AnonymousResourceCollection<MonTrajetResource> 200 avec la page demandee, 401 sans jeton valide
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();
        $maintenant = now();

        $trajets = $utilisateur->trajets()
            // 0 = a venir (publie et pas encore parti), 1 = tout le reste
            ->orderByRaw(
                'CASE WHEN statut_trajet = ? AND date_heure_depart >= ? THEN 0 ELSE 1 END',
                [Trajet::STATUT_PUBLIE, $maintenant],
            )
            // a venir : le plus proche d'abord (la colonne vaut null pour les autres)
            ->orderByRaw(
                'CASE WHEN statut_trajet = ? AND date_heure_depart >= ? THEN date_heure_depart END ASC',
                [Trajet::STATUT_PUBLIE, $maintenant],
            )
            // le reste : le plus recent d'abord
            ->orderByDesc('date_heure_depart')
            ->orderByDesc('id_trajet')
            ->paginate(self::PAR_PAGE);

        return MonTrajetResource::collection($trajets);
    }
}
