<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use Database\Seeders\UniversiteSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DevLoginTest extends TestCase
{
    use RefreshDatabase;

    public function test_dev_login_donne_un_jeton_utilisable(): void
    {
        $this->seed(UniversiteSeeder::class);

        $token = $this->postJson('/api/v1/dev/login')
            ->assertOk()
            ->assertJsonPath('utilisateur.email', 'test@etud.univ-pau.fr')
            ->assertJsonPath('utilisateur.topic_push', 'dev-utilisateur-test')
            ->json('token');

        $this->withToken($token)
            ->getJson('/api/v1/user')
            ->assertOk()
            ->assertJsonPath('email_universitaire', 'test@etud.univ-pau.fr');
    }

    public function test_dev_login_renvoie_le_role_du_compte(): void
    {
        $this->seed(UniversiteSeeder::class);

        $this->postJson('/api/v1/dev/login')
            ->assertOk()
            ->assertJsonPath('utilisateur.role_utilisateur', Utilisateur::ROLE_MEMBRE);

        // role change a la main en base pour tester l'accueil des administrateurs
        Utilisateur::query()->update(['role_utilisateur' => Utilisateur::ROLE_ADMIN_APP]);

        $this->postJson('/api/v1/dev/login')
            ->assertOk()
            ->assertJsonPath('utilisateur.role_utilisateur', Utilisateur::ROLE_ADMIN_APP);
    }

    public function test_dev_login_ne_cree_pas_deux_fois_l_utilisateur(): void
    {
        $this->seed(UniversiteSeeder::class);

        $this->postJson('/api/v1/dev/login')->assertOk();
        $this->postJson('/api/v1/dev/login')->assertOk();

        $this->assertSame(1, Utilisateur::count());
    }

    public function test_dev_login_sans_seed_renvoie_409(): void
    {
        $this->postJson('/api/v1/dev/login')
            ->assertStatus(409)
            ->assertJsonPath('message', 'Aucune université pour etud.univ-pau.fr : lancez php artisan db:seed.');
    }
}
