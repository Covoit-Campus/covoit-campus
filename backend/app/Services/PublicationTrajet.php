<?php

namespace App\Services;

use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Notifications\TrajetPublie;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Publication d'un trajet (US08, scenario 3.5.8).
 *
 * Les champs sont deja verifies par PublierTrajetRequest (A1, A2, vehicule, places).
 * Ici : les regles qui dependent des autres trajets du conducteur (A5), le calcul de
 * l'itineraire avec OSRM (E1), l'enregistrement du trajet avec ses points de rendez-vous
 * et la confirmation au conducteur (notification et e-mail).
 */
class PublicationTrajet
{
    // regle de gestion 3 (CGT V2, figure 6) : 4 trajets publies au plus par jour
    const TRAJETS_MAX_PAR_JOUR = 4;

    const MESSAGE_MAX_PAR_JOUR = 'Vous avez déjà publié '.self::TRAJETS_MAX_PAR_JOUR.' trajets ce jour-là, le maximum autorisé.';

    const MESSAGE_CRENEAU_PRIS = 'Vous avez déjà publié un trajet sur ce créneau.';

    public function __construct(private ItineraireService $itineraires) {}

    /**
     * @param  array<string, mixed>  $donnees  donnees validees de PublierTrajetRequest
     */
    public function publier(Utilisateur $conducteur, array $donnees): Trajet
    {
        $depart = Carbon::parse($donnees['date_heure_depart']);
        /** @var list<array{adresse_point: string, latitude_point: float, longitude_point: float}> $points */
        $points = array_values($donnees['points_rendez_vous'] ?? []);

        // verifie avant d'appeler OSRM : inutile de calculer un trajet qui sera refuse
        $this->verifierMaximumDuJour($conducteur->id_utilisateur, $depart);

        // E1 : OSRM indisponible -> 503 (ItineraireIndisponibleException, TS22) ; aucune route -> 422
        $itineraire = $this->itineraires->calculer(
            ['latitude' => (float) $donnees['latitude_depart'], 'longitude' => (float) $donnees['longitude_depart']],
            ['latitude' => (float) $donnees['latitude_arrivee'], 'longitude' => (float) $donnees['longitude_arrivee']],
            array_map(fn (array $point) => [
                'latitude' => (float) $point['latitude_point'],
                'longitude' => (float) $point['longitude_point'],
            ], $points),
            $depart,
        );

        $arrivee = Carbon::parse((string) $itineraire['date_heure_arrivee']);

        return DB::transaction(function () use ($conducteur, $donnees, $points, $depart, $arrivee, $itineraire) {
            // verrou sur le conducteur : deux publications envoyees en meme temps sont verifiees
            // l'une apres l'autre, la seconde voit le trajet de la premiere
            Utilisateur::whereKey($conducteur->id_utilisateur)->lockForUpdate()->first();

            $this->verifierMaximumDuJour($conducteur->id_utilisateur, $depart);
            $this->verifierCreneauLibre($conducteur->id_utilisateur, $depart, $arrivee);

            $trajet = new Trajet([
                'adresse_depart' => $donnees['adresse_depart'],
                'ville_depart' => $donnees['ville_depart'],
                'latitude_depart' => $donnees['latitude_depart'],
                'longitude_depart' => $donnees['longitude_depart'],
                'id_campus_depart' => $donnees['id_campus_depart'] ?? null,
                'adresse_arrivee' => $donnees['adresse_arrivee'],
                'ville_arrivee' => $donnees['ville_arrivee'],
                'latitude_arrivee' => $donnees['latitude_arrivee'],
                'longitude_arrivee' => $donnees['longitude_arrivee'],
                'id_campus_arrivee' => $donnees['id_campus_arrivee'] ?? null,
                'date_heure_depart' => $depart,
                'date_heure_arrivee' => $arrivee,
                'nb_places_passagers_proposees' => $donnees['nb_places_passagers_proposees'],
                // aucune reservation pour l'instant : toutes les places sont libres
                'nb_places_passagers_libres' => $donnees['nb_places_passagers_proposees'],
                'distance_km' => $itineraire['distance_km'],
                'duree_estimee_minutes' => $itineraire['duree_estimee_minutes'],
                'nb_arrets' => count($points),
                'statut_trajet' => Trajet::STATUT_PUBLIE,
                'plaque_immatriculation' => $donnees['plaque_immatriculation'],
            ]);
            $trajet->id_conducteur = $conducteur->id_utilisateur;
            $trajet->save();

            foreach ($points as $i => $point) {
                $trajet->pointsRendezVous()->create([
                    'adresse_point' => $point['adresse_point'],
                    'latitude_point' => $point['latitude_point'],
                    'longitude_point' => $point['longitude_point'],
                    'ordre_passage' => $i + 1,
                    // heure calculee par OSRM pour ce point (meme ordre que les points envoyes)
                    'heure_passage' => Carbon::parse((string) $itineraire['points_rendez_vous'][$i]['heure_passage']),
                ]);
            }

            // e-mail et push partent apres la transaction, jamais pour une publication annulee
            $conducteur->notify(new TrajetPublie($trajet));

            return $trajet;
        });
    }

    /**
     * A5 : au plus 4 trajets publies (non annules) le jour du depart.
     *
     * @param  Trajet|null  $sauf  trajet en cours de modification, a ne pas compter (TS27)
     */
    public function verifierMaximumDuJour(int $idConducteur, Carbon $depart, ?Trajet $sauf = null): void
    {
        $nombre = Trajet::where('id_conducteur', $idConducteur)
            ->when($sauf, fn ($requete, Trajet $trajet) => $requete->whereKeyNot($trajet->id_trajet))
            ->where('statut_trajet', '!=', Trajet::STATUT_ANNULE)
            ->whereBetween('date_heure_depart', [$depart->copy()->startOfDay(), $depart->copy()->endOfDay()])
            ->count();

        if ($nombre >= self::TRAJETS_MAX_PAR_JOUR) {
            abort(409, self::MESSAGE_MAX_PAR_JOUR);
        }
    }

    /**
     * A5 : le nouveau trajet ne doit pas chevaucher un autre trajet non annule du conducteur.
     *
     * @param  Trajet|null  $sauf  trajet en cours de modification, a ignorer (TS27)
     */
    public function verifierCreneauLibre(int $idConducteur, Carbon $depart, Carbon $arrivee, ?Trajet $sauf = null): void
    {
        $chevauche = Trajet::where('id_conducteur', $idConducteur)
            ->when($sauf, fn ($requete, Trajet $trajet) => $requete->whereKeyNot($trajet->id_trajet))
            ->where('statut_trajet', '!=', Trajet::STATUT_ANNULE)
            ->where('date_heure_depart', '<', $arrivee)
            ->where('date_heure_arrivee', '>', $depart)
            ->exists();

        if ($chevauche) {
            abort(409, self::MESSAGE_CRENEAU_PRIS);
        }
    }
}
