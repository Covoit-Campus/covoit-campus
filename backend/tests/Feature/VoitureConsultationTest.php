<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VoitureConsultationTest extends TestCase
{
    use RefreshDatabase;

    private function creerVoiture(): Voiture
    {
        return Voiture::factory()->create([
            'plaque_immatriculation' => 'AB-123-CD',
            'marque' => 'Peugeot',
            'modele' => '208',
            'annee' => 2019,
            'couleur' => 'Grise',
            'nb_places' => 4,
            'vignette_critair' => 1,
        ]);
    }

    public function test_le_proprietaire_voit_sa_voiture_et_peut_la_modifier(): void
    {
        $voiture = $this->creerVoiture();
        Sanctum::actingAs($voiture->conducteur);

        $this->getJson('/api/v1/voitures/AB-123-CD')
            ->assertOk()
            ->assertExactJson(['data' => [
                'plaque_immatriculation' => 'AB-123-CD',
                'marque' => 'Peugeot',
                'modele' => '208',
                'annee' => 2019,
                'couleur' => 'Grise',
                'nb_places' => 4,
                'vignette_critair' => 1,
                'photo_url_voiture' => null,
                'peut_modifier' => true,
            ]]);
    }

    public function test_un_autre_membre_voit_la_voiture_sans_pouvoir_la_modifier(): void
    {
        $this->creerVoiture();
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson('/api/v1/voitures/AB-123-CD')
            ->assertOk()
            ->assertJsonPath('data.marque', 'Peugeot')
            ->assertJsonPath('data.peut_modifier', false)
            // ni l'identifiant interne du proprietaire ni la plaque ne sortent
            ->assertJsonMissingPath('data.id_conducteur')
            ->assertJsonMissingPath('data.plaque_immatriculation');
    }

    public function test_la_plaque_en_minuscules_est_retrouvee(): void
    {
        $voiture = $this->creerVoiture();
        Sanctum::actingAs($voiture->conducteur);

        $this->getJson('/api/v1/voitures/ab-123-cd')
            ->assertOk()
            ->assertJsonPath('data.plaque_immatriculation', 'AB-123-CD');
    }

    public function test_voiture_inconnue_renvoie_404(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson('/api/v1/voitures/ZZ-999-ZZ')
            ->assertNotFound()
            ->assertExactJson(['message' => 'Ressource introuvable.']);
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->creerVoiture();

        $this->getJson('/api/v1/voitures/AB-123-CD')
            ->assertUnauthorized()
            ->assertExactJson(['message' => 'Vous devez être connecté.']);
    }

    public function test_compte_suspendu_renvoie_403(): void
    {
        $this->creerVoiture();
        Sanctum::actingAs(Utilisateur::factory()->create(['statut_compte' => Utilisateur::STATUT_SUSPENDU]));

        $this->getJson('/api/v1/voitures/AB-123-CD')->assertForbidden();
    }

    public function test_policy_modification_et_suppression_reservees_au_proprietaire(): void
    {
        $voiture = $this->creerVoiture();
        $proprietaire = $voiture->conducteur;
        $autre = Utilisateur::factory()->create();

        $this->assertTrue($proprietaire->can('view', $voiture));
        $this->assertTrue($autre->can('view', $voiture));

        $this->assertTrue($proprietaire->can('update', $voiture));
        $this->assertTrue($proprietaire->can('delete', $voiture));
        $this->assertFalse($autre->can('update', $voiture));
        $this->assertFalse($autre->can('delete', $voiture));
    }
}
