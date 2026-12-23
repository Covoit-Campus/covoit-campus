<?php

namespace App\Notifications;

use App\Models\Trajet;
use App\Models\Utilisateur;

/**
 * Previent le conducteur qu'un passager demande une place sur son trajet (US16, maquette 60).
 */
class NouvelleDemande extends NotificationCovoit
{
    public function __construct(
        private Utilisateur $passager,
        private Trajet $trajet,
        private int $places,
    ) {}

    public function titre(): string
    {
        return 'Nouvelle demande de réservation';
    }

    public function contenu(): string
    {
        $places = $this->places > 1 ? "{$this->places} places" : 'une place';
        // la base est en utc, le conducteur lit l'heure de Paris
        $depart = $this->trajet->date_heure_depart->copy()->setTimezone((string) config('app.fuseau_membres'));

        return "{$this->passager->prenom} demande {$places} pour votre trajet {$this->trajet->ville_depart} - "
            ."{$this->trajet->ville_arrivee} du {$depart->format('d/m')} à {$depart->format('H:i')}.";
    }
}
