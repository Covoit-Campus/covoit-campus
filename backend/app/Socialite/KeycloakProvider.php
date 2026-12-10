<?php

namespace App\Socialite;

use SocialiteProviders\Keycloak\Provider;

/**
 * Fournisseur Keycloak de Socialite adapte a notre Docker :
 * - la page de connexion est ouverte dans le navigateur, donc avec l'adresse publique (public_url) ;
 * - l'echange du code et la lecture de l'identite passent par le reseau Docker (base_url = http://keycloak:8080).
 * (lecon du POC 1)
 */
class KeycloakProvider extends Provider
{
    // le client covoit-api exige PKCE (voir docker/keycloak/realm-export.json)
    protected $usesPKCE = true;

    /**
     * Cles en plus lues dans config/services.php (keycloak).
     *
     * @return list<string>
     */
    public static function additionalConfigKeys(): array
    {
        return ['base_url', 'realms', 'public_url'];
    }

    /**
     * Adresse de la page de connexion de Keycloak, vue par le navigateur.
     *
     * @param  string  $state
     */
    protected function getAuthUrl($state): string
    {
        $adresse = rtrim((string) $this->getConfig('public_url', $this->getConfig('base_url')), '/');
        $realm = $adresse.'/realms/'.$this->getConfig('realms', 'master');

        return $this->buildAuthUrlFromBase($realm.'/protocol/openid-connect/auth', $state);
    }
}
