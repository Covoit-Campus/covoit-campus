<?php

namespace App\Notifications;

/**
 * Notification d'exemple : sert aux tests et a la commande notifications:essai (en local).
 */
class NotificationEssai extends NotificationCovoit
{
    public function __construct(private bool $email = true) {}

    public function titre(): string
    {
        return 'Notification de test';
    }

    public function contenu(): string
    {
        return "Les notifications de Covoit'Campus fonctionnent.";
    }

    public function avecEmail(): bool
    {
        return $this->email;
    }
}
