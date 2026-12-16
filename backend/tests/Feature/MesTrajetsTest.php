<?php

namespace Tests\Feature;

use App\Models\Campus;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class MesTrajetsTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $conducteur;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-16 10:00:00');
        $this->conducteur = Utilisateur::factory()->create();
    }

    /**
     * Trajet du conducteur parti a cette date (arrivee 20 minutes plus tard).
     *
     * @param  array<string, mixed>  $autres
     */
    private function trajet(string $depart, array $autres = []): Trajet
    {
        $date = Carbon::parse($depart);

        return Trajet::factory()->create(array_merge([
            'id_conducteur' => $this->conducteur->id_utilisateur,
            'date_heure_depart' => $date,
            'date_heure_arrivee' => $date->copy()->addMinutes(20),
        ], $autres));
    }

    public function test_le_membre_voit_seulement_ses_trajets(): void
    {
        $mien = $this->trajet('2026-12-18 08:15:00', ['nb_places_passagers_libres' => 2]);
        Trajet::factory()->create();
        Sanctum::actingAs($this->conducteur);

        $this->getJson('/api/v1/me/trajets')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0', [
                'id_trajet' => $mien->id_trajet,
                'date_heure_depart' => Carbon::parse('2026-12-18 08:15:00')->toIso8601String(),
                'ville_depart' => 'Bidart',
                'ville_arrivee' => 'Anglet',
                'campus_depart' => null,
                'campus_arrivee' => null,
                'nb_places_passagers_libres' => 2,
                'statut_trajet' => 'publié',
                'nb_passagers_confirmes' => 0,
                'passagers' => [],
            ]);
    }

    public function test_campus_et_passagers_acceptes_pour_la_carte(): void
    {
        $montaury = Campus::factory()->create(['nom_campus' => 'Montaury']);
        $trajet = $this->trajet('2026-12-18 08:15:00', ['id_campus_arrivee' => $montaury->id_campus]);
        foreach (['Sophie', 'Hugo', 'Lucas', 'Emma'] as $prenom) {
            Reservation::factory()->acceptee()->create([
                'id_trajet' => $trajet->id_trajet,
                'id_passager' => Utilisateur::factory()->create(['prenom' => $prenom])->id_utilisateur,
            ]);
        }
        // une demande en attente n'est pas un passager confirme
        Reservation::factory()->create(['id_trajet' => $trajet->id_trajet]);
        Sanctum::actingAs($this->conducteur);

        $this->getJson('/api/v1/me/trajets')
            ->assertOk()
            ->assertJsonPath('data.0.campus_depart', null)
            ->assertJsonPath('data.0.campus_arrivee', 'Montaury')
            ->assertJsonPath('data.0.nb_passagers_confirmes', 4)
            // 3 bulles au plus
            ->assertJsonCount(3, 'data.0.passagers')
            ->assertJsonPath('data.0.passagers.0', ['prenom' => 'Sophie', 'photo_url' => null]);
    }

    public function test_les_trajets_a_venir_sont_en_haut(): void
    {
        $lointain = $this->trajet('2026-12-20 08:00:00');
        $termine = $this->trajet('2026-12-10 08:00:00', ['statut_trajet' => Trajet::STATUT_TERMINE]);
        $proche = $this->trajet('2026-12-17 08:00:00');
        $annule = $this->trajet('2026-12-19 08:00:00', ['statut_trajet' => Trajet::STATUT_ANNULE]);
        $ancien = $this->trajet('2026-12-01 08:00:00', ['statut_trajet' => Trajet::STATUT_TERMINE]);
        Sanctum::actingAs($this->conducteur);

        // a venir du plus proche au plus lointain, puis le reste du plus recent au plus ancien
        $this->getJson('/api/v1/me/trajets')
            ->assertOk()
            ->assertJsonPath('data.*.id_trajet', [
                $proche->id_trajet,
                $lointain->id_trajet,
                $annule->id_trajet,
                $termine->id_trajet,
                $ancien->id_trajet,
            ]);
    }

    public function test_la_liste_est_paginee_par_20(): void
    {
        for ($i = 1; $i <= 21; $i++) {
            $this->trajet('2026-12-17 08:00:00', ['date_heure_depart' => Carbon::parse('2026-12-17')->addDays($i)]);
        }
        Sanctum::actingAs($this->conducteur);

        $this->getJson('/api/v1/me/trajets')
            ->assertOk()
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('meta.total', 21)
            ->assertJsonPath('meta.last_page', 2);

        $this->getJson('/api/v1/me/trajets?page=2')
            ->assertOk()
            ->assertJsonCount(1, 'data');
    }

    public function test_liste_vide_si_aucun_trajet(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->getJson('/api/v1/me/trajets')
            ->assertOk()
            ->assertJsonPath('data', [])
            ->assertJsonPath('meta.total', 0);
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->getJson('/api/v1/me/trajets')->assertUnauthorized();
    }

    public function test_les_trajets_arrives_passent_au_statut_termine(): void
    {
        $arrive = $this->trajet('2026-12-16 09:00:00');
        $enRoute = $this->trajet('2026-12-16 09:50:00');
        $annule = $this->trajet('2026-12-16 08:00:00', ['statut_trajet' => Trajet::STATUT_ANNULE]);
        $aVenir = $this->trajet('2026-12-18 08:00:00');

        $this->artisan('trajets:terminer')->assertSuccessful();

        $this->assertSame(Trajet::STATUT_TERMINE, $arrive->fresh()?->statut_trajet);
        // parti a 09:50, arrive a 10:10 : encore en route a 10:00
        $this->assertSame(Trajet::STATUT_PUBLIE, $enRoute->fresh()?->statut_trajet);
        $this->assertSame(Trajet::STATUT_ANNULE, $annule->fresh()?->statut_trajet);
        $this->assertSame(Trajet::STATUT_PUBLIE, $aVenir->fresh()?->statut_trajet);
    }

    public function test_la_commande_est_planifiee_chaque_minute(): void
    {
        $this->artisan('schedule:list')
            ->expectsOutputToContain('trajets:terminer')
            ->assertSuccessful();
    }
}
