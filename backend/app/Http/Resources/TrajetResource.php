<?php

namespace App\Http\Resources;

use App\Models\PointRendezVous;
use App\Models\Trajet;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Le detail d'un trajet tel que l'appli le recoit (GET /api/v1/trajets/{id}, US15).
 *
 * Champs listes a la main (ecoconception) : rien sur les reservations ni sur les autres passagers.
 * Le controleur charge les relations avant (pas de requetes N+1).
 *
 * @mixin Trajet
 */
class TrajetResource extends JsonResource
{
    /**
     * Vrai si le membre connecte peut voir la plaque (calcule par le controleur).
     */
    public bool $plaqueVisible = false;

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $utilisateur = $request->user();

        return [
            'id_trajet' => $this->id_trajet,
            'statut_trajet' => $this->statut_trajet,
            'date_heure_depart' => $this->date_heure_depart->toIso8601String(),
            'date_heure_arrivee' => $this->date_heure_arrivee->toIso8601String(),
            'depart' => [
                'adresse' => $this->adresse_depart,
                'ville' => $this->ville_depart,
                'latitude' => (float) $this->latitude_depart,
                'longitude' => (float) $this->longitude_depart,
                'campus' => $this->campusDepart?->nom_campus,
            ],
            'arrivee' => [
                'adresse' => $this->adresse_arrivee,
                'ville' => $this->ville_arrivee,
                'latitude' => (float) $this->latitude_arrivee,
                'longitude' => (float) $this->longitude_arrivee,
                'campus' => $this->campusArrivee?->nom_campus,
            ],
            'distance_km' => (float) $this->distance_km,
            'duree_estimee_minutes' => $this->duree_estimee_minutes,
            'nb_places_passagers_proposees' => $this->nb_places_passagers_proposees,
            'nb_places_passagers_libres' => $this->nb_places_passagers_libres,
            'nb_arrets' => $this->nb_arrets,
            // deja tries par ordre de passage (relation du modele)
            'points_rendez_vous' => $this->pointsRendezVous->map(fn (PointRendezVous $point) => [
                'id_point_rdv' => $point->id_point_rdv,
                'ordre_passage' => $point->ordre_passage,
                'adresse' => $point->adresse_point,
                'latitude' => (float) $point->latitude_point,
                'longitude' => (float) $point->longitude_point,
                'heure_passage' => $point->heure_passage?->toIso8601String(),
            ])->all(),
            'conducteur' => [
                'id_utilisateur' => $this->conducteur->id_utilisateur,
                'prenom' => $this->conducteur->prenom,
                'nom' => $this->conducteur->nom,
                'photo_url' => ProfilResource::adressePhoto($this->conducteur->photo_url),
            ],
            'voiture' => [
                // comme dans la TS18 : la plaque n'est pas donnee a tout le monde (voir le controleur)
                'plaque_immatriculation' => $this->when($this->plaqueVisible, $this->voiture->plaque_immatriculation),
                'marque' => $this->voiture->marque,
                'modele' => $this->voiture->modele,
                'couleur' => $this->voiture->couleur,
                'nb_places' => $this->voiture->nb_places,
                'vignette_critair' => $this->voiture->vignette_critair,
                'photo_url_voiture' => ProfilResource::adressePhoto($this->voiture->photo_url_voiture),
            ],
            // l'appli affiche « Modifier », « Annuler le trajet » et « Voir les passagers » seulement si vrai
            'est_conducteur' => $utilisateur !== null && $this->estConducteur($utilisateur),
        ];
    }
}
