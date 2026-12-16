<?php

namespace Tests\Feature;

use App\Http\Resources\ProfilResource;
use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PassagersTrajetTest extends TestCase
{
    use RefreshDatabase;

    private Trajet $trajet;

    private Utilisateur $conducteur;

    protected function setUp(): void
    {
        parent::setUp();
        $this->trajet = Trajet::factory()->create();
        $this->conducteur = $this->trajet->conducteur;
    }

    private function adresse(): string
    {
        return '/api/v1/trajets/'.$this->trajet->id_trajet.'/passagers';
    }

    public function test_le_conducteur_voit_ses_passagers_acceptes(): void
    {
        $passager = Utilisateur::factory()->create(['prenom' => 'Léa', 'nom' => 'Durand']);
        $passager->forceFill(['photo_url' => 'photos/7-abc.webp'])->save();
        $point = PointRendezVous::factory()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'adresse_point' => 'Gare de Biarritz',
            'ordre_passage' => 1,
            'heure_passage' => '2026-12-20 08:10:00',
        ]);
        $reservation = Reservation::factory()->acceptee()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'id_passager' => $passager->id_utilisateur,
            'id_point_rdv' => $point->id_point_rdv,
            'nb_places_reservees' => 2,
        ]);
        Sanctum::actingAs($this->conducteur);

        $reponse = $this->getJson($this->adresse())
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id_reservation', $reservation->id_reservation)
            ->assertJsonPath('data.0.id_passager', $passager->id_utilisateur)
            ->assertJsonPath('data.0.prenom', 'Léa')
            ->assertJsonPath('data.0.nom', 'Durand')
            ->assertJsonPath('data.0.photo_url', ProfilResource::adressePhoto('photos/7-abc.webp'))
            ->assertJsonPath('data.0.nb_places_reservees', 2)
            ->assertJsonPath('data.0.point_rendez_vous.ordre_passage', 1)
            ->assertJsonPath('data.0.point_rendez_vous.adresse_point', 'Gare de Biarritz')
            ->assertJsonPath('data.0.note', null);

        // heure au format ISO 8601, ex : 2026-12-20T08:10:00+01:00
        $this->assertStringStartsWith('2026-12-20T08:10:00', (string) $reponse->json('data.0.point_rendez_vous.heure_passage'));
    }

    public function test_sans_point_de_rendez_vous_le_point_vaut_null(): void
    {
        Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet]);
        Sanctum::actingAs($this->conducteur);

        $this->getJson($this->adresse())
            ->assertOk()
            ->assertJsonPath('data.0.point_rendez_vous', null);
    }

    public function test_reservations_en_attente_refusees_et_annulees_exclues(): void
    {
        $acceptee = Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet]);
        Reservation::factory()->create(['id_trajet' => $this->trajet->id_trajet]);
        Reservation::factory()->refusee()->create(['id_trajet' => $this->trajet->id_trajet]);
        Reservation::factory()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'statut_reservation' => Reservation::STATUT_ANNULEE,
        ]);
        // acceptee mais sur un autre trajet
        Reservation::factory()->acceptee()->create();
        Sanctum::actingAs($this->conducteur);

        $this->getJson($this->adresse())
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id_reservation', $acceptee->id_reservation);
    }

    public function test_sans_passager_la_liste_est_vide(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->getJson($this->adresse())
            ->assertOk()
            ->assertExactJson(['data' => []]);
    }

    public function test_un_autre_membre_recoit_403(): void
    {
        Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet]);
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson($this->adresse())->assertForbidden();
    }

    public function test_un_passager_du_trajet_recoit_aussi_403(): void
    {
        $reservation = Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet]);
        Sanctum::actingAs($reservation->passager);

        $this->getJson($this->adresse())->assertForbidden();
    }

    public function test_sans_jeton_401(): void
    {
        $this->getJson($this->adresse())->assertUnauthorized();
    }

    public function test_trajet_inconnu_404(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->getJson('/api/v1/trajets/999999/passagers')->assertNotFound();
    }
}
