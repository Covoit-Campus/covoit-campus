<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// regle de gestion 2.4 : un trajet passe au statut « terminé » a son heure d'arrivee (US09)
Schedule::command('trajets:terminer')->everyMinute()->withoutOverlapping();
