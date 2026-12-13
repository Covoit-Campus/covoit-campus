<?php

namespace Tests\Feature;

use App\Models\Campus;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProfilTest extends TestCase
{
    use RefreshDatabase;

    /**
     * Membre rattache a un campus de son universite, avec le nombre de voitures voulu.
     */
    private function creerMembre(int $nbVoitures = 0): Utilisateur
    {
        $campus = Campus::factory()->create(['nom_campus' => 'Montaury']);
        $utilisateur = Utilisateur::factory()->create([
            'nom' => 'MARTIN',
            'prenom' => 'Léa',
            'email_universitaire' => 'lea.martin@etud.univ-pau.fr',
            'id_universite' => $campus->id_universite,
            'id_campus' => $campus->id_campus,
        ]);
        Voiture::factory()->count($nbVoitures)->create(['id_conducteur' => $utilisateur->id_utilisateur]);

        return $utilisateur;
    }

    public function test_renvoie_le_profil_du_membre_connecte(): void
    {
        $utilisateur = $this->creerMembre(1);
        $voiture = $utilisateur->voitures()->sole();
        Sanctum::actingAs($utilisateur);

        $this->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.id_utilisateur', $utilisateur->id_utilisateur)
            ->assertJsonPath('data.nom', 'MARTIN')
            ->assertJsonPath('data.prenom', 'Léa')
            ->assertJsonPath('data.email_universitaire', 'lea.martin@etud.univ-pau.fr')
            ->assertJsonPath('data.type_membre', Utilisateur::TYPE_ETUDIANT)
            ->assertJsonPath('data.role_utilisateur', Utilisateur::ROLE_MEMBRE)
            ->assertJsonPath('data.universite.id_universite', $utilisateur->id_universite)
            ->assertJsonPath('data.campus.nom_campus', 'Montaury')
            ->assertJsonCount(1, 'data.voitures')
            ->assertJsonPath('data.voitures.0.plaque_immatriculation', $voiture->plaque_immatriculation)
            ->assertJsonStructure(['data' => [
                'genre', 'photo_url', 'telephone', 'description',
                'universite' => ['nom_univ'],
                'voitures' => [['marque', 'modele', 'annee', 'couleur', 'nb_places', 'vignette_critair', 'photo_url_voiture']],
            ]]);
    }

    public function test_aucun_champ_interne_dans_la_reponse(): void
    {
        Sanctum::actingAs($this->creerMembre(1));

        $profil = $this->getJson('/api/v1/me')->assertOk()->json('data');

        foreach (['identifiant_keycloak', 'statut_compte', 'date_derniere_connexion', 'date_inscription', 'id_campus'] as $champ) {
            $this->assertArrayNotHasKey($champ, $profil, "le champ $champ ne doit pas sortir de l'api");
        }
        $this->assertArrayNotHasKey('id_conducteur', $profil['voitures'][0]);
    }

    public function test_membre_sans_voiture_ni_campus(): void
    {
        // cas d'un passager qui n'a pas encore choisi de campus
        $utilisateur = Utilisateur::factory()->create(['id_campus' => null]);
        Sanctum::actingAs($utilisateur);

        $this->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.campus', null)
            ->assertJsonPath('data.voitures', []);
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->getJson('/api/v1/me')
            ->assertUnauthorized()
            ->assertExactJson(['message' => 'Vous devez être connecté.']);
    }

    public function test_avec_un_faux_jeton_renvoie_401(): void
    {
        $this->withToken('1|nimportequoi')
            ->getJson('/api/v1/me')
            ->assertUnauthorized();
    }

    public function test_marche_avec_un_vrai_jeton_sanctum(): void
    {
        $utilisateur = $this->creerMembre();
        $jeton = $utilisateur->createToken('test')->plainTextToken;

        $this->withToken($jeton)
            ->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.email_universitaire', 'lea.martin@etud.univ-pau.fr');
    }

    public function test_pas_de_requete_en_plus_par_voiture(): void
    {
        // si le nombre de requetes grimpe avec le nombre de voitures, c'est un N+1
        Sanctum::actingAs($this->creerMembre(3));

        DB::enableQueryLog();
        $this->getJson('/api/v1/me')->assertOk()->assertJsonCount(3, 'data.voitures');

        // universite + campus + voitures
        $this->assertLessThanOrEqual(3, count(DB::getQueryLog()));
    }
}
