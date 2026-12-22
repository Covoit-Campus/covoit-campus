<?php

namespace App\Http\Resources;

use App\Models\Notification;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Carbon;

/**
 * Une notification dans l'ecran Notifications.
 *
 * est_lue donne l'etat avant cet appel : une notification encore non lue s'affiche en gras,
 * puis passe lue pour les appels suivants.
 *
 * @mixin Notification
 */
class NotificationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id_notification' => $this->id_notification,
            'titre' => $this->titre,
            'contenu' => $this->contenu,
            'est_lue' => $this->est_lue,
            'date_envoie' => Carbon::parse($this->date_envoie)->toIso8601String(),
            'est_message' => $this->estMessage_notification,
        ];
    }
}
