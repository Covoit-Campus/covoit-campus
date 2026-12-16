<?php

namespace Tests\Feature;

use App\Exceptions\ItineraireIndisponibleException;
use App\Http\Requests\CalculerItineraireRequest;
use App\Models\Utilisateur;
use App\Services\ItineraireService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ItineraireTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $utilisateur;

    protected function setUp(): void
    {
        parent::setUp();
        $this->utilisateur = Utilisateur::factory()->create();

        // aucun appel reel a osrm pendant les tests : tout appel non simule fait echouer le test
        Http::preventStrayRequests();
    }

    /**
     * Bayonne -> Anglet avec un point de rendez-vous.
     *
     * @param  array<string, mixed>  $remplacements
     * @return array<string, mixed>
     */
    private function demande(array $remplacements = []): array
    {
        return array_merge([
            'latitude_depart' => 43.493,
            'longitude_depart' => -1.475,
            'latitude_arrivee' => 43.483,
            'longitude_arrivee' => -1.559,
            'points_rendez_vous' => [
                ['latitude_point' => 43.45, 'longitude_point' => -1.5],
            ],
            'date_heure_depart' => '2026-12-20T08:00:00+01:00',
        ], $remplacements);
    }

    /**
     * Reponse d'osrm : 2 troncons (depart -> point 1 : 600 s, point 1 -> arrivee : 930,4 s).
     *
     * @return array<string, mixed>
     */
    private function reponseOsrm(): array
    {
        return [
            'code' => 'Ok',
            'routes' => [[
                'distance' => 23456.7,
                'duration' => 1530.4,
                'legs' => [
                    ['distance' => 8000, 'duration' => 600],
                    ['distance' => 15456.7, 'duration' => 930.4],
                ],
                'geometry' => [
                    'type' => 'LineString',
                    'coordinates' => [[-1.475, 43.493], [-1.5, 43.45], [-1.559, 43.483]],
                ],
            ]],
        ];
    }

    public function test_calcule_distance_duree_heures_de_passage_et_trace(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(['*' => Http::response($this->reponseOsrm())]);

        $this->postJson('/api/v1/itineraires', $this->demande())
            ->assertOk()
            ->assertExactJson(['data' => [
                'distance_km' => 23.46,
                'duree_estimee_minutes' => 26,
                'date_heure_depart' => '2026-12-20T08:00:00+01:00',
                'date_heure_arrivee' => '2026-12-20T08:25:30+01:00',
                'points_rendez_vous' => [[
                    'ordre_passage' => 1,
                    'latitude_point' => 43.45,
                    'longitude_point' => -1.5,
                    'minutes_depuis_depart' => 10,
                    'heure_passage' => '2026-12-20T08:10:00+01:00',
                ]],
                'trace' => [[43.493, -1.475], [43.45, -1.5], [43.483, -1.559]],
            ]]);

        // osrm recoit longitude,latitude : depart, point de rendez-vous puis arrivee
        Http::assertSent(fn (Request $requete) => str_contains($requete->url(), '/route/v1/driving/-1.475,43.493;-1.5,43.45;-1.559,43.483')
            && str_contains($requete->url(), 'overview=simplified'));
    }

    public function test_rien_n_est_enregistre(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(['*' => Http::response($this->reponseOsrm())]);

        $this->postJson('/api/v1/itineraires', $this->demande())->assertOk();

        $this->assertDatabaseCount('trajet', 0);
        $this->assertDatabaseCount('point_rendez_vous', 0);
    }

    public function test_sans_date_de_depart_les_heures_valent_null(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(['*' => Http::response($this->reponseOsrm())]);

        $this->postJson('/api/v1/itineraires', $this->demande(['date_heure_depart' => null]))
            ->assertOk()
            ->assertJsonPath('data.duree_estimee_minutes', 26)
            ->assertJsonPath('data.date_heure_arrivee', null)
            ->assertJsonPath('data.points_rendez_vous.0.heure_passage', null)
            ->assertJsonPath('data.points_rendez_vous.0.minutes_depuis_depart', 10);
    }

    public function test_osrm_injoignable_donne_503_avec_un_message_lisible(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(fn () => throw new ConnectionException('Connection timed out'));

        $this->postJson('/api/v1/itineraires', $this->demande())
            ->assertStatus(503)
            ->assertExactJson(['message' => ItineraireIndisponibleException::MESSAGE])
            ->assertHeader('Retry-After', '60');
    }

    public function test_osrm_en_panne_donne_503(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(['*' => Http::response('Bad Gateway', 502)]);

        $this->postJson('/api/v1/itineraires', $this->demande())
            ->assertStatus(503)
            ->assertJsonPath('message', ItineraireIndisponibleException::MESSAGE);
    }

    public function test_aucune_route_possible_donne_422(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake(['*' => Http::response(['code' => 'NoRoute', 'message' => 'Impossible route between points'], 400)]);

        $this->postJson('/api/v1/itineraires', $this->demande())
            ->assertUnprocessable()
            ->assertJsonPath('errors.itineraire.0', ItineraireService::MESSAGE_AUCUNE_ROUTE);
    }

    public function test_saisie_invalide_donne_422_sans_appeler_osrm(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake();

        $this->postJson('/api/v1/itineraires', ['latitude_depart' => 120, 'longitude_depart' => -1.475])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['latitude_depart', 'latitude_arrivee', 'longitude_arrivee']);

        Http::assertNothingSent();
    }

    public function test_trop_de_points_de_rendez_vous_donne_422(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake();

        $points = array_fill(0, CalculerItineraireRequest::POINTS_MAX + 1, ['latitude_point' => 43.45, 'longitude_point' => -1.5]);

        $this->postJson('/api/v1/itineraires', $this->demande(['points_rendez_vous' => $points]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['points_rendez_vous']);

        Http::assertNothingSent();
    }

    public function test_sans_jeton_donne_401(): void
    {
        Http::fake();

        $this->postJson('/api/v1/itineraires', $this->demande())->assertUnauthorized();

        Http::assertNothingSent();
    }
}
