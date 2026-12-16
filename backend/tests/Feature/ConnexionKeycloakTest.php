<?php

namespace Tests\Feature;

use App\Models\Universite;
use App\Models\Utilisateur;
use App\Services\ConnexionKeycloak;
use App\Socialite\KeycloakProvider;
use Database\Seeders\UniversiteSeeder;
use GuzzleHttp\Exception\ConnectException;
use GuzzleHttp\Psr7\Request as RequeteGuzzle;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Laravel\Socialite\Facades\Socialite;
use Laravel\Socialite\Two\InvalidStateException;
use Laravel\Socialite\Two\User as UtilisateurSocialite;
use Mockery;
use Tests\TestCase;

class ConnexionKeycloakTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed(UniversiteSeeder::class);
    }

    /**
     * Identite renvoyee par Keycloak (on peut changer certains champs).
     *
     * @param  array<string, mixed>  $modifs
     * @return array<string, mixed>
     */
    private function identite(array $modifs = []): array
    {
        return array_merge([
            'sub' => 'kc-lea-123',
            'email' => 'lea.martin@etud.univ-pau.fr',
            'email_verified' => true,
            'given_name' => 'Léa',
            'family_name' => 'Martin',
        ], $modifs);
    }

    /**
     * Remplace Keycloak par un faux qui renvoie cette identite (ou qui plante).
     *
     * @param  array<string, mixed>|\Throwable  $reponse
     */
    private function simulerKeycloak(array|\Throwable $reponse, ?string $refreshToken = null): void
    {
        $fournisseur = Mockery::mock(KeycloakProvider::class);
        $fournisseur->shouldReceive('redirectUrl')->andReturnSelf();

        if ($reponse instanceof \Throwable) {
            $fournisseur->shouldReceive('user')->andThrow($reponse);
        } else {
            $utilisateur = (new UtilisateurSocialite)->setRaw($reponse)->map([
                'id' => $reponse['sub'],
                'email' => $reponse['email'],
            ]);
            $utilisateur->refreshToken = $refreshToken;
            $fournisseur->shouldReceive('user')->andReturn($utilisateur);
        }

        Socialite::shouldReceive('driver')->with('keycloak')->andReturn($fournisseur);
    }

    /**
     * Appelle le callback et renvoie les parametres du deep link.
     *
     * @return array<string, string>
     */
    private function retourKeycloak(string $requete = '?code=abc&state=xyz'): array
    {
        $lien = $this->get('/auth/keycloak/callback'.$requete)->assertRedirect()->headers->get('Location');

        $this->assertStringStartsWith('covoitcampus://auth?', $lien);
        parse_str((string) parse_url($lien, PHP_URL_QUERY), $parametres);

        return $parametres;
    }

    public function test_la_page_de_connexion_utilise_l_adresse_publique_et_pkce(): void
    {
        $this->configurerKeycloak();

        $lien = $this->get('/auth/keycloak')->assertRedirect()->headers->get('Location');

        $this->assertStringStartsWith('http://localhost:8080/realms/covoitcampus/protocol/openid-connect/auth?', $lien);
        $this->assertStringContainsString('client_id=covoit-api', $lien);
        $this->assertStringContainsString('code_challenge_method=S256', $lien);
        $this->assertStringContainsString(urlencode(url('/auth/keycloak/callback')), $lien);
        $this->assertStringNotContainsString('prompt=', $lien);
    }

    public function test_creer_un_compte_ouvre_la_page_d_inscription(): void
    {
        $this->configurerKeycloak();

        $lien = $this->get('/auth/keycloak?inscription=1')->assertRedirect()->headers->get('Location');

        $this->assertStringContainsString('prompt=create', $lien);
        $this->assertStringContainsString('code_challenge_method=S256', $lien);
    }

    public function test_premiere_connexion_cree_le_profil(): void
    {
        $this->simulerKeycloak($this->identite());

        $parametres = $this->retourKeycloak();

        $utilisateur = Utilisateur::sole();
        $this->assertSame('kc-lea-123', $utilisateur->identifiant_keycloak);
        $this->assertSame('lea.martin@etud.univ-pau.fr', $utilisateur->email_universitaire);
        $this->assertSame('Léa', $utilisateur->prenom);
        $this->assertSame('Martin', $utilisateur->nom);
        $this->assertSame(Utilisateur::TYPE_ETUDIANT, $utilisateur->type_membre);
        $this->assertSame(Utilisateur::ROLE_MEMBRE, $utilisateur->role_utilisateur);
        $this->assertSame(Utilisateur::STATUT_ACTIF, $utilisateur->statut_compte);
        $this->assertNotNull($utilisateur->date_derniere_connexion);

        $uppa = Universite::sole();
        $this->assertSame($uppa->id_universite, $utilisateur->id_universite);
        $this->assertSame(1, $uppa->nb_personnes);

        // le deep link contient un code a usage unique, rattache a l'utilisateur
        $this->assertArrayHasKey('code', $parametres);
        $this->assertSame($utilisateur->id_utilisateur, Cache::get(ConnexionKeycloak::cleCode($parametres['code'])));
    }

    public function test_le_refresh_token_keycloak_est_garde_avec_le_jeton(): void
    {
        $this->simulerKeycloak($this->identite(), 'refresh-secret');

        $parametres = $this->retourKeycloak();
        // seul le code part dans le deep link
        $this->assertSame(['code'], array_keys($parametres));

        $this->postJson('/api/v1/auth/token', ['code' => $parametres['code']])->assertOk();

        $enBase = Utilisateur::sole()->tokens()->sole()->getAttribute('jeton_keycloak');
        $this->assertSame('refresh-secret', Crypt::decryptString($enBase));
    }

    public function test_connexion_suivante_ne_cree_pas_de_doublon(): void
    {
        $this->simulerKeycloak($this->identite());

        $this->retourKeycloak();
        $this->retourKeycloak();

        $this->assertSame(1, Utilisateur::count());
        $this->assertSame(1, Universite::sole()->nb_personnes);
    }

    public function test_un_nouvel_identifiant_keycloak_garde_le_meme_profil(): void
    {
        // son compte keycloak a ete recree : nouvel identifiant mais meme e-mail
        $membre = Utilisateur::factory()->create([
            'identifiant_keycloak' => 'ancien-identifiant',
            'email_universitaire' => 'lea.martin@etud.univ-pau.fr',
            'id_universite' => Universite::sole()->id_universite,
        ]);
        $this->simulerKeycloak($this->identite(['sub' => 'nouvel-identifiant']));

        $this->assertArrayHasKey('code', $this->retourKeycloak());

        $utilisateur = Utilisateur::sole();
        $this->assertSame($membre->id_utilisateur, $utilisateur->id_utilisateur);
        $this->assertSame('nouvel-identifiant', $utilisateur->identifiant_keycloak);
    }

    public function test_rattache_a_la_bonne_universite_parmi_plusieurs(): void
    {
        $uppa = Universite::sole();
        $bordeaux = Universite::factory()->create(['nom_domaine_email' => 'u-bordeaux.fr,etu.u-bordeaux.fr']);
        $this->simulerKeycloak($this->identite(['email' => 'lea.martin@etu.u-bordeaux.fr']));

        $this->retourKeycloak();

        $this->assertSame($bordeaux->id_universite, Utilisateur::sole()->id_universite);
        $this->assertSame(1, $bordeaux->refresh()->nb_personnes);
        $this->assertSame(0, $uppa->refresh()->nb_personnes);
    }

    public function test_adresse_du_personnel(): void
    {
        $this->simulerKeycloak($this->identite(['sub' => 'kc-prof', 'email' => 'jean.dupont@univ-pau.fr']));

        $this->retourKeycloak();

        $this->assertSame(Utilisateur::TYPE_PERSONNEL, Utilisateur::sole()->type_membre);
    }

    public function test_compte_banni_refuse(): void
    {
        Utilisateur::factory()->banni()->create([
            'identifiant_keycloak' => 'kc-lea-123',
            'id_universite' => Universite::sole()->id_universite,
        ]);
        $this->simulerKeycloak($this->identite());

        $parametres = $this->retourKeycloak();

        $this->assertSame('compte_banni', $parametres['erreur']);
        $this->assertArrayHasKey('message', $parametres);
        $this->assertArrayNotHasKey('code', $parametres);
    }

    public function test_compte_banni_reste_refuse_avec_un_nouveau_compte_keycloak(): void
    {
        // meme e-mail, mais il a recree son compte keycloak (nouvel identifiant)
        Utilisateur::factory()->banni()->create([
            'identifiant_keycloak' => 'ancien-identifiant',
            'email_universitaire' => 'lea.martin@etud.univ-pau.fr',
            'id_universite' => Universite::sole()->id_universite,
        ]);
        $this->simulerKeycloak($this->identite(['sub' => 'nouvel-identifiant']));

        $this->assertSame('compte_banni', $this->retourKeycloak()['erreur']);
    }

    public function test_compte_suspendu_refuse(): void
    {
        Utilisateur::factory()->create([
            'identifiant_keycloak' => 'kc-lea-123',
            'statut_compte' => Utilisateur::STATUT_SUSPENDU,
            'id_universite' => Universite::sole()->id_universite,
        ]);
        $this->simulerKeycloak($this->identite());

        $this->assertSame('compte_suspendu', $this->retourKeycloak()['erreur']);
    }

    public function test_email_non_verifie_refuse(): void
    {
        $this->simulerKeycloak($this->identite(['email_verified' => false]));

        $this->assertSame('email_non_verifie', $this->retourKeycloak()['erreur']);
        $this->assertSame(0, Utilisateur::count());
    }

    public function test_universite_non_partenaire_refusee(): void
    {
        $this->simulerKeycloak($this->identite(['email' => 'lea@gmail.com']));

        $this->assertSame('universite_inconnue', $this->retourKeycloak()['erreur']);
        $this->assertSame(0, Utilisateur::count());
    }

    public function test_domaine_qui_ressemble_a_un_partenaire_refuse(): void
    {
        $this->simulerKeycloak($this->identite(['email' => 'lea@faux-univ-pau.fr']));

        $this->assertSame('universite_inconnue', $this->retourKeycloak()['erreur']);
        $this->assertSame(0, Utilisateur::count());
    }

    public function test_keycloak_indisponible(): void
    {
        $this->simulerKeycloak(new ConnectException('injoignable', new RequeteGuzzle('POST', 'http://keycloak:8080')));

        $this->assertSame('keycloak_indisponible', $this->retourKeycloak()['erreur']);
    }

    public function test_connexion_annulee_sur_keycloak(): void
    {
        $this->assertSame('connexion_annulee', $this->retourKeycloak('?error=access_denied')['erreur']);
    }

    public function test_session_expiree_pendant_la_connexion(): void
    {
        // le "state" renvoye par keycloak ne correspond plus a la session du navigateur
        $this->simulerKeycloak(new InvalidStateException);

        $parametres = $this->retourKeycloak();

        $this->assertSame('session_expiree', $parametres['erreur']);
        $this->assertArrayNotHasKey('code', $parametres);
    }

    public function test_trop_d_appels_renvoie_429_sur_toutes_les_routes_de_connexion(): void
    {
        $this->configurerKeycloak();

        for ($i = 0; $i < 10; $i++) {
            $this->get('/auth/keycloak')->assertRedirect();
        }

        // le compteur est commun aux trois routes
        $this->get('/auth/keycloak')->assertTooManyRequests();
        $this->get('/auth/keycloak/callback?error=access_denied')->assertTooManyRequests();
        $this->postJson('/api/v1/auth/token', ['code' => 'peu-importe'])->assertTooManyRequests();

        // une minute plus tard, la connexion remarche
        $this->travel(61)->seconds();
        $this->get('/auth/keycloak')->assertRedirect();
    }

    public function test_le_code_expire_apres_60_secondes(): void
    {
        $this->simulerKeycloak($this->identite());
        $code = $this->retourKeycloak()['code'];

        $this->travel(61)->seconds();

        $this->assertNull(Cache::get(ConnexionKeycloak::cleCode($code)));
    }

    private function configurerKeycloak(): void
    {
        config(['services.keycloak' => [
            'client_id' => 'covoit-api',
            'client_secret' => 'secret-test',
            'redirect' => 'http://localhost:8000/auth/keycloak/callback',
            'base_url' => 'http://keycloak:8080',
            'public_url' => 'http://localhost:8080',
            'realms' => 'covoitcampus',
        ]]);
    }
}
