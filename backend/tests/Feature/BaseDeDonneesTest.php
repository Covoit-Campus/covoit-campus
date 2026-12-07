<?php

namespace Tests\Feature;

use App\Models\Campus;
use App\Models\Universite;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class BaseDeDonneesTest extends TestCase
{
    use RefreshDatabase;

    public function test_les_tables_du_sprint_1_existent_sans_mot_de_passe(): void
    {
        foreach (['universite', 'campus', 'utilisateur', 'voiture', 'personal_access_tokens', 'sessions'] as $table) {
            $this->assertTrue(Schema::hasTable($table), "table $table manquante");
        }

        $this->assertFalse(Schema::hasTable('users'));
        $this->assertFalse(Schema::hasColumn('utilisateur', 'password'));
    }

    public function test_le_seeder_cree_l_uppa_et_ses_campus(): void
    {
        $this->seed(DatabaseSeeder::class);
        // une 2e fois pour verifier qu'il ne cree pas de doublons
        $this->seed(DatabaseSeeder::class);

        $uppa = Universite::sole();
        $this->assertSame(['univ-pau.fr', 'etud.univ-pau.fr'], $uppa->domaines());
        $this->assertEqualsCanonicalizing(['Nive', 'Montaury'], $uppa->campus()->pluck('nom_campus')->all());
        $this->assertSame('43.47952100', Campus::where('nom_campus', 'Montaury')->firstOrFail()->latitude_campus);
    }

    public function test_retrouver_l_universite_avec_l_email(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->assertNotNull(Universite::pourEmail('lea.martin@etud.univ-pau.fr'));
        $this->assertNotNull(Universite::pourEmail('prof@UNIV-PAU.FR'));
        $this->assertNull(Universite::pourEmail('lea.martin@gmail.com'));
        $this->assertNull(Universite::pourEmail('pas-un-email'));
    }

    public function test_valeurs_par_defaut_d_un_utilisateur(): void
    {
        // on ne donne ni statut ni date d'inscription : c'est la base qui les met
        $attributs = Utilisateur::factory()->raw(['id_universite' => Universite::factory()->create()->id_universite]);
        unset($attributs['statut_compte']);
        $utilisateur = Utilisateur::create($attributs)->refresh();

        $this->assertSame('actif', $utilisateur->statut_compte);
        $this->assertTrue($utilisateur->estActif());
        $this->assertNotNull($utilisateur->date_inscription);
        $this->assertNull($utilisateur->id_campus);
    }

    public function test_email_universitaire_unique(): void
    {
        $utilisateur = Utilisateur::factory()->create();

        $this->expectException(QueryException::class);
        Utilisateur::factory()->create(['email_universitaire' => $utilisateur->email_universitaire]);
    }

    public function test_identifiant_keycloak_unique(): void
    {
        Utilisateur::factory()->create(['identifiant_keycloak' => 'abc']);

        $this->expectException(QueryException::class);
        Utilisateur::factory()->create(['identifiant_keycloak' => 'abc']);
    }

    public function test_relations_entre_les_modeles(): void
    {
        $campus = Campus::factory()->create();
        $utilisateur = Utilisateur::factory()->create([
            'id_universite' => $campus->id_universite,
            'id_campus' => $campus->id_campus,
        ]);
        $voiture = Voiture::factory()->create(['id_conducteur' => $utilisateur->id_utilisateur]);

        $this->assertTrue($utilisateur->universite->is($campus->universite));
        $this->assertTrue($utilisateur->campus->is($campus));
        $this->assertTrue($utilisateur->voitures->first()->is($voiture));
        $this->assertTrue($voiture->conducteur->is($utilisateur));
        $this->assertSame(1, $campus->universite->utilisateurs()->count());
    }

    public function test_voiture_retrouvee_par_sa_plaque(): void
    {
        Voiture::factory()->create(['plaque_immatriculation' => 'AB-123-CD']);

        $voiture = Voiture::find('AB-123-CD');

        $this->assertNotNull($voiture);
        $this->assertSame('AB-123-CD', $voiture->getKey());
    }

    public function test_supprimer_un_utilisateur_supprime_ses_voitures(): void
    {
        $voiture = Voiture::factory()->create();

        $voiture->conducteur->delete();

        $this->assertNull(Voiture::find($voiture->plaque_immatriculation));
    }
}
