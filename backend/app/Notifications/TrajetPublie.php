<?php

namespace App\Notifications;

use App\Models\Trajet;

/**
 * Confirme au conducteur la publication de son trajet, avec un e-mail (US08, scenario 3.5.8, etapes 13 et 14).
 */
class TrajetPublie extends NotificationCovoit
{
    public function __construct(private Trajet $trajet) {}

    public function titre(): string
    {
        return 'Trajet publié';
    }

    public function contenu(): string
    {
        // la base est en utc, le conducteur lit l'heure de Paris
        $depart = $this->trajet->date_heure_depart->copy()->setTimezone((string) config('app.fuseau_membres'));

        return "Votre trajet {$this->trajet->ville_depart} - {$this->trajet->ville_arrivee} "
            ."du {$depart->format('d/m')} à {$depart->format('H:i')} est publié.";
    }

    public function avecEmail(): bool
    {
        return true;
    }
}
