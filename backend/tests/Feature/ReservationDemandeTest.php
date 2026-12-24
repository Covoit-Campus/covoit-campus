<?php

namespace Tests\Feature;

use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Notifications\NouvelleDemande;
use App\Services\DemandeReservation;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Notification;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ReservationDemandeTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $passager;

    private Trajet $trajet;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->passager = Utilisateur::factory()->create(['prenom' => 'Sophie']);
        // depart le 22/12 a 08:15 utc, donc 09:15 a Paris, 3 places libres
        $this->trajet = Trajet::factory()->create();
    }

    /**
     * @param  array<string, mixed>  $donnees
     */
    private function demander(array $donnees = [], ?Trajet $trajet = null, ?Utilisateur $membre = null): TestResponse
    {
        Sanctum::actingAs($membre ?? $this->passager);
        $id = ($trajet ?? $this->trajet)->id_trajet;

        return $this->postJson("/api/v1/trajets/{$id}/reservations", array_merge(['nb_places_reservees' => 1], $donnees));
    }

    private function assertRienEnregistre(): void
    {
        $this->assertDatabaseCount('reservation', 0);
        Notification::assertNothingSent();
    }

    public function test_la_demande_est_enregistree_en_attente(): void
    {
        $this->demander(['nb_places_reservees' => 2])
            ->assertCreated()
            ->assertJsonPath('data.statut_reservation', 'en attente')
            ->assertJsonPath('data.nb_places_reservees', 2)
            ->assertJsonPath('data.a_venir', true)
            ->assertJsonPath('data.lieu_montee.au_depart', true)
            ->assertJsonPath('data.trajet.id_trajet', $this->trajet->id_trajet);

        $this->assertDatabaseHas('reservation', [
            'id_passager' => $this->passager->id_utilisateur,
            'id_trajet' => $this->trajet->id_trajet,
            'nb_places_reservees' => 2,
            'statut_reservation' => Reservation::STATUT_EN_ATTENTE,
            'id_point_rdv' => null,
            'date_demande' => '2026-12-21 10:00:00',
            'date_reponse' => null,
        ]);
        // les places ne sont retirees qu'a l'acceptation (regle 2)
        $this->assertSame(3, $this->trajet->refresh()->nb_places_passagers_libres);
    }

    public function test_le_passager_choisit_ou_il_monte(): void
    {
        $point = PointRendezVous::factory()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'adresse_point' => 'Gare de Bayonne',
        ]);

        $this->demander(['id_point_rdv' => $point->id_point_rdv])
            ->assertCreated()
            ->assertJsonPath('data.lieu_montee.au_depart', false)
            ->assertJsonPath('data.lieu_montee.adresse', 'Gare de Bayonne');

        $this->assertDatabaseHas('reservation', ['id_point_rdv' => $point->id_point_rdv]);
    }

    public function test_le_passager_et_le_statut_envoyes_sont_ignores(): void
    {
        $autre = Utilisateur::factory()->create();

        $this->demander([
            'id_passager' => $autre->id_utilisateur,
            'statut_reservation' => Reservation::STATUT_ACCEPTEE,
        ])->assertCreated();

        $this->assertDatabaseHas('reservation', [
            'id_passager' => $this->passager->id_utilisateur,
            'statut_reservation' => Reservation::STATUT_EN_ATTENTE,
        ]);
    }

    public function test_le_conducteur_est_prevenu(): void
    {
        $this->demander(['nb_places_reservees' => 2])->assertCreated();

        Notification::assertCount(1);
        Notification::assertSentTo($this->trajet->conducteur, NouvelleDemande::class, function (NouvelleDemande $notification) {
            return $notification->titre() === 'Nouvelle demande de réservation'
                // l'heure affichee est celle de Paris
                && $notification->contenu() === 'Sophie demande 2 places pour votre trajet Bidart - Anglet du 22/12 à 09:15.';
        });
    }

    public function test_le_conducteur_ne_reserve_pas_son_trajet(): void
    {
        $this->demander(membre: $this->trajet->conducteur)->assertForbidden();

        $this->assertRienEnregistre();
    }

    #[DataProvider('statutsEnCours')]
    public function test_une_seule_demande_en_cours_par_trajet(string $statut): void
    {
        Reservation::factory()->create([
            'id_passager' => $this->passager->id_utilisateur,
            'id_trajet' => $this->trajet->id_trajet,
            'statut_reservation' => $statut,
        ]);

        $this->demander()->assertConflict()->assertJsonPath('message', DemandeReservation::MESSAGE_DEJA_DEMANDE);

        $this->assertDatabaseCount('reservation', 1);
        Notification::assertNothingSent();
    }

    /**
     * @return array<string, array{string}>
     */
    public static function statutsEnCours(): array
    {
        return [
            'en attente' => [Reservation::STATUT_EN_ATTENTE],
            'acceptee' => [Reservation::STATUT_ACCEPTEE],
        ];
    }

    #[DataProvider('statutsFinis')]
    public function test_le_passager_peut_redemander_apres_un_refus_ou_une_annulation(string $statut): void
    {
        Reservation::factory()->create([
            'id_passager' => $this->passager->id_utilisateur,
            'id_trajet' => $this->trajet->id_trajet,
            'statut_reservation' => $statut,
        ]);

        $this->demander()->assertCreated();

        $this->assertDatabaseCount('reservation', 2);
    }

    /**
     * @return array<string, array{string}>
     */
    public static function statutsFinis(): array
    {
        return [
            'refusee' => [Reservation::STATUT_REFUSEE],
            'annulee' => [Reservation::STATUT_ANNULEE],
        ];
    }

    public function test_la_demande_d_un_autre_passager_ne_bloque_pas(): void
    {
        Reservation::factory()->create(['id_trajet' => $this->trajet->id_trajet]);

        $this->demander()->assertCreated();
    }

    #[DataProvider('placesInsuffisantes')]
    public function test_trop_de_places_demandees(int $libres, int $demandees, string $message): void
    {
        $this->trajet->update(['nb_places_passagers_libres' => $libres]);

        $this->demander(['nb_places_reservees' => $demandees])->assertConflict()->assertJsonPath('message', $message);

        $this->assertRienEnregistre();
    }

    /**
     * @return array<string, array{int, int, string}>
     */
    public static function placesInsuffisantes(): array
    {
        return [
            'deux places libres' => [2, 3, 'Il ne reste que 2 places libres : réduisez votre demande ou choisissez un autre trajet.'],
            'une place libre' => [1, 2, "Il ne reste qu'une place libre : réduisez votre demande ou choisissez un autre trajet."],
            'complet' => [0, 1, DemandeReservation::MESSAGE_COMPLET],
        ];
    }

    public function test_toutes_les_places_libres_peuvent_etre_demandees(): void
    {
        $this->demander(['nb_places_reservees' => 3])->assertCreated();
    }

    public function test_un_trajet_annule_termine_ou_parti_ne_se_reserve_plus(): void
    {
        $annule = Trajet::factory()->annule()->create();
        $termine = Trajet::factory()->passe()->create();
        // publie mais parti a l'instant : la commande qui termine les trajets n'est pas encore passee
        $parti = Trajet::factory()->create(['date_heure_depart' => now()]);

        $this->demander(trajet: $annule)->assertConflict()->assertJsonPath('message', DemandeReservation::MESSAGE_ANNULE);
        $this->demander(trajet: $termine)->assertConflict()->assertJsonPath('message', DemandeReservation::MESSAGE_TERMINE);
        $this->demander(trajet: $parti)->assertConflict()->assertJsonPath('message', DemandeReservation::MESSAGE_PARTI);

        $this->assertRienEnregistre();
    }

    public function test_le_nombre_de_places_est_verifie(): void
    {
        foreach ([null, 0, -1, 1.5, 'deux'] as $places) {
            $this->demander(['nb_places_reservees' => $places])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('nb_places_reservees');
        }

        $this->assertRienEnregistre();
    }

    public function test_le_point_de_rendez_vous_doit_appartenir_au_trajet(): void
    {
        $ailleurs = PointRendezVous::factory()->create();

        $this->demander(['id_point_rdv' => $ailleurs->id_point_rdv])
            ->assertUnprocessable()
            ->assertJsonPath('errors.id_point_rdv.0', "Ce point de rendez-vous n'appartient pas au trajet.");

        $this->assertRienEnregistre();
    }

    public function test_sans_jeton_ou_trajet_inconnu(): void
    {
        $this->postJson("/api/v1/trajets/{$this->trajet->id_trajet}/reservations", ['nb_places_reservees' => 1])
            ->assertUnauthorized();

        Sanctum::actingAs($this->passager);
        $this->postJson('/api/v1/trajets/999999/reservations', ['nb_places_reservees' => 1])->assertNotFound();

        $this->assertRienEnregistre();
    }
}
