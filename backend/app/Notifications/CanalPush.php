<?php

namespace App\Notifications;

use App\Jobs\EnvoyerPush;
use App\Models\Utilisateur;

/**
 * Canal push FCM (CGT V2 partie 3.6, choix D7) : la notification part sur le topic du membre,
 * son identifiant_keycloak. L'appli s'abonne a ce topic apres la connexion, aucun jeton
 * d'appareil n'est donc stocke en base (MCD inchange).
 *
 * L'envoi a Firebase passe par la file d'attente : une requete de l'API n'attend jamais Google,
 * et une panne de Firebase n'empeche pas l'action du membre.
 */
class CanalPush
{
    /**
     * Vrai si la cle du compte de service Firebase est configuree (FIREBASE_CREDENTIALS).
     * Sans cle (tests, poste sans Firebase), seuls la table notification et l'e-mail sont utilises.
     */
    public static function actif(): bool
    {
        $projet = config('firebase.default', 'app');

        return filled(config("firebase.projects.$projet.credentials"));
    }

    public function send(Utilisateur $notifiable, NotificationCovoit $notification): void
    {
        // afterCommit : pas de push si la transaction qui a cree la notification est annulee
        EnvoyerPush::dispatch(
            $notifiable->identifiant_keycloak,
            mb_substr($notification->titre(), 0, 150),
            $notification->contenu(),
        )->afterCommit();
    }
}
