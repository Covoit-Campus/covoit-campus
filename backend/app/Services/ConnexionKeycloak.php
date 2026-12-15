<?php

namespace App\Services;

use App\Exceptions\ConnexionRefuseeException;
use App\Models\Universite;
use App\Models\Utilisateur;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * Ce que fait l'API quand Keycloak lui renvoie un utilisateur connecte :
 * retrouver ou creer son profil, verifier son statut, puis donner un code a usage unique.
 */
class ConnexionKeycloak
{
    // duree de validite du code a usage unique (en secondes)
    const DUREE_CODE = 60;

    // attente maximum de keycloak a la deconnexion (en secondes), plus courte que celle de l'appli
    const DELAI_DECONNEXION = 3;

    /**
     * Retrouve l'utilisateur (ou le cree a sa premiere connexion) a partir de son identite Keycloak.
     *
     * @param  string  $identifiantKeycloak  le "sub" donne par Keycloak
     * @param  string  $email  e-mail universitaire
     * @param  bool  $emailVerifie  vrai si l'adresse a ete verifiee dans Keycloak
     * @param  string  $prenom  "given_name" de Keycloak
     * @param  string  $nom  "family_name" de Keycloak
     * @return Utilisateur l'utilisateur connecte (statut actif)
     *
     * @throws ConnexionRefuseeException e-mail non verifie, compte suspendu ou banni, universite inconnue
     */
    public function connecter(string $identifiantKeycloak, string $email, bool $emailVerifie, string $prenom, string $nom): Utilisateur
    {
        $email = strtolower(trim($email));

        if (! $emailVerifie) {
            throw new ConnexionRefuseeException(ConnexionRefuseeException::EMAIL_NON_VERIFIE);
        }

        // on cherche aussi par e-mail : un compte banni qui supprime puis recree son compte Keycloak
        // change d'identifiant mais garde son e-mail chez nous, il doit rester refuse
        $utilisateur = Utilisateur::where('identifiant_keycloak', $identifiantKeycloak)->first()
            ?? Utilisateur::where('email_universitaire', $email)->first();

        if ($utilisateur !== null) {
            if ($utilisateur->statut_compte === Utilisateur::STATUT_BANNI) {
                throw new ConnexionRefuseeException(ConnexionRefuseeException::COMPTE_BANNI);
            }
            if ($utilisateur->statut_compte === Utilisateur::STATUT_SUSPENDU) {
                throw new ConnexionRefuseeException(ConnexionRefuseeException::COMPTE_SUSPENDU);
            }

            $utilisateur->identifiant_keycloak = $identifiantKeycloak;
            $utilisateur->date_derniere_connexion = now();
            $utilisateur->save();

            return $utilisateur;
        }

        // premiere connexion : on rattache a l'universite grace au domaine de l'e-mail
        $universite = Universite::pourEmail($email);
        if ($universite === null) {
            throw new ConnexionRefuseeException(ConnexionRefuseeException::UNIVERSITE_INCONNUE);
        }

        return DB::transaction(function () use ($universite, $identifiantKeycloak, $email, $prenom, $nom) {
            $utilisateur = Utilisateur::create([
                'identifiant_keycloak' => $identifiantKeycloak,
                'email_universitaire' => $email,
                'prenom' => $prenom,
                'nom' => $nom,
                // etud.univ-pau.fr = etudiant, univ-pau.fr = personnel
                'type_membre' => str_contains($email, '@etud.') ? Utilisateur::TYPE_ETUDIANT : Utilisateur::TYPE_PERSONNEL,
                'role_utilisateur' => Utilisateur::ROLE_MEMBRE,
                'statut_compte' => Utilisateur::STATUT_ACTIF,
                'date_derniere_connexion' => now(),
                'id_universite' => $universite->id_universite,
            ]);

            $universite->increment('nb_personnes');

            return $utilisateur;
        });
    }

    /**
     * Cree le code a usage unique (valable 60 s) que l'appli echangera contre un jeton Sanctum (TS07).
     * Le jeton n'est jamais mis dans une adresse : seulement ce code.
     *
     * @param  string|null  $jetonKeycloak  refresh token Keycloak, garde chiffre pour la deconnexion (TS11)
     * @return string le code a mettre dans le deep link
     */
    public function creerCodeUnique(Utilisateur $utilisateur, ?string $jetonKeycloak = null): string
    {
        $code = Str::random(64);

        Cache::put(self::cleCode($code), $utilisateur->id_utilisateur, self::DUREE_CODE);

        if ($jetonKeycloak !== null) {
            Cache::put(self::cleJetonKeycloak($code), Crypt::encryptString($jetonKeycloak), self::DUREE_CODE);
        }

        return $code;
    }

    /**
     * Retrouve l'utilisateur d'un code a usage unique (TS07).
     * Cache::pull lit et supprime le code en meme temps : il ne peut servir qu'une fois.
     *
     * @return Utilisateur|null null si le code est inconnu, expire ou deja utilise
     */
    public function echangerCode(string $code): ?Utilisateur
    {
        $idUtilisateur = Cache::pull(self::cleCode($code));

        if ($idUtilisateur === null) {
            return null;
        }

        return Utilisateur::find($idUtilisateur);
    }

    /**
     * Refresh token Keycloak associe a un code, toujours chiffre (TS11). Lu une seule fois, comme le code.
     *
     * @return string|null null si la connexion n'en a pas fourni
     */
    public function reprendreJetonKeycloak(string $code): ?string
    {
        return Cache::pull(self::cleJetonKeycloak($code));
    }

    /**
     * Ferme la session Keycloak de serveur a serveur (TS11) : la prochaine connexion redemande le mot de passe.
     * Une panne de Keycloak ne doit pas empecher le membre de se deconnecter, on la note seulement dans les logs.
     *
     * @param  string  $jetonChiffre  refresh token chiffre, garde avec le jeton Sanctum
     */
    public function fermerSessionKeycloak(string $jetonChiffre): void
    {
        $keycloak = config('services.keycloak');
        $adresse = rtrim($keycloak['base_url'], '/').'/realms/'.$keycloak['realms'].'/protocol/openid-connect/logout';

        try {
            $reponse = Http::asForm()->timeout(self::DELAI_DECONNEXION)->post($adresse, [
                'client_id' => $keycloak['client_id'],
                'client_secret' => $keycloak['client_secret'],
                'refresh_token' => Crypt::decryptString($jetonChiffre),
            ]);
        } catch (ConnectionException|DecryptException $e) {
            // jamais le jeton dans les logs, seulement le type d'erreur
            Log::warning('Session Keycloak non fermée : '.class_basename($e));

            return;
        }

        // 400 = session deja terminee chez keycloak, il n'y a plus rien a fermer
        if ($reponse->failed() && $reponse->status() !== 400) {
            Log::warning('Session Keycloak non fermée : réponse '.$reponse->status());
        }
    }

    /**
     * Adresse de fin de session de Keycloak (end_session_endpoint) pour la deconnexion (TS10).
     * On prend l'adresse publique : c'est le telephone qui l'ouvre, pas l'api.
     */
    public function adresseDeconnexionKeycloak(): string
    {
        $keycloak = config('services.keycloak');

        return rtrim($keycloak['public_url'], '/').'/realms/'.$keycloak['realms']
            .'/protocol/openid-connect/logout?'.http_build_query(['client_id' => $keycloak['client_id']]);
    }

    /**
     * Cle du cache pour un code (on stocke seulement son empreinte, pas le code lui-meme).
     */
    public static function cleCode(string $code): string
    {
        return 'connexion_code:'.hash('sha256', $code);
    }

    private static function cleJetonKeycloak(string $code): string
    {
        return 'connexion_jeton_keycloak:'.hash('sha256', $code);
    }
}
