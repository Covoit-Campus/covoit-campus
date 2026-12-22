<?php

namespace Database\Factories;

use App\Models\Notification;
use App\Models\Utilisateur;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Par defaut : une notification non lue, sans e-mail.
 *
 * @extends Factory<Notification>
 */
class NotificationFactory extends Factory
{
    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'titre' => 'Demande acceptée',
            'contenu' => 'Lucas a accepté votre demande pour le trajet de demain.',
            'est_lue' => false,
            'estMessage_notification' => false,
            'estEmail_notification' => false,
            'estPush_notification' => true,
            'id_utilisateur' => Utilisateur::factory(),
        ];
    }
}
