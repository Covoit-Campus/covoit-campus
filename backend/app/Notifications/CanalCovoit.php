<?php

namespace App\Notifications;

use App\Mail\MailNotification;
use App\Models\Notification;
use App\Models\Utilisateur;
use Illuminate\Support\Facades\Mail;

/**
 * Canal des notifications de l'appli : une ligne dans la table notification et, si demande,
 * un e-mail mis en file d'attente (envoye par le service queue de docker-compose).
 */
class CanalCovoit
{
    public function send(Utilisateur $notifiable, NotificationCovoit $notification): Notification
    {
        $ligne = $notifiable->notificationsRecues()->create([
            'titre' => mb_substr($notification->titre(), 0, 150),
            'contenu' => $notification->contenu(),
            'estMessage_notification' => $notification->estMessage(),
            'estEmail_notification' => $notification->avecEmail(),
        ]);

        if ($notification->avecEmail()) {
            // afterCommit : pas d'e-mail si la transaction qui a cree la notification est annulee
            Mail::to($notifiable->routeNotificationForMail())
                ->queue((new MailNotification($ligne->titre, $ligne->contenu, $notifiable->prenom))->afterCommit());
        }

        return $ligne;
    }
}
