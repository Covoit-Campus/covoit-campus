<?php

namespace App\Http\Controllers\Auth;

use App\Exceptions\ConnexionRefuseeException;
use App\Http\Controllers\Controller;
use App\Services\ConnexionKeycloak;
use App\Socialite\KeycloakProvider;
use GuzzleHttp\Exception\GuzzleException;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Laravel\Socialite\Facades\Socialite;
use Laravel\Socialite\Two\InvalidStateException;

/**
 * Connexion avec Keycloak, ouverte dans le navigateur integre de l'appli.
 * A la fin on revient dans l'appli par le deep link (covoitcampus://auth?code=... ou ?erreur=...).
 */
class KeycloakController extends Controller
{
    public function __construct(private ConnexionKeycloak $connexion) {}

    /**
     * GET /auth/keycloak : envoie vers la page de connexion de Keycloak.
     * Avec ?inscription=1, Keycloak ouvre directement la page "Creer votre compte".
     */
    public function redirection(Request $request): RedirectResponse
    {
        $keycloak = $this->keycloak();

        if ($request->boolean('inscription')) {
            $keycloak->with(['prompt' => 'create']);
        }

        return $keycloak->redirect();
    }

    /**
     * GET /auth/keycloak/callback : retour de Keycloak avec un code d'autorisation.
     * On l'echange contre l'identite, on cree ou retrouve le profil, puis on renvoie un code a usage unique a l'appli.
     */
    public function callback(Request $request): RedirectResponse
    {
        // l'utilisateur a ferme ou annule sur la page de Keycloak
        if ($request->filled('error')) {
            return $this->retourErreur(ConnexionRefuseeException::CONNEXION_ANNULEE);
        }

        try {
            $identite = $this->keycloak()->user();
        } catch (InvalidStateException) {
            return $this->retourErreur(ConnexionRefuseeException::SESSION_EXPIREE);
        } catch (GuzzleException) {
            return $this->retourErreur(ConnexionRefuseeException::KEYCLOAK_INDISPONIBLE);
        }

        $infos = $identite->getRaw();

        try {
            $utilisateur = $this->connexion->connecter(
                (string) $identite->getId(),
                (string) $identite->getEmail(),
                (bool) ($infos['email_verified'] ?? false),
                (string) ($infos['given_name'] ?? ''),
                (string) ($infos['family_name'] ?? ''),
            );
        } catch (ConnexionRefuseeException $e) {
            return $this->retourErreur($e->raison);
        }

        // le refresh token sert a fermer la session keycloak a la deconnexion, il ne sort jamais de l'api
        $code = $this->connexion->creerCodeUnique($utilisateur, $identite->refreshToken);

        return $this->retourApp(['code' => $code]);
    }

    /**
     * Le fournisseur Keycloak, avec l'adresse de retour calculee depuis la requete
     * (localhost:8000 sur le PC, 10.0.2.2:8000 depuis l'emulateur...).
     */
    private function keycloak(): KeycloakProvider
    {
        /** @var KeycloakProvider $fournisseur */
        $fournisseur = Socialite::driver('keycloak');

        return $fournisseur->redirectUrl(url('/auth/keycloak/callback'));
    }

    private function retourErreur(string $raison): RedirectResponse
    {
        return $this->retourApp([
            'erreur' => $raison,
            'message' => ConnexionRefuseeException::MESSAGES[$raison] ?? 'Connexion impossible.',
        ]);
    }

    /**
     * Redirige vers le deep link de l'appli.
     *
     * @param  array<string, string>  $parametres
     */
    private function retourApp(array $parametres): RedirectResponse
    {
        $lien = config('services.keycloak.app_redirect', 'covoitcampus://auth');

        return redirect()->away($lien.'?'.http_build_query($parametres));
    }
}
