<?php

namespace Tests\Feature;

use App\Models\Annulation;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class TrajetAnnulationTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $conducteur;

    private Trajet $trajet;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00');

        $this->conducteur = Utilisateur::factory()->create();
        // demain 08:15, Bidart -> Anglet, 3 places
        $this->trajet = Trajet::factory()->create(['id_conducteur' => $this->conducteur->id_utilisateur]);
    }

    private function annuler(?Trajet $trajet = null, array $donnees = ['motif' => 'Voiture en panne']): TestResponse
    {
        return $this->postJson('/api/v1/trajets/'.($trajet ?? $this->trajet)->id_trajet.'/annulation', $donnees);
    }

    public function test_le_conducteur_annule_son_trajet(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->annuler()
            ->assertOk()
            ->assertJsonPath('data.id_trajet', $this->trajet->id_trajet)
            ->assertJsonPath('data.statut_trajet', Trajet::STATUT_ANNULE);

        $this->assertSame(Trajet::STATUT_ANNULE, $this->trajet->fresh()?->statut_trajet);
        $this->assertDatabaseHas('annulation', [
            'type_annulation' => Annulation::TYPE_TRAJET,
            'motif_annulation' => 'Voiture en panne',
            'id_trajet' => $this->trajet->id_trajet,
            'id_reservation' => null,
        ]);
    }

    public function test_les_reservations_en_cours_sont_annulees(): void
    {
        $enAttente = Reservation::factory()->create(['id_trajet' => $this->trajet->id_trajet]);
        $acceptee = Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet]);
        $refusee = Reservation::factory()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'statut_reservation' => Reservation::STATUT_REFUSEE,
        ]);
        $autreTrajet = Reservation::factory()->acceptee()->create();
        Sanctum::actingAs($this->conducteur);

        $this->annuler()->assertOk();

        $this->assertSame(Reservation::STATUT_ANNULEE, $enAttente->fresh()?->statut_reservation);
        $this->assertSame(Reservation::STATUT_ANNULEE, $acceptee->fresh()?->statut_reservation);
        // une demande deja refusee le reste
        $this->assertSame(Reservation::STATUT_REFUSEE, $refusee->fresh()?->statut_reservation);
        $this->assertSame(Reservation::STATUT_ACCEPTEE, $autreTrajet->fresh()?->statut_reservation);
        // une seule annulation, celle du trajet (pas une par reservation)
        $this->assertSame(1, Annulation::count());
    }

    public function test_le_trajet_annule_ne_sort_plus_dans_la_recherche(): void
    {
        Sanctum::actingAs($this->conducteur);
        $this->annuler()->assertOk();

        $this->getJson('/api/v1/trajets?'.http_build_query([
            'ville_depart' => 'Bidart',
            'ville_arrivee' => 'Anglet',
            'date' => now()->addDay()->toDateString(),
        ]))->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_deux_annulations_donnent_409(): void
    {
        Sanctum::actingAs($this->conducteur);
        $this->annuler()->assertOk();

        $this->annuler()
            ->assertStatus(409)
            ->assertJsonPath('message', 'Ce trajet est déjà annulé.');
        $this->assertSame(1, Annulation::count());
    }

    /**
     * @return array<string, array{string, string}>
     */
    public static function trajetsPasses(): array
    {
        return [
            'termine' => [Trajet::STATUT_TERMINE, '2026-12-20 08:15:00'],
            'deja parti' => [Trajet::STATUT_PUBLIE, '2026-12-21 09:30:00'],
        ];
    }

    #[DataProvider('trajetsPasses')]
    public function test_un_trajet_termine_ou_parti_ne_s_annule_plus(string $statut, string $depart): void
    {
        $trajet = Trajet::factory()->create([
            'id_conducteur' => $this->conducteur->id_utilisateur,
            'statut_trajet' => $statut,
            'date_heure_depart' => Carbon::parse($depart),
            'date_heure_arrivee' => Carbon::parse($depart)->addMinutes(20),
        ]);
        Sanctum::actingAs($this->conducteur);

        $this->annuler($trajet)
            ->assertStatus(409)
            ->assertJsonPath('message', 'Ce trajet est déjà parti, il ne peut plus être annulé.');
        $this->assertSame($statut, $trajet->fresh()?->statut_trajet);
    }

    public function test_la_raison_est_obligatoire(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->annuler(donnees: [])->assertUnprocessable()->assertJsonValidationErrors('motif');
        $this->annuler(donnees: ['motif' => str_repeat('a', 501)])->assertUnprocessable()->assertJsonValidationErrors('motif');

        $this->assertSame(Trajet::STATUT_PUBLIE, $this->trajet->fresh()?->statut_trajet);
    }

    public function test_un_autre_membre_ne_peut_pas_annuler(): void
    {
        $passager = Utilisateur::factory()->create();
        Reservation::factory()->acceptee()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'id_passager' => $passager->id_utilisateur,
        ]);
        Sanctum::actingAs($passager);

        $this->annuler()->assertForbidden();

        $this->assertSame(Trajet::STATUT_PUBLIE, $this->trajet->fresh()?->statut_trajet);
    }

    public function test_sans_jeton_ou_trajet_inconnu(): void
    {
        $this->annuler()->assertUnauthorized();

        Sanctum::actingAs($this->conducteur);
        $this->postJson('/api/v1/trajets/999999/annulation', ['motif' => 'Imprévu'])->assertNotFound();
    }
}
