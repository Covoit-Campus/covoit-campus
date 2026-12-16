<?php

namespace Database\Factories;

use App\Models\Annulation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Par defaut : un trajet publie, demain matin, Bidart -> Montaury, 3 places libres.
 *
 * @extends Factory<Trajet>
 */
class TrajetFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $depart = now()->addDay()->setTime(8, 15);

        return [
            'adresse_depart' => 'Place de la Mairie, 64210 Bidart',
            'ville_depart' => 'Bidart',
            'adresse_arrivee' => '2 allée du Parc Montaury, 64600 Anglet',
            'ville_arrivee' => 'Anglet',
            'date_heure_depart' => $depart,
            'date_heure_arrivee' => $depart->copy()->addMinutes(20),
            'nb_places_passagers_proposees' => 3,
            'nb_places_passagers_libres' => 3,
            'distance_km' => 14.00,
            'duree_estimee_minutes' => 20,
            'statut_trajet' => Trajet::STATUT_PUBLIE,
            'latitude_depart' => 43.43590000,
            'longitude_depart' => -1.59130000,
            'latitude_arrivee' => 43.47952100,
            'longitude_arrivee' => -1.50943700,
            'nb_arrets' => 0,
            'id_conducteur' => Utilisateur::factory(),
            // la voiture appartient toujours au conducteur du trajet (regle 3)
            'plaque_immatriculation' => fn (array $trajet) => Voiture::factory()
                ->create(['id_conducteur' => $trajet['id_conducteur']])
                ->plaque_immatriculation,
            'id_campus_depart' => null,
            'id_campus_arrivee' => null,
        ];
    }

    /**
     * Trajet deja fait (il y a 3 jours), donc termine.
     */
    public function passe(): static
    {
        return $this->state(function () {
            $depart = now()->subDays(3)->setTime(8, 15);

            return [
                'date_heure_depart' => $depart,
                'date_heure_arrivee' => $depart->copy()->addMinutes(20),
                'statut_trajet' => Trajet::STATUT_TERMINE,
            ];
        });
    }

    /**
     * Trajet annule par son conducteur, avec sa ligne dans la table annulation.
     */
    public function annule(string $motif = 'Changement de plans'): static
    {
        return $this->state(['statut_trajet' => Trajet::STATUT_ANNULE])
            ->afterCreating(function (Trajet $trajet) use ($motif) {
                Annulation::create([
                    'type_annulation' => Annulation::TYPE_TRAJET,
                    'id_trajet' => $trajet->id_trajet,
                    'motif_annulation' => $motif,
                ]);
            });
    }
}
