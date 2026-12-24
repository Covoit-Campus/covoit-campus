<?php

namespace App\Services;

use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Notifications\NouvelleDemande;
use Illuminate\Support\Facades\DB;

/**
 * Demande de reservation d'un passager (US16, scenario 3.5.16).
 *
 * Les champs sont deja verifies par ReserverTrajetRequest. Ici : trajet encore reservable,
 * demande deja en cours (A3) et places libres (A2), puis notification du conducteur.
 * La demande est « en attente » et ne retire aucune place : c'est l'acceptation qui le fait (regle 2).
 */
class DemandeReservation
{
    const MESSAGE_ANNULE = 'Ce trajet est annulé, il ne peut plus être réservé.';

    const MESSAGE_TERMINE = 'Ce trajet est terminé, il ne peut plus être réservé.';

    const MESSAGE_PARTI = 'Ce trajet est déjà parti, il ne peut plus être réservé.';

    const MESSAGE_DEJA_DEMANDE = 'Vous avez déjà une demande en cours sur ce trajet.';

    const MESSAGE_COMPLET = 'Ce trajet est complet, choisissez un autre trajet.';

    /**
     * 409 si le trajet est annule, termine ou deja parti.
     */
    public static function verifierReservable(Trajet $trajet): void
    {
        if ($trajet->statut_trajet === Trajet::STATUT_ANNULE) {
            abort(409, self::MESSAGE_ANNULE);
        }
        if ($trajet->statut_trajet === Trajet::STATUT_TERMINE) {
            abort(409, self::MESSAGE_TERMINE);
        }
        if ($trajet->date_heure_depart->lessThanOrEqualTo(now())) {
            abort(409, self::MESSAGE_PARTI);
        }
    }

    public function demander(Utilisateur $passager, Trajet $trajet, int $places, ?int $idPoint): Reservation
    {
        return DB::transaction(function () use ($passager, $trajet, $places, $idPoint) {
            // verrou sur le trajet : deux envois en meme temps (double appui) ne creent qu'une demande
            $trajet = Trajet::whereKey($trajet->id_trajet)->lockForUpdate()->firstOrFail();

            // verifie de nouveau sous verrou : le trajet a pu etre annule entre-temps
            self::verifierReservable($trajet);
            $this->verifierAucuneDemandeEnCours($passager, $trajet);
            $this->verifierPlacesLibres($trajet, $places);

            $reservation = $trajet->reservations()->create([
                'id_passager' => $passager->id_utilisateur,
                'nb_places_reservees' => $places,
                'id_point_rdv' => $idPoint,
            ]);

            $trajet->conducteur->notify(new NouvelleDemande($passager, $trajet, $places));

            return $reservation;
        });
    }

    /**
     * A3 : une seule demande en attente ou acceptee par trajet. Apres un refus ou une annulation,
     * le passager peut redemander.
     */
    private function verifierAucuneDemandeEnCours(Utilisateur $passager, Trajet $trajet): void
    {
        $enCours = $trajet->reservations()
            ->where('id_passager', $passager->id_utilisateur)
            ->whereIn('statut_reservation', [Reservation::STATUT_EN_ATTENTE, Reservation::STATUT_ACCEPTEE])
            ->exists();

        if ($enCours) {
            abort(409, self::MESSAGE_DEJA_DEMANDE);
        }
    }

    /**
     * A2 : 409 avec le nombre de places libres.
     */
    private function verifierPlacesLibres(Trajet $trajet, int $places): void
    {
        $libres = $trajet->nb_places_passagers_libres;

        if ($places <= $libres) {
            return;
        }
        if ($libres < 1) {
            abort(409, self::MESSAGE_COMPLET);
        }
        abort(409, $libres > 1
            ? "Il ne reste que {$libres} places libres : réduisez votre demande ou choisissez un autre trajet."
            : "Il ne reste qu'une place libre : réduisez votre demande ou choisissez un autre trajet.");
    }
}
