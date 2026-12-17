<?php

namespace Tests\Feature;

use App\Exceptions\ItineraireIndisponibleException;
use App\Models\Campus;
use App\Models\PointRendezVous;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Services\ItineraireService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ItineraireTrajetTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // aucun appel reel a osrm pendant les tests
        Http::preventStrayRequests();
    }

    /**
     * Reponse d'osrm avec un trace de 3 points (geojson : longitude puis latitude).
     *
     * @return array<string, mixed>
     */
    private function reponseOsrm(): array
    {
        return [
            'code' => 'Ok',
            'routes' => [[
                'distance' => 14200,
                'duration' => 1200,
                'legs' => [['distance' => 6000, 'duration' => 500], ['distance' => 8200, 'duration' => 700]],
                'geometry' => [
                    'type' => 'LineString',
                    'coordinates' => [[-1.5913, 43.4359], [-1.5464, 43.4647], [-1.509437, 43.479521]],
                ],
            ]],
        ];
    }

    private function trajetAvecUnPoint(): Trajet
    {
        $campus = Campus::factory()->create(['nom_campus' => 'Montaury']);
        $trajet = Trajet::factory()->create(['id_campus_arrivee' => $campus->id_campus, 'nb_arrets' => 1]);
        PointRendezVous::factory()->create([
            'id_trajet' => $trajet->id_trajet,
            'ordre_passage' => 1,
            'adresse_point' => 'Rond-point de la Négresse',
            'latitude_point' => 43.4647,
            'longitude_point' => -1.5464,
        ]);

        return $trajet;
    }

    public function test_un_membre_voit_l_itineraire_avec_le_trace(): void
    {
        Http::fake(['*' => Http::response($this->reponseOsrm())]);
        $trajet = $this->trajetAvecUnPoint();
        // n'importe quel membre connecte, pas seulement le conducteur
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonPath('data.id_trajet', $trajet->id_trajet)
            ->assertJsonPath('data.depart.ville', 'Bidart')
            ->assertJsonPath('data.arrivee.campus', 'Montaury')
            ->assertJsonPath('data.points_rendez_vous.0.adresse', 'Rond-point de la Négresse')
            ->assertJsonPath('data.points_rendez_vous.0.ordre_passage', 1)
            // distance et duree enregistrees a la publication, pas celles d'osrm
            ->assertJsonPath('data.distance_km', 14)
            ->assertJsonPath('data.duree_estimee_minutes', 20)
            // trace en [latitude, longitude]
            ->assertJsonPath('data.trace.0', [43.4359, -1.5913])
            ->assertJsonCount(3, 'data.trace')
            ->assertJsonPath('data.message_trace', null)
            ->assertJsonStructure(['data' => [
                'statut_trajet', 'date_heure_depart', 'date_heure_arrivee',
                'depart' => ['adresse', 'latitude', 'longitude'],
                'points_rendez_vous' => [['latitude', 'longitude', 'heure_passage']],
            ]])
            // rien du conducteur ni du vehicule ici
            ->assertJsonMissingPath('data.conducteur')
            ->assertJsonMissingPath('data.voiture');

        // depart, point de rendez-vous puis arrivee, dans l'ordre de passage
        Http::assertSent(fn (Request $requete) => str_contains(
            $requete->url(),
            '/route/v1/driving/-1.5913,43.4359;-1.5464,43.4647;-1.509437,43.479521',
        ));
    }

    public function test_sans_point_de_rendez_vous_osrm_recoit_depart_et_arrivee(): void
    {
        Http::fake(['*' => Http::response($this->reponseOsrm())]);
        $trajet = Trajet::factory()->create();
        Sanctum::actingAs($trajet->conducteur);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonPath('data.points_rendez_vous', [])
            ->assertJsonCount(3, 'data.trace');

        Http::assertSent(fn (Request $requete) => str_contains(
            $requete->url(),
            '/route/v1/driving/-1.5913,43.4359;-1.509437,43.479521?',
        ));
    }

    public function test_le_trace_est_calcule_une_seule_fois(): void
    {
        Http::fake(['*' => Http::response($this->reponseOsrm())]);
        $trajet = $this->trajetAvecUnPoint();
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")->assertOk();
        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonCount(3, 'data.trace');

        Http::assertSentCount(1);
    }

    public function test_un_trajet_modifie_a_un_nouveau_trace(): void
    {
        Http::fake(['*' => Http::response($this->reponseOsrm())]);
        $trajet = $this->trajetAvecUnPoint();
        Sanctum::actingAs($trajet->conducteur);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")->assertOk();
        // nouveau depart (TS27) : l'ancien trace ne correspond plus
        $trajet->update(['latitude_depart' => 43.4929, 'longitude_depart' => -1.4748]);
        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")->assertOk();

        Http::assertSentCount(2);
    }

    public function test_osrm_indisponible_l_itineraire_arrive_sans_trace(): void
    {
        Http::fake(fn () => throw new ConnectionException('Connection timed out'));
        $trajet = $this->trajetAvecUnPoint();
        Sanctum::actingAs(Utilisateur::factory()->create());

        // E1 : 200 quand meme, l'appli affiche les etapes en texte
        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonPath('data.trace', null)
            ->assertJsonPath('data.message_trace', ItineraireIndisponibleException::MESSAGE)
            ->assertJsonPath('data.points_rendez_vous.0.adresse', 'Rond-point de la Négresse')
            ->assertJsonPath('data.distance_km', 14);
    }

    public function test_apres_une_panne_osrm_est_redemande(): void
    {
        // 1er appel : osrm en panne, 2e appel : osrm repond
        $appels = 0;
        Http::fake(function () use (&$appels) {
            $appels++;
            if ($appels === 1) {
                throw new ConnectionException('Connection timed out');
            }

            return Http::response($this->reponseOsrm());
        });
        $trajet = $this->trajetAvecUnPoint();
        Sanctum::actingAs(Utilisateur::factory()->create());

        // la panne n'est pas gardee en cache
        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")->assertJsonPath('data.trace', null);
        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")->assertJsonCount(3, 'data.trace');

        $this->assertSame(2, $appels);
    }

    public function test_aucune_route_l_itineraire_arrive_sans_trace(): void
    {
        Http::fake(['*' => Http::response(['code' => 'NoRoute', 'message' => 'Impossible route'], 400)]);
        $trajet = Trajet::factory()->create();
        Sanctum::actingAs($trajet->conducteur);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonPath('data.trace', null)
            ->assertJsonPath('data.message_trace', ItineraireService::MESSAGE_AUCUNE_ROUTE);
    }

    public function test_un_trajet_annule_a_toujours_son_itineraire(): void
    {
        Http::fake(['*' => Http::response($this->reponseOsrm())]);
        $trajet = Trajet::factory()->annule()->create();
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertOk()
            ->assertJsonPath('data.statut_trajet', Trajet::STATUT_ANNULE);
    }

    public function test_un_trajet_inconnu_renvoie_404(): void
    {
        Http::fake();
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->getJson('/api/v1/trajets/999999/itineraire')
            ->assertNotFound()
            ->assertJsonPath('message', 'Ressource introuvable.');

        Http::assertNothingSent();
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        Http::fake();
        $trajet = Trajet::factory()->create();

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}/itineraire")
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Vous devez être connecté.');

        Http::assertNothingSent();
    }
}
