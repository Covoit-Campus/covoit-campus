<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReserverTrajetRequest;
use App\Http\Resources\MaReservationResource;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Services\DemandeReservation;
use Illuminate\Http\JsonResponse;

class ReservationController extends Controller
{
    /**
     * Demander une reservation.
     *
     * Le membre connecte demande une ou plusieurs places sur un trajet (scenario 3.5.16, US16).
     * id_point_rdv est le point de rendez-vous ou il monte, a omettre s'il monte au depart.
     * La demande est « en attente » : les places libres du trajet ne changent pas tant que le
     * conducteur n'a pas accepte. Le conducteur recoit une notification.
     *
     * @param  Trajet  $trajet  identifiant du trajet
     * @return JsonResponse 201 avec la reservation (meme format que Mes reservations), 401 sans jeton valide,
     *                      403 pour le conducteur du trajet (A4), 404 trajet inconnu,
     *                      409 trop de places demandees (A2), demande deja en cours (A3),
     *                      trajet annule, termine ou deja parti, 422 champ invalide
     */
    public function store(ReserverTrajetRequest $request, Trajet $trajet, DemandeReservation $demande): JsonResponse
    {
        /** @var Utilisateur $passager */
        $passager = $request->user();

        $reservation = $demande->demander(
            $passager,
            $trajet,
            $request->integer('nb_places_reservees'),
            $request->filled('id_point_rdv') ? $request->integer('id_point_rdv') : null,
        );
        $reservation->load([
            'trajet.campusDepart:id_campus,nom_campus',
            'trajet.campusArrivee:id_campus,nom_campus',
            'trajet.conducteur:id_utilisateur,prenom,photo_url',
            'pointRendezVous',
        ]);

        return (new MaReservationResource($reservation))->response()->setStatusCode(201);
    }
}
