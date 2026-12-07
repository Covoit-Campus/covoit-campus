<?php

namespace Database\Factories;

use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Voiture>
 */
class VoitureFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            // format AB-123-CD
            'plaque_immatriculation' => fake()->unique()->regexify('[A-H][A-Z]-[1-9][0-9]{2}-[A-Z]{2}'),
            'marque' => fake()->randomElement(['Renault', 'Peugeot', 'Citroën', 'Toyota', 'Dacia']),
            'modele' => fake()->randomElement(['Clio', '208', 'C3', 'Yaris', 'Sandero']),
            'annee' => fake()->numberBetween(2005, 2026),
            'couleur' => fake()->randomElement(['Grise', 'Noire', 'Blanche', 'Bleue', 'Rouge']),
            'nb_places' => 5,
            'vignette_critair' => fake()->numberBetween(0, 3),
            'photo_url_voiture' => null,
            'id_conducteur' => Utilisateur::factory(),
        ];
    }
}
