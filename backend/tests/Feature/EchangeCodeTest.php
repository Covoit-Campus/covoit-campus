<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use App\Services\ConnexionKeycloak;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class EchangeCodeTest extends TestCase
{
    use RefreshDatabase;

    /**
     * Fait comme le retour de Keycloak : un membre et son code a usage unique.
     *
     * @param  array<string, mixed>  $champs
     * @return array{0: Utilisateur, 1: string}
     */
    private function membreAvecCode(array $champs = []): array
    {
        $utilisateur = Utilisateur::factory()->create($champs);
        $code = app(ConnexionKeycloak::class)->creerCodeUnique($utilisateur);

        return [$utilisateur, $code];
    }

    public function test_le_code_donne_un_jeton_utilisable(): void
    {
        [$utilisateur, $code] = $this->membreAvecCode();

        $reponse = $this->postJson('/api/v1/auth/token', ['code' => $code, 'appareil' => 'Pixel 7'])
            ->assertOk()
            ->assertJsonPath('type', 'Bearer')
            ->assertJsonPath('role', Utilisateur::ROLE_MEMBRE)
            ->assertJsonStructure(['token', 'type', 'expire_le', 'role']);

        $this->assertSame('Pixel 7', $utilisateur->tokens()->sole()->name);

        // le jeton recu ouvre les routes des membres connectes
        $this->withToken($reponse->json('token'))
            ->getJson('/api/v1/user')
            ->assertOk()
            ->assertJsonPath('id_utilisateur', $utilisateur->id_utilisateur);
    }

    public function test_le_role_renvoye_est_celui_du_compte(): void
    {
        [, $code] = $this->membreAvecCode(['role_utilisateur' => Utilisateur::ROLE_ADMIN_ETABLISSEMENT]);

        $this->postJson('/api/v1/auth/token', ['code' => $code])
            ->assertOk()
            ->assertJsonPath('role', Utilisateur::ROLE_ADMIN_ETABLISSEMENT);
    }

    public function test_le_code_ne_marche_qu_une_fois(): void
    {
        [, $code] = $this->membreAvecCode();

        $this->postJson('/api/v1/auth/token', ['code' => $code])->assertOk();

        $this->postJson('/api/v1/auth/token', ['code' => $code])
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Code de connexion invalide ou expiré.');
    }

    public function test_code_inconnu_renvoie_401(): void
    {
        $this->postJson('/api/v1/auth/token', ['code' => 'nimportequoi'])
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Code de connexion invalide ou expiré.');
    }

    public function test_code_expire_apres_60_secondes_renvoie_401(): void
    {
        [, $code] = $this->membreAvecCode();

        $this->travel(61)->seconds();

        $this->postJson('/api/v1/auth/token', ['code' => $code])->assertUnauthorized();
    }

    public function test_sans_code_renvoie_422(): void
    {
        $this->postJson('/api/v1/auth/token', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('code');
    }

    public function test_un_seul_jeton_par_appareil(): void
    {
        [$utilisateur, $code] = $this->membreAvecCode();
        $this->postJson('/api/v1/auth/token', ['code' => $code, 'appareil' => 'Pixel 7'])->assertOk();

        $code = app(ConnexionKeycloak::class)->creerCodeUnique($utilisateur);
        $this->postJson('/api/v1/auth/token', ['code' => $code, 'appareil' => 'Pixel 7'])->assertOk();

        $code = app(ConnexionKeycloak::class)->creerCodeUnique($utilisateur);
        $this->postJson('/api/v1/auth/token', ['code' => $code, 'appareil' => 'iPhone'])->assertOk();

        // 2 appareils = 2 jetons, l'ancien jeton du Pixel a ete remplace
        $this->assertSame(2, $utilisateur->tokens()->count());
    }

    public function test_compte_banni_avant_l_echange_renvoie_403(): void
    {
        [$utilisateur, $code] = $this->membreAvecCode();
        $utilisateur->update(['statut_compte' => Utilisateur::STATUT_BANNI]);

        $this->postJson('/api/v1/auth/token', ['code' => $code])
            ->assertForbidden()
            ->assertJsonPath('message', 'Votre compte est suspendu ou banni.');

        $this->assertSame(0, $utilisateur->tokens()->count());
    }

    public function test_compte_suspendu_apres_connexion_perd_l_acces(): void
    {
        [$utilisateur, $code] = $this->membreAvecCode();
        $jeton = $this->postJson('/api/v1/auth/token', ['code' => $code])->json('token');

        $utilisateur->update(['statut_compte' => Utilisateur::STATUT_SUSPENDU]);

        $this->withToken($jeton)
            ->getJson('/api/v1/me')
            ->assertForbidden()
            ->assertJsonPath('message', 'Votre compte est suspendu ou banni.');

        // ses jetons sont supprimes, il devra se reconnecter quand il sera debloque
        $this->assertSame(0, $utilisateur->tokens()->count());
    }

    public function test_compte_banni_apres_connexion_perd_tous_ses_jetons(): void
    {
        [$utilisateur, $code] = $this->membreAvecCode();
        $jeton = $this->postJson('/api/v1/auth/token', ['code' => $code, 'appareil' => 'Pixel 7'])->json('token');
        $utilisateur->createToken('iPhone');
        $autreMembre = Utilisateur::factory()->create();
        $autreMembre->createToken('Pixel 7');

        $utilisateur->update(['statut_compte' => Utilisateur::STATUT_BANNI]);

        $this->withToken($jeton)
            ->getJson('/api/v1/me')
            ->assertForbidden()
            ->assertJsonPath('message', 'Votre compte est suspendu ou banni.');

        // deconnecte de tous ses appareils, sans toucher aux autres membres
        $this->assertSame(0, $utilisateur->tokens()->count());
        $this->assertSame(1, $autreMembre->tokens()->count());
    }

    public function test_le_jeton_expire_au_bout_de_30_jours(): void
    {
        [, $code] = $this->membreAvecCode();
        $jeton = $this->postJson('/api/v1/auth/token', ['code' => $code])->json('token');

        $this->travel(31)->days();

        $this->withToken($jeton)->getJson('/api/v1/user')->assertUnauthorized();
    }

    public function test_trop_d_essais_renvoie_429(): void
    {
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/auth/token', ['code' => 'faux-'.$i])->assertUnauthorized();
        }

        $this->postJson('/api/v1/auth/token', ['code' => 'faux-11'])
            ->assertTooManyRequests()
            ->assertJsonPath('message', 'Trop de requêtes, réessayez plus tard.');
    }
}
