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

class MesReservationsTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $passager;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-21 10:00:00');
        $this->passager = Utilisateur::factory()->create();
    }

    /**
     * Reservation du passager sur un trajet qui part a cette date (arrivee 20 minutes plus tard).
     *
     * @param  array<string, mixed>  $trajet
     * @param  array<string, mixed>  $reservation
     */
    private function reservation(string $depart, array $trajet = [], array $reservation = []): Reservation
    {
        $date = Carbon::parse($depart);

        return Reservation::factory()->create(array_merge([
            'id_passager' => $this->passager->id_utilisateur,
            'id_trajet' => Trajet::factory()->create(array_merge([
                'date_heure_depart' => $date,
                'date_heure_arrivee' => $date->copy()->addMinutes(20),
            ], $trajet))->id_trajet,
        ], $reservation));
    }

    /**
     * @return list<int>
     */
    private function idsRecus(): array
    {
        Sanctum::actingAs($this->passager);

        return array_column($this->getJson('/api/v1/me/reservations')->assertOk()->json('data'), 'id_reservation');
    }

    public function test_le_membre_voit_seulement_ses_reservations(): void
    {
        $conducteur = Utilisateur::factory()->create(['prenom' => 'Lucas', 'photo_url' => null]);
        $montaury = Campus::factory()->create(['nom_campus' => 'Montaury']);
        $mienne = $this->reservation('2026-12-22 08:15:00', [
            'id_conducteur' => $conducteur->id_utilisateur,
            'id_campus_arrivee' => $montaury->id_campus,
        ], ['nb_places_reservees' => 2, 'statut_reservation' => Reservation::STATUT_ACCEPTEE]);
        Reservation::factory()->create();
        Sanctum::actingAs($this->passager);

        $this->getJson('/api/v1/me/reservations')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0', [
                'id_reservation' => $mienne->id_reservation,
                'statut_reservation' => 'acceptée',
                'nb_places_reservees' => 2,
                'a_venir' => true,
                'lieu_montee' => [
                    'au_depart' => true,
                    'adresse' => 'Place de la Mairie, 64210 Bidart',
                    'heure' => Carbon::parse('2026-12-22 08:15:00')->toIso8601String(),
                ],
                'trajet' => [
                    'id_trajet' => $mienne->id_trajet,
                    'date_heure_depart' => Carbon::parse('2026-12-22 08:15:00')->toIso8601String(),
                    'date_heure_arrivee' => Carbon::parse('2026-12-22 08:35:00')->toIso8601String(),
                    'ville_depart' => 'Bidart',
                    'ville_arrivee' => 'Anglet',
                    'campus_depart' => null,
                    'campus_arrivee' => 'Montaury',
                    'statut_trajet' => 'publié',
                    'conducteur' => ['prenom' => 'Lucas', 'photo_url' => null],
                ],
            ]);
    }

    public function test_le_lieu_de_montee_est_le_point_de_rendez_vous(): void
    {
        $reservation = $this->reservation('2026-12-22 08:15:00');
        $point = $reservation->trajet->pointsRendezVous()->create([
            'adresse_point' => 'Rond-point de la Négresse, 64200 Biarritz',
            'latitude_point' => 43.4647,
            'longitude_point' => -1.5464,
            'ordre_passage' => 1,
            'heure_passage' => Carbon::parse('2026-12-22 08:22:00'),
        ]);
        $reservation->update(['id_point_rdv' => $point->id_point_rdv]);
        Sanctum::actingAs($this->passager);

        $this->getJson('/api/v1/me/reservations')
            ->assertJsonPath('data.0.lieu_montee', [
                'au_depart' => false,
                'adresse' => 'Rond-point de la Négresse, 64200 Biarritz',
                'heure' => Carbon::parse('2026-12-22 08:22:00')->toIso8601String(),
            ]);
    }

    public function test_les_reservations_a_venir_d_abord_puis_les_passees(): void
    {
        $lointaine = $this->reservation('2026-12-28 08:15:00');
        $passee = $this->reservation('2026-12-18 08:15:00', ['statut_trajet' => Trajet::STATUT_TERMINE]);
        $proche = $this->reservation('2026-12-22 08:15:00', [], ['statut_reservation' => Reservation::STATUT_EN_ATTENTE]);
        $tresAncienne = $this->reservation('2026-12-01 08:15:00', ['statut_trajet' => Trajet::STATUT_TERMINE]);
        // trajet annule par le conducteur : passe en dessous meme s'il etait prevu plus tard
        $annulee = $this->reservation('2026-12-24 08:15:00', ['statut_trajet' => Trajet::STATUT_ANNULE]);
        // parti ce matin, pas encore termine : n'est plus a venir
        $partie = $this->reservation('2026-12-21 09:30:00');

        $this->assertSame([
            $proche->id_reservation,
            $lointaine->id_reservation,
            $annulee->id_reservation,
            $partie->id_reservation,
            $passee->id_reservation,
            $tresAncienne->id_reservation,
        ], $this->idsRecus());
    }

    public function test_a_venir_est_faux_pour_un_trajet_parti_ou_annule(): void
    {
        $this->reservation('2026-12-24 08:15:00', ['statut_trajet' => Trajet::STATUT_ANNULE]);
        $this->reservation('2026-12-21 09:30:00');
        Sanctum::actingAs($this->passager);

        $this->getJson('/api/v1/me/reservations')
            ->assertJsonPath('data.0.a_venir', false)
            ->assertJsonPath('data.1.a_venir', false);
    }

    public function test_tous_les_etats_sont_renvoyes(): void
    {
        foreach ([Reservation::STATUT_EN_ATTENTE, Reservation::STATUT_ACCEPTEE, Reservation::STATUT_REFUSEE, Reservation::STATUT_ANNULEE] as $i => $statut) {
            $this->reservation('2026-12-2'.($i + 2).' 08:15:00', [], ['statut_reservation' => $statut]);
        }
        Sanctum::actingAs($this->passager);

        $statuts = array_column($this->getJson('/api/v1/me/reservations')->json('data'), 'statut_reservation');

        $this->assertSame(['en attente', 'acceptée', 'refusée', 'annulée'], $statuts);
    }

    public function test_pagination_par_20(): void
    {
        $trajet = Trajet::factory()->create();
        Reservation::factory()->count(25)->create([
            'id_passager' => $this->passager->id_utilisateur,
            'id_trajet' => $trajet->id_trajet,
        ]);
        Sanctum::actingAs($this->passager);

        $this->getJson('/api/v1/me/reservations')
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('meta.total', 25)
            ->assertJsonPath('meta.last_page', 2);
        $this->getJson('/api/v1/me/reservations?page=2')->assertJsonCount(5, 'data');
    }

    public function test_liste_vide(): void
    {
        $this->assertSame([], $this->idsRecus());
    }

    public function test_sans_jeton_401(): void
    {
        $this->getJson('/api/v1/me/reservations')->assertUnauthorized();
    }
}
