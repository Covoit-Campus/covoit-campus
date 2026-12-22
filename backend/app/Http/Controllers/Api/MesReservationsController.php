<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\MaReservationResource;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class MesReservationsController extends Controller
{
    // US17 : la liste est paginee par 20, comme Mes trajets
    const PAR_PAGE = 20;

    /**
     * Consulter ses reservations.
     *
     * Renvoie les reservations du membre connecte (passager), et seulement les siennes (US17,
     * maquettes 61 a 63), quel que soit leur etat : en attente, acceptee, refusee ou annulee.
     * Celles dont le trajet n'est pas encore parti sont en haut, du depart le plus proche au plus
     * lointain. Les passees (trajet parti, termine ou annule) suivent, de la plus recente a la plus
     * ancienne. 20 par page (?page=2 pour la suite). Chaque reservation donne le trajet (lieux,
     * date, heure, conducteur), le nombre de places, le lieu de montee et l'etat.
     * Une liste vide n'est pas une erreur : l'appli affiche alors « Rechercher un trajet » (A1).
     *
     * @return AnonymousResourceCollection<MaReservationResource> 200 avec la page demandee, 401 sans jeton valide
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();
        $maintenant = now();

        $reservations = $utilisateur->reservations()
            ->join('trajet', 'trajet.id_trajet', '=', 'reservation.id_trajet')
            ->select('reservation.*')
            // trajet, campus, conducteur et point de montee charges en une fois pour la page (pas de N+1)
            ->with([
                'trajet.campusDepart:id_campus,nom_campus',
                'trajet.campusArrivee:id_campus,nom_campus',
                'trajet.conducteur:id_utilisateur,prenom,photo_url',
                'pointRendezVous',
            ])
            // 0 = a venir (trajet publie et pas encore parti), 1 = tout le reste
            ->orderByRaw(
                'CASE WHEN trajet.statut_trajet = ? AND trajet.date_heure_depart >= ? THEN 0 ELSE 1 END',
                [Trajet::STATUT_PUBLIE, $maintenant],
            )
            // a venir : le plus proche d'abord (la colonne vaut null pour les autres)
            ->orderByRaw(
                'CASE WHEN trajet.statut_trajet = ? AND trajet.date_heure_depart >= ? THEN trajet.date_heure_depart END ASC',
                [Trajet::STATUT_PUBLIE, $maintenant],
            )
            // passees : la plus recente d'abord
            ->orderByDesc('trajet.date_heure_depart')
            ->orderByDesc('reservation.id_reservation')
            ->paginate(self::PAR_PAGE);

        return MaReservationResource::collection($reservations);
    }
}
