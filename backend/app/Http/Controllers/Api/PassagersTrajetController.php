<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\PassagerResource;
use App\Models\Reservation;
use App\Models\Trajet;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Gate;

class PassagersTrajetController extends Controller
{
    /**
     * Consulter les passagers d'un trajet.
     *
     * Reserve au conducteur du trajet (scenario 3.5.42, US42). Seules les reservations acceptees
     * sont listees, dans l'ordre ou elles ont ete faites : prenom, nom, photo, nombre de places et
     * point de rendez-vous (null si le passager monte au depart). Le champ note vaut null jusqu'a
     * la notation (V2). Une liste vide n'est pas une erreur.
     *
     * @param  Trajet  $trajet  identifiant du trajet
     * @return AnonymousResourceCollection<PassagerResource> 200 avec les passagers, 401 sans jeton valide,
     *                                                       403 si le membre n'est pas le conducteur, 404 si le trajet n'existe pas
     */
    public function __invoke(Trajet $trajet): AnonymousResourceCollection
    {
        Gate::authorize('voirPassagers', $trajet);

        $reservations = $trajet->reservations()
            ->where('statut_reservation', Reservation::STATUT_ACCEPTEE)
            // passager et point de rendez-vous charges en une fois (pas de N+1)
            ->with([
                'passager:id_utilisateur,prenom,nom,photo_url',
                'pointRendezVous:id_point_rdv,adresse_point,ordre_passage,heure_passage',
            ])
            ->orderBy('id_reservation')
            ->get();

        return PassagerResource::collection($reservations);
    }
}
