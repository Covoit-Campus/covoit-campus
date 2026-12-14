<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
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
