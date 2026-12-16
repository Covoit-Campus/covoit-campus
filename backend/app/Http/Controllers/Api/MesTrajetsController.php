<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MonTrajetResource;
use App\Models\Reservation;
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
     * Chaque trajet donne aussi le campus de depart et d'arrivee s'il y en a un, et les passagers
     * acceptes (prenom et photo des 3 premiers) pour les bulles de la carte (maquette 33).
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
            // campus et passagers acceptes charges en une fois pour toute la page (pas de N+1)
            ->with([
                'campusDepart:id_campus,nom_campus',
                'campusArrivee:id_campus,nom_campus',
                'reservations' => fn ($requete) => $requete
                    ->where('statut_reservation', Reservation::STATUT_ACCEPTEE)
                    // les premiers acceptes d'abord, toujours dans le meme ordre
                    ->orderBy('id_reservation')
                    ->with('passager:id_utilisateur,prenom,photo_url'),
            ])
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
