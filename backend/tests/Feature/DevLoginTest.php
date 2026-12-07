<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DevLoginTest extends TestCase
{
    use RefreshDatabase;

    public function test_dev_login_donne_un_jeton_utilisable(): void
    {
        $token = $this->postJson('/api/v1/dev/login')
            ->assertOk()
            ->assertJsonPath('utilisateur.email', 'test@etud.univ-pau.fr')
            ->json('token');

        $this->withToken($token)
            ->getJson('/api/v1/user')
            ->assertOk()
            ->assertJsonPath('email', 'test@etud.univ-pau.fr');
    }

    public function test_dev_login_ne_cree_pas_deux_fois_l_utilisateur(): void
    {
        $this->postJson('/api/v1/dev/login')->assertOk();
        $this->postJson('/api/v1/dev/login')->assertOk();

        $this->assertSame(1, User::count());
    }
}
