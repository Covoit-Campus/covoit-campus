<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use App\Services\ConnexionKeycloak;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request as RequeteHttp;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class DeconnexionTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config(['services.keycloak.public_url' => 'http://localhost:8080']);
        config(['services.keycloak.realms' => 'covoitcampus']);
        config(['services.keycloak.client_id' => 'covoit-api']);
        config(['services.keycloak.client_secret' => 'secret-test']);
        config(['services.keycloak.base_url' => 'http://keycloak:8080']);

        // aucun test ne doit appeler un vrai keycloak
        Http::preventStrayRequests();
    }

    /**
     * Oublie l'utilisateur deja connecte entre deux requetes du meme test
     * (sinon laravel le garde en memoire et ne relit pas le jeton).
     */
    private function nouvelleRequete(): void
    {
        $this->app['auth']->forgetGuards();
    }

    public function test_deconnexion_avec_un_jeton_valide(): void
    {
        $utilisateur = Utilisateur::factory()->create();
        $jeton = $utilisateur->createToken('Pixel 7')->plainTextToken;

        $this->withToken($jeton)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('message', 'Vous êtes déconnecté.')
            ->assertJsonPath('keycloak_logout_url', 'http://localhost:8080/realms/covoitcampus/protocol/openid-connect/logout?client_id=covoit-api');

        $this->assertSame(0, $utilisateur->tokens()->count());
    }

    public function test_le_jeton_ne_marche_plus_apres_la_deconnexion(): void
    {
        $jeton = Utilisateur::factory()->create()->createToken('Pixel 7')->plainTextToken;

        $this->withToken($jeton)->getJson('/api/v1/user')->assertOk();
        $this->nouvelleRequete();
        $this->withToken($jeton)->postJson('/api/v1/auth/logout')->assertOk();
        $this->nouvelleRequete();

        $this->withToken($jeton)->getJson('/api/v1/user')->assertUnauthorized();
    }

    /**
     * Connexion complete avec un refresh token keycloak, renvoie le jeton Sanctum.
     */
    private function connecterAvecKeycloak(Utilisateur $utilisateur): string
    {
        $code = app(ConnexionKeycloak::class)->creerCodeUnique($utilisateur, 'refresh-secret');

        return $this->postJson('/api/v1/auth/token', ['code' => $code])->assertOk()->json('token');
    }

    public function test_la_deconnexion_ferme_la_session_keycloak(): void
    {
        Http::fake(['keycloak:8080/*' => Http::response('', 204)]);
        $utilisateur = Utilisateur::factory()->create();
        $jeton = $this->connecterAvecKeycloak($utilisateur);

        $this->withToken($jeton)->postJson('/api/v1/auth/logout')->assertOk();

        Http::assertSentCount(1);
        Http::assertSent(fn (RequeteHttp $requete) => $requete->method() === 'POST'
            // le refresh token est dans le corps de la requete, jamais dans l'adresse
            && $requete->url() === 'http://keycloak:8080/realms/covoitcampus/protocol/openid-connect/logout'
            && $requete->data() === [
                'client_id' => 'covoit-api',
                'client_secret' => 'secret-test',
                'refresh_token' => 'refresh-secret',
            ]);
        $this->assertSame(0, $utilisateur->tokens()->count());
    }

    public function test_le_refresh_token_keycloak_est_chiffre_et_jamais_renvoye(): void
    {
        $utilisateur = Utilisateur::factory()->create();
        $code = app(ConnexionKeycloak::class)->creerCodeUnique($utilisateur, 'refresh-secret');

        $reponse = $this->postJson('/api/v1/auth/token', ['code' => $code])->assertOk();

        $this->assertStringNotContainsString('refresh-secret', (string) $reponse->getContent());
        $enBase = $utilisateur->tokens()->sole()->getAttribute('jeton_keycloak');
        $this->assertNotNull($enBase);
        $this->assertStringNotContainsString('refresh-secret', $enBase);
    }

    public function test_keycloak_en_panne_n_empeche_pas_la_deconnexion(): void
    {
        $utilisateur = Utilisateur::factory()->create();

        $jeton = $this->connecterAvecKeycloak($utilisateur);
        Http::fake(['keycloak:8080/*' => Http::failedConnection()]);
        $this->withToken($jeton)->postJson('/api/v1/auth/logout')->assertOk();

        $this->assertSame(0, $utilisateur->tokens()->count());
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->postJson('/api/v1/auth/logout')
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Vous devez être connecté.');
    }

    public function test_les_autres_appareils_restent_connectes(): void
    {
        $utilisateur = Utilisateur::factory()->create();
        $jetonPixel = $utilisateur->createToken('Pixel 7')->plainTextToken;
        $jetonIphone = $utilisateur->createToken('iPhone')->plainTextToken;

        $this->withToken($jetonPixel)->postJson('/api/v1/auth/logout')->assertOk();
        $this->nouvelleRequete();

        $this->withToken($jetonIphone)->getJson('/api/v1/user')->assertOk();
        $this->assertSame(['iPhone'], $utilisateur->tokens()->pluck('name')->all());
    }

    public function test_un_compte_suspendu_peut_quand_meme_se_deconnecter(): void
    {
        $utilisateur = Utilisateur::factory()->create(['statut_compte' => Utilisateur::STATUT_SUSPENDU]);
        $jeton = $utilisateur->createToken('Pixel 7')->plainTextToken;

        $this->withToken($jeton)->postJson('/api/v1/auth/logout')->assertOk();

        $this->assertSame(0, $utilisateur->tokens()->count());
    }
}
