<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\TrajetResource;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;

class TrajetController extends Controller
{
    /**
     * Consulter le detail d'un trajet.
     *
     * Conducteur, dates, depart, arrivee, points de rendez-vous dans l'ordre, places libres, statut et vehicule.
     * Un trajet annule ou termine est quand meme renvoye : l'appli affiche son statut (scenario 3.5.15, A1).
     * Le champ est_conducteur dit a l'appli si elle affiche les actions du conducteur.
     * La plaque n'est donnee qu'au conducteur et aux passagers acceptes, qui doivent reconnaitre la voiture.
     *
     * @return TrajetResource 200 avec le trajet, 401 sans jeton valide, 403 compte suspendu, 404 trajet inconnu
     */
    public function show(Request $request, Trajet $trajet): TrajetResource
    {
        Gate::authorize('view', $trajet);

        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // toutes les relations en une fois : une requete par relation, quel que soit le nombre de points
        $trajet->load([
            'conducteur:id_utilisateur,prenom,nom,photo_url',
            'voiture',
            'pointsRendezVous',
            'campusDepart:id_campus,nom_campus',
            'campusArrivee:id_campus,nom_campus',
        ]);

        $ressource = new TrajetResource($trajet);
        $ressource->plaqueVisible = $trajet->estConducteur($utilisateur)
            || $trajet->reservations()
                ->where('id_passager', $utilisateur->id_utilisateur)
                ->where('statut_reservation', Reservation::STATUT_ACCEPTEE)
                ->exists();

        return $ressource;
    }
}
