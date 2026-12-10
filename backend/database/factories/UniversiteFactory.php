<?php

namespace Database\Factories;

use App\Models\Universite;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Universite>
 */
class UniversiteFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $ville = fake()->unique()->city();
        $domaine = 'univ-'.strtolower((string) preg_replace('/[^a-z]/i', '', $ville)).'.fr';

        return [
            'nom_univ' => 'Université de '.$ville,
            'adresse_siege' => fake()->streetAddress().', '.$ville,
            'nom_domaine_email' => $domaine.',etud.'.$domaine,
            'nb_personnes' => 0,
        ];
    }
}
