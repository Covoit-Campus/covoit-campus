<?php

namespace Tests\Feature;

use App\Models\Campus;
use Database\Seeders\UniversiteSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class CampusTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->seed(UniversiteSeeder::class);
    }

    public function test_la_liste_des_campus_est_publique(): void
    {
        // pas de jeton : la recherche de trajets marche aussi sans connexion
        $this->getJson('/api/v1/campus')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.nom_campus', 'Montaury')
            ->assertJsonPath('data.0.latitude', 43.479521)
            ->assertJsonPath('data.0.universite', "Université de Pau et des Pays de l'Adour")
            ->assertJsonStructure(['data' => [['id_campus', 'nom_campus', 'adresse_campus', 'latitude', 'longitude', 'universite']]]);
    }

    public function test_la_liste_est_mise_en_cache(): void
    {
        $this->getJson('/api/v1/campus')->assertOk();

        DB::enableQueryLog();
        $this->getJson('/api/v1/campus')->assertOk()->assertJsonCount(2, 'data');

        // 2e appel : aucune requete sql, tout vient du cache
        $this->assertCount(0, DB::getQueryLog());
    }

    public function test_le_cache_est_vide_quand_un_campus_change(): void
    {
        $this->getJson('/api/v1/campus')->assertOk();

        Campus::where('nom_campus', 'Montaury')->firstOrFail()->update(['nom_campus' => 'Montaury (IUT)']);

        $this->getJson('/api/v1/campus')->assertOk()->assertJsonFragment(['nom_campus' => 'Montaury (IUT)']);
    }
}
