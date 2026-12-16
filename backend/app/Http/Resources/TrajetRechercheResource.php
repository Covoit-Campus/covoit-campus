<?php

namespace App\Http\Resources;

use App\Models\Campus;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/**
 * Un trajet dans les resultats de recherche (TS31).
 *
 * Sans jeton : lieux, date, heure et places libres seulement. Avec le jeton d'un membre actif :
 * en plus l'identifiant du trajet (pour ouvrir son detail) et le conducteur (identifiant, prenom, photo).
 * L'adresse precise n'est jamais donnee ici.
 *
 * @mixin Trajet
 */
class TrajetRechercheResource extends JsonResource
{
    /**
     * Vrai si la requete vient d'un membre connecte dont le compte est actif.
     * La route est publique : le jeton est lu sans etre exige.
     */
    public static function membreConnecte(Request $request): bool
    {
        $membre = $request->user('sanctum');

        return $membre instanceof Utilisateur && $membre->statut_compte === Utilisateur::STATUT_ACTIF;
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $connecte = self::membreConnecte($request);

        return [
            'id_trajet' => $this->when($connecte, $this->id_trajet),
            'ville_depart' => $this->ville_depart,
            'campus_depart' => self::nomCampus($this->campusDepart),
            'ville_arrivee' => $this->ville_arrivee,
            'campus_arrivee' => self::nomCampus($this->campusArrivee),
            'date_heure_depart' => self::iso($this->date_heure_depart),
            'date_heure_arrivee' => self::iso($this->date_heure_arrivee),
            'nb_places_passagers_libres' => $this->nb_places_passagers_libres,
            'conducteur' => $this->when($connecte, fn () => [
                'id_utilisateur' => $this->conducteur->id_utilisateur,
                'prenom' => $this->conducteur->prenom,
                'photo_url' => ProfilResource::adressePhoto($this->conducteur->photo_url),
            ]),
        ];
    }

    // date au format ISO 8601 (ex : 2026-12-20T08:15:00+01:00)
    private static function iso(\DateTimeInterface|string $date): string
    {
        return Carbon::parse($date)->toIso8601String();
    }

    private static function nomCampus(?Campus $campus): ?string
    {
        return $campus === null ? null : $campus->nom_campus;
    }
}
