<?php

namespace App\Services;

use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Modification d'un trajet publie (US10, scenario 3.5.10).
 *
 * Les champs sont deja verifies et completes par ModifierTrajetRequest (A2).
 * Ici : trajet encore modifiable (A4), places deja reservees (A3), creneau du conducteur
 * et nouvel itineraire si un lieu change. La notification des passagers arrive au Sprint 3.
 *
 * @phpstan-type Point array{id_point_rdv?: int|null, adresse_point: string, latitude_point: float|string, longitude_point: float|string}
 */
class ModificationTrajet
{
    const MESSAGE_ANNULE = 'Ce trajet est annulé, il ne peut plus être modifié.';

    const MESSAGE_PARTI = 'Ce trajet est déjà parti, il ne peut plus être modifié.';

    public function __construct(
        private ItineraireService $itineraires,
        private PublicationTrajet $publication,
    ) {}

    /**
     * A4 : 409 si le trajet est annule, termine ou deja parti.
     */
    public static function verifierModifiable(Trajet $trajet): void
    {
        if ($trajet->statut_trajet === Trajet::STATUT_ANNULE) {
            abort(409, self::MESSAGE_ANNULE);
        }
        if ($trajet->statut_trajet !== Trajet::STATUT_PUBLIE || $trajet->date_heure_depart->lessThanOrEqualTo(now())) {
            abort(409, self::MESSAGE_PARTI);
        }
    }

    /**
     * @param  array<string, mixed>  $donnees  donnees validees de ModifierTrajetRequest
     */
    public function modifier(Trajet $trajet, array $donnees): Trajet
    {
        // l'heure peut arriver avec un decalage (+01:00) : la base est en utc
        $depart = Carbon::parse($donnees['date_heure_depart'])->setTimezone((string) config('app.timezone'));

        /** @var list<Point>|null $points null : points de rendez-vous inchanges */
        $points = isset($donnees['points_rendez_vous']) ? array_values($donnees['points_rendez_vous']) : null;
        /** @var list<Point> $etapes */
        $etapes = $points ?? $trajet->pointsRendezVous->map->attributesToArray()->values()->all();

        // verifie avant d'appeler osrm, puis de nouveau sous verrou
        $this->verifierPlacesReservees($trajet, (int) $donnees['nb_places_passagers_proposees']);

        // osrm est appele seulement si la route change (ecoconception) ; panne -> 503, aucune route -> 422
        $itineraire = $this->routeModifiee($trajet, $donnees, $etapes)
            ? $this->itineraires->calculer(
                self::position($donnees['latitude_depart'], $donnees['longitude_depart']),
                self::position($donnees['latitude_arrivee'], $donnees['longitude_arrivee']),
                array_map(fn (array $point) => self::position($point['latitude_point'], $point['longitude_point']), $etapes),
                $depart,
            )
            : null;

        return DB::transaction(function () use ($trajet, $donnees, $depart, $points, $itineraire) {
            // meme verrou que la publication : les creneaux du conducteur sont verifies l'un apres l'autre
            Utilisateur::whereKey($trajet->id_conducteur)->lockForUpdate()->first();
            // verrou sur le trajet : aucune place ne peut etre acceptee pendant le calcul des places libres
            $trajet = Trajet::whereKey($trajet->id_trajet)->lockForUpdate()->firstOrFail();

            self::verifierModifiable($trajet);
            $places = (int) $donnees['nb_places_passagers_proposees'];
            $reservees = $this->verifierPlacesReservees($trajet, $places);

            $ancienDepart = $trajet->date_heure_depart;
            // meme route : le trajet garde sa duree, seules les heures sont decalees
            $arrivee = $itineraire !== null
                ? Carbon::parse((string) $itineraire['date_heure_arrivee'])
                : $depart->copy()->addSeconds((int) $ancienDepart->diffInSeconds($trajet->date_heure_arrivee));

            if (! $depart->equalTo($ancienDepart) || ! $arrivee->equalTo($trajet->date_heure_arrivee)) {
                $this->publication->verifierMaximumDuJour($trajet->id_conducteur, $depart, $trajet);
                $this->publication->verifierCreneauLibre($trajet->id_conducteur, $depart, $arrivee, $trajet);
            }

            $trajet->fill([
                'adresse_depart' => $donnees['adresse_depart'],
                'ville_depart' => $donnees['ville_depart'],
                'latitude_depart' => $donnees['latitude_depart'],
                'longitude_depart' => $donnees['longitude_depart'],
                'id_campus_depart' => $donnees['id_campus_depart'],
                'adresse_arrivee' => $donnees['adresse_arrivee'],
                'ville_arrivee' => $donnees['ville_arrivee'],
                'latitude_arrivee' => $donnees['latitude_arrivee'],
                'longitude_arrivee' => $donnees['longitude_arrivee'],
                'id_campus_arrivee' => $donnees['id_campus_arrivee'],
                'date_heure_depart' => $depart,
                'date_heure_arrivee' => $arrivee,
                'nb_places_passagers_proposees' => $places,
                'nb_places_passagers_libres' => $places - $reservees,
                'plaque_immatriculation' => $donnees['plaque_immatriculation'],
            ]);
            if ($itineraire !== null) {
                $trajet->distance_km = $itineraire['distance_km'];
                $trajet->duree_estimee_minutes = $itineraire['duree_estimee_minutes'];
            }
            if ($points !== null) {
                $trajet->nb_arrets = count($points);
                $this->remplacerPoints($trajet, $points);
            }
            $trajet->save();

            $this->mettreAJourHeures($trajet, $itineraire, (int) $ancienDepart->diffInSeconds($depart));

            return $trajet;
        });
    }

    /**
     * A3 : places prises par les reservations acceptees (regle 2), 422 si on en propose moins.
     */
    private function verifierPlacesReservees(Trajet $trajet, int $places): int
    {
        $reservees = (int) $trajet->reservations()
            ->where('statut_reservation', Reservation::STATUT_ACCEPTEE)
            ->sum('nb_places_reservees');

        if ($places < $reservees) {
            throw ValidationException::withMessages([
                'nb_places_passagers_proposees' => $reservees > 1
                    ? "{$reservees} places sont déjà réservées : vous ne pouvez pas en proposer moins."
                    : '1 place est déjà réservée : vous ne pouvez pas en proposer moins.',
            ]);
        }

        return $reservees;
    }

    /**
     * Vrai si le depart, l'arrivee ou une etape a bouge (ou change d'ordre).
     *
     * @param  array<string, mixed>  $donnees
     * @param  list<Point>  $etapes
     */
    private function routeModifiee(Trajet $trajet, array $donnees, array $etapes): bool
    {
        $avant = [
            self::position($trajet->latitude_depart, $trajet->longitude_depart),
            ...$trajet->pointsRendezVous
                ->map(fn (PointRendezVous $point) => self::position($point->latitude_point, $point->longitude_point))->all(),
            self::position($trajet->latitude_arrivee, $trajet->longitude_arrivee),
        ];
        $apres = [
            self::position($donnees['latitude_depart'], $donnees['longitude_depart']),
            ...array_map(fn (array $point) => self::position($point['latitude_point'], $point['longitude_point']), $etapes),
            self::position($donnees['latitude_arrivee'], $donnees['longitude_arrivee']),
        ];

        return $avant !== $apres;
    }

    /**
     * Enregistre les points dans l'ordre envoye. Un point deja connu est mis a jour et non recree :
     * les reservations y sont rattachees, elles perdraient leur lieu de montee.
     *
     * @param  list<Point>  $points
     */
    private function remplacerPoints(Trajet $trajet, array $points): void
    {
        $gardes = array_filter(array_column($points, 'id_point_rdv'));
        $trajet->pointsRendezVous()->whereKeyNot($gardes)->delete();

        // deux points ne peuvent pas avoir le meme numero : on les ecarte, plus loin que tous
        // les anciens et les nouveaux numeros, avant de les renumeroter
        $decalage = count($points) + (int) $trajet->pointsRendezVous()->max('ordre_passage');
        $trajet->pointsRendezVous()->increment('ordre_passage', $decalage);

        foreach ($points as $i => $point) {
            $trajet->pointsRendezVous()->updateOrCreate(
                ['id_point_rdv' => $point['id_point_rdv'] ?? null],
                [
                    'adresse_point' => $point['adresse_point'],
                    'latitude_point' => $point['latitude_point'],
                    'longitude_point' => $point['longitude_point'],
                    'ordre_passage' => $i + 1,
                ],
            );
        }
    }

    /**
     * Heures de passage : celles d'osrm si la route a change, sinon decalees comme le depart.
     *
     * @param  array{points_rendez_vous: list<array{heure_passage: string|null}>}|null  $itineraire
     */
    private function mettreAJourHeures(Trajet $trajet, ?array $itineraire, int $secondes): void
    {
        if ($itineraire === null && $secondes === 0) {
            return;
        }

        foreach ($trajet->pointsRendezVous()->get() as $i => $point) {
            $point->heure_passage = $itineraire !== null
                ? Carbon::parse((string) $itineraire['points_rendez_vous'][$i]['heure_passage'])
                : $point->heure_passage?->copy()->addSeconds($secondes);
            $point->save();
        }
    }

    /**
     * Coordonnees a la precision de la base (8 decimales), pour comparer avant et apres.
     *
     * @return array{latitude: float, longitude: float}
     */
    private static function position(mixed $latitude, mixed $longitude): array
    {
        return ['latitude' => round((float) $latitude, 8), 'longitude' => round((float) $longitude, 8)];
    }
}
