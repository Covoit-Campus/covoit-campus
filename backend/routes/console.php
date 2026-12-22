<?php

use App\Models\Utilisateur;
use App\Notifications\NotificationEssai;
use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// regle de gestion 2.4 : un trajet passe au statut « terminé » a son heure d'arrivee (US09)
Schedule::command('trajets:terminer')->everyMinute()->withoutOverlapping();

// test des notifications en local : ligne dans la table notification + e-mail dans Mailpit (TS39)
Artisan::command('notifications:essai {email : adresse universitaire du membre}', function (string $email) {
    $membre = Utilisateur::where('email_universitaire', $email)->first();
    if ($membre === null) {
        $this->error("Aucun membre avec l'adresse $email.");

        return 1;
    }

    $membre->notify(new NotificationEssai);
    $this->info("Notification envoyée à $email (e-mail dans Mailpit une fois traité par le service queue).");

    return 0;
})->purpose('Envoie une notification de test à un membre');
