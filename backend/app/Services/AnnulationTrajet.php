<?php

namespace App\Services;

use App\Models\Annulation;
use App\Models\Reservation;
use App\Models\Trajet;
use Illuminate\Support\Facades\DB;

/**
 * Annulation d'un trajet par son conducteur (US11, scenario 3.5.11).
 *
 * Le motif est deja verifie par AnnulerTrajetRequest. Ici, dans une transaction : statut « annule »,
 * ligne dans la table annulation (type trajet) et reservations en attente ou acceptees annulees.
 * Les reservations deja refusees ou annulees ne changent pas. La notification des passagers est
 * faite par la TS48.
 */
class AnnulationTrajet
{
    const MESSAGE_DEJA_ANNULE = 'Ce trajet est déjà annulé.';

    const MESSAGE_PARTI = 'Ce trajet est déjà parti, il ne peut plus être annulé.';

    /**
     * 409 si le trajet est deja annule, termine ou deja parti.
     */
    public static function verifierAnnulable(Trajet $trajet): void
    {
        if ($trajet->statut_trajet === Trajet::STATUT_ANNULE) {
            abort(409, self::MESSAGE_DEJA_ANNULE);
        }
        if ($trajet->statut_trajet !== Trajet::STATUT_PUBLIE || $trajet->date_heure_depart->lessThanOrEqualTo(now())) {
            abort(409, self::MESSAGE_PARTI);
        }
    }

    public function annuler(Trajet $trajet, string $motif): Trajet
    {
        return DB::transaction(function () use ($trajet, $motif) {
            // verrou : pas d'acceptation ni de nouvelle demande pendant l'annulation
            $trajet = Trajet::whereKey($trajet->id_trajet)->lockForUpdate()->firstOrFail();

            // verifie de nouveau sous verrou : deux appuis sur « Confirmer » n'annulent qu'une fois
            self::verifierAnnulable($trajet);

            $trajet->update(['statut_trajet' => Trajet::STATUT_ANNULE]);

            Annulation::create([
                'type_annulation' => Annulation::TYPE_TRAJET,
                'motif_annulation' => $motif,
                'id_trajet' => $trajet->id_trajet,
            ]);

            $trajet->reservations()
                ->whereIn('statut_reservation', [Reservation::STATUT_EN_ATTENTE, Reservation::STATUT_ACCEPTEE])
                ->update(['statut_reservation' => Reservation::STATUT_ANNULEE]);

            return $trajet;
        });
    }
}
