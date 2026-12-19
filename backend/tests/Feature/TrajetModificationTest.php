<?php

namespace Tests\Feature;

use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class TrajetModificationTest extends TestCase
{
    use RefreshDatabase;

    const NOUVEAU_DEPART = [
        'adresse_depart' => '12 rue Thiers, 64100 Bayonne',
        'ville_depart' => 'Bayonne',
        'latitude_depart' => 43.492556,
        'longitude_depart' => -1.4747,
    ];

    private Utilisateur $conducteur;

    private Trajet $trajet;

    private bool $osrmEnPanne = false;

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-16 10:00:00');

        $this->conducteur = Utilisateur::factory()->create();
        Voiture::factory()->create([
            'plaque_immatriculation' => 'AB-123-CD',
            'nb_places' => 5,
            'id_conducteur' => $this->conducteur->id_utilisateur,
        ]);
        // 08:15 - 08:35, 14 km, 3 places
        $this->trajet = $this->creerTrajet('2026-12-18 08:15:00');

        // osrm simule : 10 minutes et 5 km par troncon
        Http::preventStrayRequests();
        Http::fake(['*' => function (Request $requete) {
            if ($this->osrmEnPanne) {
                throw new ConnectionException('délai dépassé');
            }
            $troncons = substr_count((string) parse_url($requete->url(), PHP_URL_PATH), ';');

            return Http::response(['code' => 'Ok', 'routes' => [[
                'distance' => 5000 * $troncons,
                'duration' => 600 * $troncons,
                'legs' => array_fill(0, $troncons, ['distance' => 5000, 'duration' => 600]),
                'geometry' => ['type' => 'LineString', 'coordinates' => []],
            ]]]);
        }]);

        Sanctum::actingAs($this->conducteur);
    }

    private function creerTrajet(string $depart): Trajet
    {
        return Trajet::factory()->create([
            'id_conducteur' => $this->conducteur->id_utilisateur,
            'plaque_immatriculation' => 'AB-123-CD',
            'date_heure_depart' => $depart,
            'date_heure_arrivee' => Carbon::parse($depart)->addMinutes(20),
        ]);
    }

    /**
     * Deux points, 08:20 puis 08:25.
     *
     * @return array{PointRendezVous, PointRendezVous}
     */
    private function ajouterPoints(): array
    {
        $points = [];
        foreach ([1 => ['Négresse', 43.4647, '08:20'], 2 => ['Les 5 cantons', 43.4851, '08:25']] as $ordre => [$adresse, $latitude, $heure]) {
            $points[] = PointRendezVous::factory()->create([
                'id_trajet' => $this->trajet->id_trajet,
                'adresse_point' => $adresse,
                'latitude_point' => $latitude,
                'longitude_point' => -1.5464,
                'ordre_passage' => $ordre,
                'heure_passage' => "2026-12-18 {$heure}:00",
            ]);
        }
        $this->trajet->update(['nb_arrets' => 2]);

        return $points;
    }

    /**
     * @return array<string, mixed>
     */
    private static function envoyer(PointRendezVous $point): array
    {
        return [
            'id_point_rdv' => $point->id_point_rdv,
            'adresse_point' => $point->adresse_point,
            'latitude_point' => (float) $point->latitude_point,
            'longitude_point' => (float) $point->longitude_point,
        ];
    }

    private function adresse(): string
    {
        return '/api/v1/trajets/'.$this->trajet->id_trajet;
    }

    public function test_un_nouvel_horaire_decale_l_arrivee_sans_recalculer_la_route(): void
    {
        $this->ajouterPoints();

        // 09:00 a paris = 08:00 utc
        $this->patchJson($this->adresse(), ['date_heure_depart' => '2026-12-18T09:00:00+01:00'])
            ->assertOk()
            ->assertJsonPath('data.id_trajet', $this->trajet->id_trajet)
            ->assertJsonPath('data.date_heure_depart', '2026-12-18T08:00:00+00:00')
            ->assertJsonPath('data.date_heure_arrivee', '2026-12-18T08:20:00+00:00')
            ->assertJsonPath('data.points_rendez_vous.0.heure_passage', '2026-12-18T08:05:00+00:00')
            ->assertJsonPath('data.points_rendez_vous.1.heure_passage', '2026-12-18T08:10:00+00:00')
            // le reste ne bouge pas
            ->assertJsonPath('data.depart.ville', 'Bidart')
            ->assertJsonPath('data.nb_places_passagers_proposees', 3)
            ->assertJsonPath('data.est_conducteur', true)
            ->assertJsonPath('data.voiture.plaque_immatriculation', 'AB-123-CD');

        $this->assertDatabaseHas('trajet', [
            'id_trajet' => $this->trajet->id_trajet,
            'date_heure_depart' => '2026-12-18 08:00:00',
        ]);
        Http::assertNothingSent();
    }

    public function test_un_nouveau_lieu_recalcule_la_distance_la_duree_et_les_heures(): void
    {
        $this->ajouterPoints();

        $this->patchJson($this->adresse(), self::NOUVEAU_DEPART)
            ->assertOk()
            ->assertJsonPath('data.depart.adresse', '12 rue Thiers, 64100 Bayonne')
            ->assertJsonPath('data.arrivee.ville', 'Anglet')
            ->assertJsonPath('data.distance_km', 15)
            ->assertJsonPath('data.duree_estimee_minutes', 30)
            ->assertJsonPath('data.date_heure_arrivee', '2026-12-18T08:45:00+00:00')
            ->assertJsonPath('data.points_rendez_vous.0.heure_passage', '2026-12-18T08:25:00+00:00')
            ->assertJsonPath('data.points_rendez_vous.1.heure_passage', '2026-12-18T08:35:00+00:00');

        Http::assertSentCount(1);
    }

    public function test_les_points_sont_remplaces_et_un_point_garde_conserve_ses_passagers(): void
    {
        [$premier, $second] = $this->ajouterPoints();
        $reservation = Reservation::factory()->acceptee()->create([
            'id_trajet' => $this->trajet->id_trajet,
            'id_point_rdv' => $second->id_point_rdv,
        ]);

        // le second passe en tete, le premier disparait, un nouveau arrive
        $this->patchJson($this->adresse(), ['points_rendez_vous' => [
            self::envoyer($second),
            ['adresse_point' => 'Gare de Bayonne', 'latitude_point' => 43.4964, 'longitude_point' => -1.4704],
        ]])
            ->assertOk()
            ->assertJsonPath('data.nb_arrets', 2)
            ->assertJsonPath('data.points_rendez_vous.0.id_point_rdv', $second->id_point_rdv)
            ->assertJsonPath('data.points_rendez_vous.0.ordre_passage', 1)
            ->assertJsonPath('data.points_rendez_vous.1.adresse', 'Gare de Bayonne')
            ->assertJsonPath('data.date_heure_arrivee', '2026-12-18T08:45:00+00:00');

        $this->assertSame($second->id_point_rdv, (int) $reservation->refresh()->id_point_rdv);
        $this->assertModelMissing($premier);
    }

    public function test_deux_points_peuvent_etre_inverses(): void
    {
        [$premier, $second] = $this->ajouterPoints();

        $this->patchJson($this->adresse(), ['points_rendez_vous' => [self::envoyer($second), self::envoyer($premier)]])
            ->assertOk()
            ->assertJsonPath('data.points_rendez_vous.0.id_point_rdv', $second->id_point_rdv)
            ->assertJsonPath('data.points_rendez_vous.1.id_point_rdv', $premier->id_point_rdv)
            ->assertJsonPath('data.points_rendez_vous.1.ordre_passage', 2);

        Http::assertSentCount(1);
    }

    public function test_une_liste_vide_retire_tous_les_points(): void
    {
        $this->ajouterPoints();

        $this->patchJson($this->adresse(), ['points_rendez_vous' => []])
            ->assertOk()
            ->assertJsonPath('data.nb_arrets', 0)
            ->assertJsonPath('data.points_rendez_vous', [])
            ->assertJsonPath('data.duree_estimee_minutes', 10);
    }

    public function test_le_point_d_un_autre_trajet_est_refuse(): void
    {
        $autre = PointRendezVous::factory()->create();

        $this->patchJson($this->adresse(), ['points_rendez_vous' => [self::envoyer($autre)]])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['points_rendez_vous.0.id_point_rdv']);

        $this->assertModelExists($autre);
    }

    public function test_les_places_libres_sont_recalculees(): void
    {
        Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet, 'nb_places_reservees' => 2]);
        // une demande en attente ne prend pas de place
        Reservation::factory()->create(['id_trajet' => $this->trajet->id_trajet]);

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 4])
            ->assertOk()
            ->assertJsonPath('data.nb_places_passagers_libres', 2);

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 2])
            ->assertOk()
            ->assertJsonPath('data.nb_places_passagers_libres', 0);
    }

    public function test_moins_de_places_que_deja_reservees_est_refuse(): void
    {
        Reservation::factory()->acceptee()->create(['id_trajet' => $this->trajet->id_trajet, 'nb_places_reservees' => 2]);

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 1])
            ->assertUnprocessable()
            ->assertJsonPath('errors.nb_places_passagers_proposees.0', '2 places sont déjà réservées : vous ne pouvez pas en proposer moins.');

        $this->assertSame(3, $this->trajet->refresh()->nb_places_passagers_proposees);
    }

    public function test_une_voiture_trop_petite_est_refusee(): void
    {
        Voiture::factory()->create([
            'plaque_immatriculation' => 'EF-456-GH',
            'nb_places' => 2,
            'id_conducteur' => $this->conducteur->id_utilisateur,
        ]);

        // le trajet propose deja 3 places
        $this->patchJson($this->adresse(), ['plaque_immatriculation' => 'ef-456-gh'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.nb_places_passagers_proposees.0', 'Votre véhicule permet de proposer au plus 1 place.');

        $this->patchJson($this->adresse(), ['plaque_immatriculation' => 'ef-456-gh', 'nb_places_passagers_proposees' => 1])
            ->assertOk()
            ->assertJsonPath('data.voiture.plaque_immatriculation', 'EF-456-GH');
    }

    public function test_une_date_passee_est_refusee(): void
    {
        $this->patchJson($this->adresse(), ['date_heure_depart' => '2026-12-16T09:59:00Z'])
            ->assertUnprocessable()
            ->assertJsonPath('errors.date_heure_depart.0', 'La date et l\'heure de départ sont déjà passées.');
    }

    public function test_un_champ_vide_ou_un_lieu_incomplet_est_refuse(): void
    {
        $this->patchJson($this->adresse(), ['date_heure_depart' => null, 'adresse_depart' => '12 rue Thiers'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['date_heure_depart', 'ville_depart', 'latitude_depart', 'longitude_depart'])
            ->assertJsonMissingValidationErrors(['adresse_arrivee', 'plaque_immatriculation']);
    }

    /**
     * @return array<string, array{array<string, string>, string}>
     */
    public static function trajetsFiges(): array
    {
        return [
            'annulé' => [['statut_trajet' => Trajet::STATUT_ANNULE], 'Ce trajet est annulé, il ne peut plus être modifié.'],
            'terminé' => [['statut_trajet' => Trajet::STATUT_TERMINE], 'Ce trajet est déjà parti, il ne peut plus être modifié.'],
            'déjà parti' => [['date_heure_depart' => '2026-12-16 09:50:00'], 'Ce trajet est déjà parti, il ne peut plus être modifié.'],
        ];
    }

    /**
     * @param  array<string, string>  $etat
     */
    #[DataProvider('trajetsFiges')]
    public function test_un_trajet_annule_termine_ou_parti_renvoie_409(array $etat, string $message): void
    {
        $this->trajet->update($etat);

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 2])
            ->assertConflict()
            ->assertExactJson(['message' => $message]);

        $this->assertSame(3, $this->trajet->refresh()->nb_places_passagers_proposees);
    }

    public function test_un_creneau_deja_pris_est_refuse_mais_pas_celui_du_trajet_lui_meme(): void
    {
        $this->creerTrajet('2026-12-18 10:00:00');

        $this->patchJson($this->adresse(), ['date_heure_depart' => '2026-12-18T09:50:00Z'])
            ->assertConflict()
            ->assertExactJson(['message' => 'Vous avez déjà publié un trajet sur ce créneau.']);

        // 08:20 chevauche l'ancien horaire du meme trajet : accepte
        $this->patchJson($this->adresse(), ['date_heure_depart' => '2026-12-18T08:20:00Z'])->assertOk();
    }

    public function test_pas_plus_de_quatre_trajets_le_nouveau_jour(): void
    {
        foreach (['07', '09', '12', '17'] as $heure) {
            $this->creerTrajet("2026-12-19 {$heure}:00:00");
        }

        $this->patchJson($this->adresse(), ['date_heure_depart' => '2026-12-19T20:00:00Z'])
            ->assertConflict()
            ->assertExactJson(['message' => 'Vous avez déjà publié 4 trajets ce jour-là, le maximum autorisé.']);
    }

    public function test_cartographie_indisponible_renvoie_503_et_ne_change_rien(): void
    {
        $this->osrmEnPanne = true;

        $this->patchJson($this->adresse(), self::NOUVEAU_DEPART)->assertStatus(503);
        $this->assertSame('Bidart', $this->trajet->refresh()->ville_depart);

        // sans changement de lieu, la panne ne gene pas
        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 2])->assertOk();
    }

    public function test_un_autre_membre_recoit_403(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 2])
            ->assertForbidden()
            ->assertExactJson(['message' => 'Action non autorisée.']);

        $this->assertSame(3, $this->trajet->refresh()->nb_places_passagers_proposees);
    }

    public function test_un_trajet_inconnu_renvoie_404(): void
    {
        $this->patchJson('/api/v1/trajets/999999', [])->assertNotFound();
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->app['auth']->forgetGuards();

        $this->patchJson($this->adresse(), ['nb_places_passagers_proposees' => 2])->assertUnauthorized();
    }
}
