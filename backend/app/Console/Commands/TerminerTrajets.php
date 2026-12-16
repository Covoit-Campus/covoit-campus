<?php

namespace App\Console\Commands;

use App\Models\Trajet;
use Illuminate\Console\Command;

/**
 * Regle de gestion (partie 2.4) : un trajet passe tout seul au statut « terminé »
 * a son heure d'arrivee estimee, sauf s'il a ete annule avant.
 *
 * Lancee chaque minute par le planificateur (routes/console.php).
 */
class TerminerTrajets extends Command
{
    protected $signature = 'trajets:terminer';

    protected $description = 'Passe au statut « terminé » les trajets publiés dont l\'heure d\'arrivée est dépassée';

    public function handle(): int
    {
        // un seul update : les trajets annules ne sont jamais touches
        $nombre = Trajet::where('statut_trajet', Trajet::STATUT_PUBLIE)
            ->where('date_heure_arrivee', '<=', now())
            ->update(['statut_trajet' => Trajet::STATUT_TERMINE]);

        $this->info("{$nombre} trajet(s) terminé(s).");

        return self::SUCCESS;
    }
}
