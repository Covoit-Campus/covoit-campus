<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class VoitureAjoutTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $utilisateur;

    protected function setUp(): void
    {
        parent::setUp();
        $this->utilisateur = Utilisateur::factory()->create();
    }

    /**
     * @param  array<string, mixed>  $remplacements
     * @return array<string, mixed>
     */
    private function voiture(array $remplacements = []): array
    {
        return array_merge([
            'plaque_immatriculation' => 'AB-123-CD',
            'marque' => 'Peugeot',
            'modele' => '208',
            'couleur' => 'Grise',
            'annee' => 2019,
            'nb_places' => 5,
            'vignette_critair' => 1,
        ], $remplacements);
    }

    public function test_le_membre_ajoute_sa_voiture(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture())
            ->assertCreated()
            ->assertExactJson(['data' => [
                'plaque_immatriculation' => 'AB-123-CD',
                'marque' => 'Peugeot',
                'modele' => '208',
                'annee' => 2019,
                'couleur' => 'Grise',
                'nb_places' => 5,
                'vignette_critair' => 1,
                'photo_url_voiture' => null,
                'peut_modifier' => true,
            ]]);

        $this->assertDatabaseHas('voiture', [
            'plaque_immatriculation' => 'AB-123-CD',
            'id_conducteur' => $this->utilisateur->id_utilisateur,
        ]);
    }

    public function test_la_voiture_apparait_ensuite_dans_le_profil(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture())->assertCreated();

        $this->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonCount(1, 'data.voitures')
            ->assertJsonPath('data.voitures.0.plaque_immatriculation', 'AB-123-CD');
    }

    public function test_la_plaque_est_mise_en_majuscules(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture(['plaque_immatriculation' => ' ab-123-cd ']))
            ->assertCreated()
            ->assertJsonPath('data.plaque_immatriculation', 'AB-123-CD');
    }

    public function test_l_annee_est_facultative(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $donnees = $this->voiture();
        unset($donnees['annee']);

        $this->postJson('/api/v1/voitures', $donnees)
            ->assertCreated()
            ->assertJsonPath('data.annee', null);
    }

    public function test_la_vignette_critair_est_facultative(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $donnees = $this->voiture();
        unset($donnees['vignette_critair']);

        $this->postJson('/api/v1/voitures', $donnees)
            ->assertCreated()
            ->assertJsonPath('data.vignette_critair', null);
    }

    public function test_le_conducteur_envoye_par_l_appli_est_ignore(): void
    {
        $autre = Utilisateur::factory()->create();
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture(['id_conducteur' => $autre->id_utilisateur]))
            ->assertCreated();

        $this->assertSame(
            $this->utilisateur->id_utilisateur,
            (int) Voiture::findOrFail('AB-123-CD')->id_conducteur,
        );
    }

    public function test_champs_obligatoires_manquants_renvoient_422(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['plaque_immatriculation', 'marque', 'modele', 'couleur', 'nb_places'])
            ->assertJsonMissingValidationErrors(['annee', 'vignette_critair', 'photo'])
            ->assertJsonPath('errors.marque.0', 'La marque est obligatoire.');

        $this->assertDatabaseCount('voiture', 0);
    }

    public function test_champs_non_conformes_renvoient_422(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture([
            'plaque_immatriculation' => 'AB123CD',
            'annee' => 19,
            'nb_places' => 1,
            'vignette_critair' => 6,
        ]))
            ->assertUnprocessable()
            ->assertJsonPath('errors.plaque_immatriculation.0', "La plaque d'immatriculation doit être au format AB-123-CD.")
            ->assertJsonPath('errors.annee.0', "L'année doit être écrite sur 4 chiffres (ex : 2018).")
            ->assertJsonPath('errors.nb_places.0', 'Le véhicule doit avoir au moins 2 places.')
            ->assertJsonPath('errors.vignette_critair.0', "La vignette Crit'Air doit être un nombre de 0 à 5.");
    }

    public function test_plaque_deja_enregistree_renvoie_409(): void
    {
        Voiture::factory()->create(['plaque_immatriculation' => 'AB-123-CD']);
        Sanctum::actingAs($this->utilisateur);

        $this->postJson('/api/v1/voitures', $this->voiture(['plaque_immatriculation' => 'ab-123-cd']))
            ->assertStatus(409)
            ->assertExactJson(['message' => "Cette plaque d'immatriculation est déjà enregistrée pour un autre véhicule."]);

        $this->assertDatabaseCount('voiture', 1);
    }

    public function test_la_photo_est_redimensionnee_et_compressee(): void
    {
        Storage::fake('public');
        Sanctum::actingAs($this->utilisateur);

        $reponse = $this->post('/api/v1/voitures', $this->voiture([
            'photo' => UploadedFile::fake()->image('voiture.jpg', 3000, 2000)->size(3000),
        ]), ['Accept' => 'application/json'])->assertCreated();

        $chemin = Voiture::findOrFail('AB-123-CD')->photo_url_voiture;
        $this->assertMatchesRegularExpression('#^photos/voitures/AB-123-CD-[a-zA-Z0-9]{16}\.webp$#', (string) $chemin);
        Storage::disk('public')->assertExists((string) $chemin);

        [$largeur, $hauteur] = getimagesizefromstring((string) Storage::disk('public')->get((string) $chemin));
        $this->assertSame([1024, 683], [$largeur, $hauteur]);

        $this->assertStringEndsWith('/storage/'.$chemin, $reponse->json('data.photo_url_voiture'));
    }

    public function test_photo_trop_lourde_renvoie_422(): void
    {
        Sanctum::actingAs($this->utilisateur);

        $this->post('/api/v1/voitures', $this->voiture([
            'photo' => UploadedFile::fake()->image('enorme.jpg', 800, 800)->size(5121),
        ]), ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.photo.0', 'La photo ne doit pas dépasser 5 Mo.');
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->postJson('/api/v1/voitures', $this->voiture())
            ->assertUnauthorized()
            ->assertExactJson(['message' => 'Vous devez être connecté.']);
    }
}
