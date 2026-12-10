<?php

namespace Database\Factories;

use App\Models\Universite;
use App\Models\Utilisateur;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Utilisateur>
 */
class UtilisateurFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'identifiant_keycloak' => fake()->unique()->uuid(),
            'genre' => fake()->randomElement(['Femme', 'Homme', null]),
            'type_membre' => Utilisateur::TYPE_ETUDIANT,
            'role_utilisateur' => Utilisateur::ROLE_MEMBRE,
            'statut_compte' => Utilisateur::STATUT_ACTIF,
            'nom' => strtoupper(fake()->lastName()),
            'prenom' => fake()->firstName(),
            'email_universitaire' => fake()->unique()->userName().'@etud.univ-pau.fr',
            'telephone' => fake()->numerify('06 ## ## ## ##'),
            'description' => null,
            'id_universite' => Universite::factory(),
            'id_campus' => null,
        ];
    }

    /**
     * Membre du personnel (adresse @univ-pau.fr).
     */
    public function personnel(): static
    {
        return $this->state(fn () => [
            'type_membre' => Utilisateur::TYPE_PERSONNEL,
            'email_universitaire' => fake()->unique()->userName().'@univ-pau.fr',
        ]);
    }

    /**
     * Compte banni.
     */
    public function banni(): static
    {
        return $this->state(fn () => ['statut_compte' => Utilisateur::STATUT_BANNI]);
    }
}
