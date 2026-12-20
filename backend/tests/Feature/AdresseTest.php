<?php

namespace Tests\Feature;

use App\Exceptions\AdressesIndisponiblesException;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\Attributes\TestWith;
use Tests\TestCase;

class AdresseTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $utilisateur;

    protected function setUp(): void
    {
        parent::setUp();
        $this->utilisateur = Utilisateur::factory()->create();

        // aucun appel reel a l'ign pendant les tests : tout appel non simule fait echouer le test
        Http::preventStrayRequests();
    }

    /**
     * Une adresse comme l'API de l'IGN la renvoie (geojson).
     *
     * @return array<string, mixed>
     */
    private function ligne(string $libelle, string $ville, float $score, string $codePostal = '64100', string $type = 'street'): array
    {
        return [
            'type' => 'Feature',
            'geometry' => ['type' => 'Point', 'coordinates' => [-1.478439, 43.493683]],
            'properties' => ['label' => $libelle, 'name' => explode(" $codePostal", $libelle)[0], 'score' => $score, 'postcode' => $codePostal, 'city' => $ville, 'type' => $type],
        ];
    }

    /**
     * Simule l'IGN : une reponse pour les departements proches, une autre pour toute la France.
     *
     * @param  list<array<string, mixed>>  $proches
     * @param  list<array<string, mixed>>  $france
     */
    private function simulerIgn(array $proches, array $france = []): void
    {
        Http::fake(fn (Request $requete) => Http::response([
            'type' => 'FeatureCollection',
            'features' => isset($requete->data()['depcode']) ? $proches : $france,
        ]));
    }

    public function test_renvoie_les_suggestions(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn([$this->ligne('Place des Basques 64100 Bayonne', 'Bayonne', 0.97)]);

        $this->getJson('/api/v1/adresses?q=place des basques')
            ->assertOk()
            ->assertExactJson(['data' => [[
                'libelle' => 'Place des Basques 64100 Bayonne',
                'ville' => 'Bayonne',
                'code_postal' => '64100',
                'latitude' => 43.493683,
                'longitude' => -1.478439,
            ]]]);

        // un seul appel : 5 resultats au maximum, dans les departements proches des campus
        Http::assertSentCount(1);
        Http::assertSent(fn (Request $requete) => str_starts_with($requete->url(), 'https://data.geopf.fr/geocodage/search?')
            && $requete['q'] === 'place des basques'
            && (int) $requete['limit'] === 5
            && $requete['depcode'] === '64,40');
    }

    public function test_cherche_dans_toute_la_france_si_rien_de_proche_ne_correspond(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn(
            [$this->ligne('Route de Bordeaux 64121 Serres-Castet', 'Serres-Castet', 0.63, '64121')],
            [
                $this->ligne('Bordeaux', 'Bordeaux', 0.88, '33000'),
                $this->ligne('Rue de Bordeaux 37000 Tours', 'Tours', 0.65, '37000'),
                // deja dans les adresses proches : affichee une seule fois
                $this->ligne('Route de Bordeaux 64121 Serres-Castet', 'Serres-Castet', 0.6, '64121'),
            ],
        );

        // Bordeaux d'abord, puis l'adresse proche devant celle de Tours
        $this->assertSame(
            ['Bordeaux', 'Route de Bordeaux 64121 Serres-Castet', 'Rue de Bordeaux 37000 Tours'],
            $this->getJson('/api/v1/adresses?q=bordeaux')->assertOk()->json('data.*.libelle'),
        );
        Http::assertSentCount(2);
    }

    #[TestWith(['bordeaux', 'locality'])]
    #[TestWith(['bordeaux', 'street'])]
    #[TestWith(['bordea', 'locality'])]
    public function test_un_hameau_proche_ne_cache_pas_la_grande_ville_du_meme_nom(string $recherche, string $type): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn(
            [$this->ligne('Bordeaux 40090 Cère', 'Cère', 0.87, '40090', $type)],
            [$this->ligne('Bordeaux', 'Bordeaux', 0.88, '33000', 'municipality')],
        );

        $this->assertSame(
            ['Bordeaux', 'Bordeaux 40090 Cère'],
            $this->getJson('/api/v1/adresses?q='.$recherche)->assertOk()->json('data.*.libelle'),
        );
    }

    public function test_cinq_suggestions_au_maximum(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $lignes = fn (string $ville) => array_map(fn (int $i) => $this->ligne("$i rue du Port $ville", $ville, 0.6), range(1, 5));
        $this->simulerIgn($lignes('Hendaye'), $lignes('Lille'));

        $this->getJson('/api/v1/adresses?q=rue du port')->assertOk()->assertJsonCount(5, 'data');
    }

    public function test_adresse_introuvable_renvoie_une_liste_vide(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn([]);

        $this->getJson('/api/v1/adresses?q=qsdfghjkl')->assertOk()->assertExactJson(['data' => []]);
    }

    public function test_une_ligne_incomplete_est_ignoree(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $sansPosition = $this->ligne('Sans position', 'Bayonne', 0.9);
        unset($sansPosition['geometry']);
        $this->simulerIgn([$sansPosition, $this->ligne('Bayonne', 'Bayonne', 0.8, type: 'municipality')]);

        $this->assertSame(['Bayonne'], $this->getJson('/api/v1/adresses?q=bayonne')->assertOk()->json('data.*.libelle'));
    }

    public function test_la_meme_recherche_vient_du_cache(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn([$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]);

        // majuscules et espaces en trop : c'est la meme recherche
        foreach (['bayonne', 'Bayonne', '  BAYONNE '] as $q) {
            $this->getJson('/api/v1/adresses?q='.urlencode($q))->assertOk()->assertJsonCount(1, 'data');
        }

        Http::assertSentCount(1);
    }

    /**
     * @return array<string, array{string, string}>
     */
    public static function recherchesRefusees(): array
    {
        return [
            'absente' => ['', 'Saisissez une adresse.'],
            'trop courte' => ['?q=ba', 'Saisissez au moins 3 caractères.'],
            'trop courte sans ses espaces' => ['?q=%20%20ba%20%20', 'Saisissez au moins 3 caractères.'],
            'commence par un symbole' => ['?q=%3F%3F%3F', 'L\'adresse doit commencer par une lettre ou un chiffre.'],
        ];
    }

    #[DataProvider('recherchesRefusees')]
    public function test_recherche_refusee_donne_422_sans_appeler_l_ign(string $parametres, string $message): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fake();

        $this->getJson('/api/v1/adresses'.$parametres)
            ->assertUnprocessable()
            ->assertJsonPath('errors.q.0', $message);

        Http::assertNothingSent();
    }

    public function test_ign_injoignable_donne_503_sans_garder_l_adresse_dans_les_logs(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Log::spy();
        Http::fake(['*' => Http::failedConnection()]);

        $this->getJson('/api/v1/adresses?q=12 rue secrete')
            ->assertStatus(503)
            ->assertExactJson(['message' => AdressesIndisponiblesException::MESSAGE])
            ->assertHeader('Retry-After', '30');

        Log::shouldHaveReceived('warning')->once()->withArgs(fn (string $message) => ! str_contains($message, 'secrete'));
    }

    public function test_ign_en_erreur_donne_503_et_n_est_pas_garde_en_cache(): void
    {
        Sanctum::actingAs($this->utilisateur);
        Http::fakeSequence()
            ->push('Too Many Requests', 429)
            ->push(['features' => [$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]]);

        $this->getJson('/api/v1/adresses?q=bayonne')
            ->assertStatus(503)
            ->assertJsonPath('message', AdressesIndisponiblesException::MESSAGE);

        // l'ign est revenue : la recherche suivante aboutit
        $this->getJson('/api/v1/adresses?q=bayonne')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_trop_d_appels_donne_429_pour_ce_membre_seulement(): void
    {
        Sanctum::actingAs($this->utilisateur);
        $this->simulerIgn([$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]);

        for ($i = 0; $i < 60; $i++) {
            $this->getJson('/api/v1/adresses?q=bayonne')->assertOk();
        }
        $this->getJson('/api/v1/adresses?q=bayonne')
            ->assertTooManyRequests()
            ->assertJsonPath('message', 'Trop de requêtes, réessayez plus tard.');

        // meme reseau, autre membre : il n'est pas bloque
        Sanctum::actingAs(Utilisateur::factory()->create());
        $this->getJson('/api/v1/adresses?q=bayonne')->assertOk();
    }

    public function test_sans_jeton_la_route_est_publique(): void
    {
        // la recherche de trajets marche sans connexion (TS32) : un visiteur a aussi les suggestions
        $this->simulerIgn([$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]);

        $this->getJson('/api/v1/adresses?q=bayonne')->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_sans_jeton_la_limite_compte_par_adresse_ip(): void
    {
        $this->simulerIgn([$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]);

        for ($i = 0; $i < 60; $i++) {
            $this->getJson('/api/v1/adresses?q=bayonne')->assertOk();
        }
        $this->getJson('/api/v1/adresses?q=bayonne')->assertTooManyRequests();

        // autre adresse IP : pas bloquee
        $this->withServerVariables(['REMOTE_ADDR' => '10.0.0.2'])
            ->getJson('/api/v1/adresses?q=bayonne')
            ->assertOk();
    }

    public function test_un_membre_connecte_n_est_pas_bloque_par_les_visiteurs_du_meme_reseau(): void
    {
        $this->simulerIgn([$this->ligne('Bayonne', 'Bayonne', 0.95, type: 'municipality')]);

        // 60 appels de visiteurs depuis la meme adresse IP (ex. wifi du campus)
        for ($i = 0; $i < 60; $i++) {
            $this->getJson('/api/v1/adresses?q=bayonne')->assertOk();
        }

        // le membre connecte a sa propre limite
        Sanctum::actingAs($this->utilisateur);
        $this->getJson('/api/v1/adresses?q=bayonne')->assertOk();
    }
}
