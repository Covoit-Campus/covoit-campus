<?php

namespace Tests\Feature;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use RuntimeException;
use Tests\TestCase;

class ErreursApiTest extends TestCase
{
    public function test_route_inconnue_renvoie_404_en_json(): void
    {
        $this->getJson('/api/v1/existe-pas')
            ->assertNotFound()
            ->assertExactJson(['message' => 'Ressource introuvable.']);
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->getJson('/api/v1/user')
            ->assertUnauthorized()
            ->assertExactJson(['message' => 'Vous devez être connecté.']);
    }

    public function test_mauvaise_methode_renvoie_405(): void
    {
        $this->postJson('/api/v1/health')
            ->assertStatus(405)
            ->assertExactJson(['message' => 'Méthode non autorisée.']);
    }

    public function test_validation_renvoie_422_avec_le_detail_des_champs(): void
    {
        Route::post('/api/test/validation', function (Request $request) {
            $request->validate(['places' => 'required|integer']);
        });

        $this->postJson('/api/test/validation', ['places' => 'abc'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Les données envoyées sont invalides.')
            ->assertJsonValidationErrors(['places']);
    }

    public function test_conflit_garde_le_message_metier(): void
    {
        Route::get('/api/test/conflit', fn () => abort(409, 'Plus de place disponible.'));

        $this->getJson('/api/test/conflit')
            ->assertStatus(409)
            ->assertExactJson(['message' => 'Plus de place disponible.']);
    }

    public function test_erreur_serveur_ne_montre_pas_le_detail_hors_debug(): void
    {
        config(['app.debug' => false]);
        Route::get('/api/test/plantage', fn () => throw new RuntimeException('detail interne'));

        $this->getJson('/api/test/plantage')
            ->assertStatus(500)
            ->assertExactJson(['message' => 'Erreur interne du serveur.']);
    }
}
