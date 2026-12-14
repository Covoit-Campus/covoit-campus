<?php

namespace Tests\Feature;

use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ModificationProfilTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $utilisateur;

    protected function setUp(): void
    {
        parent::setUp();

        Storage::fake('public');

        $this->utilisateur = Utilisateur::factory()->create([
            'nom' => 'LEGRAND',
            'prenom' => 'Sarah',
            'genre' => 'Femme',
            'telephone' => '06 12 34 56 78',
            'description' => 'Ancienne bio',
            'photo_url' => null,
        ]);
        Sanctum::actingAs($this->utilisateur);
    }

    public function test_modifie_les_champs_autorises_et_renvoie_le_profil(): void
    {
        $this->patchJson('/api/v1/me', [
            'genre' => 'Autre',
            'telephone' => '07 98 76 54 32',
            'description' => 'Je fais Bidart - Anglet tous les jours.',
        ])
            ->assertOk()
            ->assertJsonPath('data.genre', 'Autre')
            ->assertJsonPath('data.telephone', '07 98 76 54 32')
            ->assertJsonPath('data.description', 'Je fais Bidart - Anglet tous les jours.')
            // meme format que GET /me : l'appli reutilise son modele
            ->assertJsonPath('data.nom', 'LEGRAND')
            ->assertJsonStructure(['data' => ['universite', 'campus', 'voitures']]);

        $this->assertDatabaseHas('utilisateur', [
            'id_utilisateur' => $this->utilisateur->id_utilisateur,
            'genre' => 'Autre',
            'telephone' => '07 98 76 54 32',
        ]);
    }

    public function test_un_champ_absent_n_est_pas_modifie(): void
    {
        $this->patchJson('/api/v1/me', ['description' => 'Nouvelle bio'])
            ->assertOk()
            ->assertJsonPath('data.telephone', '06 12 34 56 78')
            ->assertJsonPath('data.genre', 'Femme');
    }

    public function test_un_champ_vide_est_efface(): void
    {
        $this->patchJson('/api/v1/me', ['telephone' => '', 'description' => null])
            ->assertOk()
            ->assertJsonPath('data.telephone', null)
            ->assertJsonPath('data.description', null);
    }

    public function test_le_telephone_est_remis_au_format_francais(): void
    {
        foreach (['0612345678', '06.12.34.56.78', '06-12-34-56-78', '+33 6 12 34 56 78', '+33612345678'] as $saisie) {
            $this->patchJson('/api/v1/me', ['telephone' => $saisie])
                ->assertOk()
                ->assertJsonPath('data.telephone', '06 12 34 56 78');
        }
    }

    public function test_telephone_invalide_renvoie_422(): void
    {
        foreach (['12345', '06 12 34 56', '00 12 34 56 78', 'abcdefghij', '+44 6 12 34 56 78'] as $saisie) {
            $this->patchJson('/api/v1/me', ['telephone' => $saisie])
                ->assertUnprocessable()
                ->assertJsonPath('message', 'Les données envoyées sont invalides.')
                ->assertJsonPath('errors.telephone.0', 'Le numéro de téléphone doit être un numéro français (ex : 06 12 34 56 78).');
        }
    }

    public function test_genre_inconnu_renvoie_422(): void
    {
        $this->patchJson('/api/v1/me', ['genre' => 'Robot'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['genre']);
    }

    public function test_description_trop_longue_renvoie_422(): void
    {
        $this->patchJson('/api/v1/me', ['description' => str_repeat('a', 501)])
            ->assertUnprocessable()
            ->assertJsonPath('errors.description.0', 'La description ne doit pas dépasser 500 caractères.');

        $this->patchJson('/api/v1/me', ['description' => str_repeat('a', 500)])->assertOk();
    }

    public function test_les_infos_keycloak_sont_refusees(): void
    {
        $reponse = $this->patchJson('/api/v1/me', [
            'nom' => 'PIRATE',
            'prenom' => 'Jean',
            'email_universitaire' => 'autre@etud.univ-pau.fr',
            'id_universite' => 99,
        ])->assertUnprocessable();

        foreach (['nom', 'prenom', 'email_universitaire', 'id_universite'] as $champ) {
            $reponse->assertJsonPath("errors.$champ.0", 'Cette information est gérée par Keycloak, elle ne peut pas être modifiée ici.');
        }
        $this->assertSame('LEGRAND', $this->utilisateur->fresh()->nom);
    }

    public function test_les_champs_internes_sont_ignores(): void
    {
        $this->patchJson('/api/v1/me', [
            'description' => 'ok',
            'role_utilisateur' => 'admin_app',
            'statut_compte' => 'banni',
        ])->assertOk();

        $utilisateur = $this->utilisateur->fresh();
        $this->assertSame(Utilisateur::ROLE_MEMBRE, $utilisateur->role_utilisateur);
        $this->assertSame(Utilisateur::STATUT_ACTIF, $utilisateur->statut_compte);
    }

    public function test_la_photo_est_redimensionnee_et_compressee(): void
    {
        $photo = UploadedFile::fake()->image('selfie.jpg', 2000, 1500)->size(3000);

        // l'appli envoie un formulaire multipart : POST + _method=PATCH (php ne lit pas les fichiers d'un vrai PATCH)
        $reponse = $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => $photo], ['Accept' => 'application/json'])
            ->assertOk();

        $chemin = $this->utilisateur->fresh()->photo_url;
        $this->assertMatchesRegularExpression('#^photos/\d+-[a-zA-Z0-9]{16}\.webp$#', $chemin);
        Storage::disk('public')->assertExists($chemin);

        // plus grand cote ramene a 512 px, proportions gardees
        [$largeur, $hauteur, $type] = getimagesizefromstring(Storage::disk('public')->get($chemin));
        $this->assertSame([512, 384, IMAGETYPE_WEBP], [$largeur, $hauteur, $type]);

        // l'appli recoit une adresse complete
        $this->assertStringEndsWith('/storage/'.$chemin, $reponse->json('data.photo_url'));
        $this->assertStringStartsWith('http', $reponse->json('data.photo_url'));
    }

    public function test_une_petite_photo_n_est_pas_agrandie(): void
    {
        $photo = UploadedFile::fake()->image('petite.png', 200, 300);

        $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => $photo], ['Accept' => 'application/json'])->assertOk();

        [$largeur, $hauteur] = getimagesizefromstring(Storage::disk('public')->get($this->utilisateur->fresh()->photo_url));
        $this->assertSame([200, 300], [$largeur, $hauteur]);
    }

    public function test_l_ancienne_photo_est_supprimee(): void
    {
        $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => UploadedFile::fake()->image('a.jpg', 600, 600)], ['Accept' => 'application/json'])->assertOk();
        $ancienne = $this->utilisateur->fresh()->photo_url;

        $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => UploadedFile::fake()->image('b.jpg', 600, 600)], ['Accept' => 'application/json'])->assertOk();
        $nouvelle = $this->utilisateur->fresh()->photo_url;

        $this->assertNotSame($ancienne, $nouvelle);
        Storage::disk('public')->assertMissing($ancienne);
        Storage::disk('public')->assertExists($nouvelle);
    }

    public function test_photo_trop_lourde_renvoie_422(): void
    {
        $photo = UploadedFile::fake()->image('enorme.jpg', 800, 800)->size(5121);

        $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => $photo], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.photo.0', 'La photo ne doit pas dépasser 5 Mo.');
    }

    public function test_fichier_qui_n_est_pas_une_image_renvoie_422(): void
    {
        $fichier = UploadedFile::fake()->create('cv.pdf', 100, 'application/pdf');

        $this->post('/api/v1/me', ['_method' => 'PATCH', 'photo' => $fichier], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.photo.0', 'La photo doit être une image JPEG, PNG ou WebP.');
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->app['auth']->forgetGuards();

        $this->withHeaders(['Authorization' => ''])
            ->patchJson('/api/v1/me', ['description' => 'x'])
            ->assertUnauthorized();
    }

    public function test_compte_suspendu_renvoie_403(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create(['statut_compte' => Utilisateur::STATUT_SUSPENDU]));

        $this->patchJson('/api/v1/me', ['description' => 'x'])->assertForbidden();
    }
}
