<?php

namespace App\Notifications;

use App\Models\Utilisateur;
use Illuminate\Notifications\Notification;

/**
 * Classe commune a toutes les notifications de l'appli (CGT V2 partie 3.6).
 *
 * Une notification = une classe qui herite de celle-ci et donne son titre et son contenu.
 * Le canal CanalCovoit ecrit la ligne dans la table notification (ecran Notifications) et,
 * si avecEmail() renvoie vrai, met un e-mail en file d'attente. CanalPush envoie aussi la
 * notification en push FCM quand Firebase est configure (TS40).
 *
 * Exemple pour une autre TS :
 *
 *     class DemandeAcceptee extends NotificationCovoit
 *     {
 *         public function __construct(private Reservation $reservation) {}
 *
 *         public function titre(): string { return 'Demande acceptée'; }
 *
 *         public function contenu(): string { return 'Lucas a accepté votre demande pour le trajet du 22/12.'; }
 *
 *         public function avecEmail(): bool { return true; }
 *     }
 *
 *     $passager->notify(new DemandeAcceptee($reservation));
 *
 * Le contenu reste court et sans donnee sensible : pas de telephone ni d'adresse precise.
 */
abstract class NotificationCovoit extends Notification
{
    /**
     * Titre affiche en gras dans l'ecran Notifications et objet de l'e-mail (150 caracteres max).
     */
    abstract public function titre(): string;

    /**
     * Texte de la notification (et de l'e-mail).
     */
    abstract public function contenu(): string;

    /**
     * Vrai pour doubler la notification par un e-mail (messages importants : confirmation,
     * annulation d'un trajet, bannissement).
     */
    public function avecEmail(): bool
    {
        return false;
    }

    /**
     * Vrai si c'est l'alerte d'un nouveau message (messagerie, V2).
     */
    public function estMessage(): bool
    {
        return false;
    }

    /**
     * Canaux utilises.
     *
     * @return list<string>
     */
    public function via(Utilisateur $notifiable): array
    {
        // le push FCM s'ajoute seulement si Firebase est configure (TS40)
        return CanalPush::actif()
            ? [CanalCovoit::class, CanalPush::class]
            : [CanalCovoit::class];
    }
}
