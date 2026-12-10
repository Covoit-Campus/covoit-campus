<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * Connexion refusee par l'API alors que Keycloak a accepte (ou n'a pas pu repondre).
 * La raison est renvoyee a l'appli dans le deep link pour afficher le bon message.
 */
class ConnexionRefuseeException extends RuntimeException
{
    const EMAIL_NON_VERIFIE = 'email_non_verifie';

    const COMPTE_SUSPENDU = 'compte_suspendu';

    const COMPTE_BANNI = 'compte_banni';

    const UNIVERSITE_INCONNUE = 'universite_inconnue';

    const KEYCLOAK_INDISPONIBLE = 'keycloak_indisponible';

    const SESSION_EXPIREE = 'session_expiree';

    const CONNEXION_ANNULEE = 'connexion_annulee';

    const MESSAGES = [
        self::EMAIL_NON_VERIFIE => 'Vérifiez votre adresse e-mail avec le lien reçu avant de vous connecter.',
        self::COMPTE_SUSPENDU => "Votre compte est suspendu. Contactez l'administrateur de votre établissement.",
        self::COMPTE_BANNI => "Votre compte a été banni. Vous ne pouvez plus utiliser Covoit'Campus.",
        self::UNIVERSITE_INCONNUE => "Votre établissement n'est pas partenaire de Covoit'Campus.",
        self::KEYCLOAK_INDISPONIBLE => 'Le service de connexion est indisponible. Réessayez dans quelques instants.',
        self::SESSION_EXPIREE => 'La connexion a expiré, recommencez.',
        self::CONNEXION_ANNULEE => 'Connexion annulée.',
    ];

    /**
     * @param  string  $raison  une des constantes de la classe (ex : compte_banni)
     */
    public function __construct(public readonly string $raison)
    {
        parent::__construct(self::MESSAGES[$raison] ?? 'Connexion impossible.');
    }
}
