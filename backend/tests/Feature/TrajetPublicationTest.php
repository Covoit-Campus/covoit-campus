<?php

namespace Tests\Feature;

use App\Http\Requests\CalculerItineraireRequest;
use App\Mail\MailNotification;
use App\Models\Notification;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TrajetPublicationTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $conducteur;

    // reponse simulee d'osrm : 'ok', 'panne' (injoignable) ou 'sans_route'
    private string $osrm = 'ok';

    protected function setUp(): void
    {
        parent::setUp();
        Carbon::setTestNow('2026-12-16 10:00:00');
        Mail::fake();

        $this->conducteur = Utilisateur::factory()->create();
        Voiture::factory()->create([
            'plaque_immatriculation' => 'AB-123-CD',
            'nb_places' => 5,
            'id_conducteur' => $this->conducteur->id_utilisateur,
        ]);

        // OSRM simule : 5 minutes par troncon, 20 minutes et 8,4 km au total (aucun appel reel)
        Http::preventStrayRequests();
        Http::fake(['*' => function (Request $requete) {
            return match ($this->osrm) {
                'panne' => throw new ConnectionException('délai dépassé'),
                'sans_route' => Http::response(['code' => 'NoRoute', 'routes' => []], 400),
                default => Http::response($this->reponseOsrm($requete)),
            };
        }]);
    }

    /**
     * Reponse d'osrm : un troncon de 5 minutes entre chaque etape, le dernier allonge pour faire 20 minutes.
     *
     * @return array<string, mixed>
     */
    private function reponseOsrm(Request $requete): array
    {
        // nombre de points dans l'adresse (.../driving/lon,lat;lon,lat;...)
        $etapes = substr_count((string) parse_url($requete->url(), PHP_URL_PATH), ';') + 1;
        $troncons = array_fill(0, $etapes - 1, ['distance' => 1000, 'duration' => 300]);
        $troncons[$etapes - 2]['duration'] = 1200 - 300 * ($etapes - 2);

        return [
            'code' => 'Ok',
            'routes' => [[
                'distance' => 8400,
                'duration' => 1200,
                'legs' => $troncons,
                'geometry' => ['type' => 'LineString', 'coordinates' => []],
            ]],
        ];
    }

    /**
     * @param  array<string, mixed>  $remplacements
     * @return array<string, mixed>
     */
    private function trajet(array $remplacements = []): array
    {
        return array_merge([
            'adresse_depart' => '12 rue Thiers, 64100 Bayonne',
            'ville_depart' => 'Bayonne',
            'latitude_depart' => 43.492556,
            'longitude_depart' => -1.4747,
            'adresse_arrivee' => 'IUT de Bayonne, Anglet',
            'ville_arrivee' => 'Anglet',
            'latitude_arrivee' => 43.479521,
            'longitude_arrivee' => -1.509437,
            'date_heure_depart' => '2026-12-18 07:45:00',
            'plaque_immatriculation' => 'AB-123-CD',
            'nb_places_passagers_proposees' => 3,
        ], $remplacements);
    }

    public function test_le_conducteur_publie_un_trajet(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet())
            ->assertCreated()
            ->assertJsonPath('data.depart.ville', 'Bayonne')
            ->assertJsonPath('data.est_conducteur', true)
            ->assertJsonPath('data.voiture.plaque_immatriculation', 'AB-123-CD')
            ->assertJsonPath('data.distance_km', 8.4)
            ->assertJsonPath('data.duree_estimee_minutes', 20)
            ->assertJsonPath('data.date_heure_arrivee', Carbon::parse('2026-12-18 08:05:00')->toIso8601String())
            ->assertJsonPath('data.nb_places_passagers_libres', 3)
            ->assertJsonPath('data.nb_arrets', 0)
            ->assertJsonPath('data.statut_trajet', 'publié')
            ->assertJsonPath('data.points_rendez_vous', []);

        $this->assertDatabaseHas('trajet', [
            'id_conducteur' => $this->conducteur->id_utilisateur,
            'plaque_immatriculation' => 'AB-123-CD',
        ]);
    }

    public function test_les_points_de_rendez_vous_sont_enregistres_dans_l_ordre(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet(['points_rendez_vous' => [
            ['adresse_point' => 'Gare de Bayonne', 'latitude_point' => 43.4964, 'longitude_point' => -1.4704],
            ['adresse_point' => 'Mairie d\'Anglet', 'latitude_point' => 43.4851, 'longitude_point' => -1.5185],
        ]]))
            ->assertCreated()
            ->assertJsonPath('data.nb_arrets', 2)
            ->assertJsonPath('data.points_rendez_vous.0.adresse', 'Gare de Bayonne')
            ->assertJsonPath('data.points_rendez_vous.0.ordre_passage', 1)
            ->assertJsonPath('data.points_rendez_vous.0.heure_passage', Carbon::parse('2026-12-18 07:50:00')->toIso8601String())
            ->assertJsonPath('data.points_rendez_vous.1.ordre_passage', 2)
            ->assertJsonPath('data.points_rendez_vous.1.heure_passage', Carbon::parse('2026-12-18 07:55:00')->toIso8601String());
    }

    public function test_pas_plus_de_cinq_points_de_rendez_vous(): void
    {
        Sanctum::actingAs($this->conducteur);

        $point = ['adresse_point' => 'Gare de Bayonne', 'latitude_point' => 43.4964, 'longitude_point' => -1.4704];

        $this->postJson('/api/v1/trajets', $this->trajet(['points_rendez_vous' => array_fill(0, CalculerItineraireRequest::POINTS_MAX + 1, $point)]))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['points_rendez_vous' => 'Un trajet compte au maximum 5 points de rendez-vous.']);

        $this->assertSame(0, Trajet::count());
    }

    public function test_le_conducteur_envoye_par_l_appli_est_ignore(): void
    {
        $autre = Utilisateur::factory()->create();
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet(['id_conducteur' => $autre->id_utilisateur]))
            ->assertCreated();

        $this->assertSame(0, Trajet::where('id_conducteur', $autre->id_utilisateur)->count());
    }

    public function test_une_date_passee_est_refusee(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-16 09:59:00']))
            ->assertUnprocessable()
            ->assertJsonPath('errors.date_heure_depart.0', 'La date et l\'heure de départ sont déjà passées.');
    }

    public function test_les_champs_manquants_sont_signales(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'adresse_depart', 'latitude_depart', 'adresse_arrivee', 'latitude_arrivee',
                'date_heure_depart', 'plaque_immatriculation', 'nb_places_passagers_proposees',
            ]);
    }

    public function test_le_vehicule_d_un_autre_membre_est_refuse(): void
    {
        Voiture::factory()->create(['plaque_immatriculation' => 'ZZ-999-ZZ']);
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet(['plaque_immatriculation' => 'ZZ-999-ZZ']))
            ->assertUnprocessable()
            ->assertJsonPath('errors.plaque_immatriculation.0', 'Choisissez un de vos véhicules.');
    }

    public function test_pas_plus_de_places_que_la_voiture_moins_le_conducteur(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet(['nb_places_passagers_proposees' => 5]))
            ->assertUnprocessable()
            ->assertJsonPath('errors.nb_places_passagers_proposees.0', 'Votre véhicule permet de proposer au plus 4 places.');

        $this->postJson('/api/v1/trajets', $this->trajet(['nb_places_passagers_proposees' => 4]))
            ->assertCreated();
    }

    public function test_un_creneau_deja_pris_est_refuse(): void
    {
        Sanctum::actingAs($this->conducteur);
        $this->postJson('/api/v1/trajets', $this->trajet())->assertCreated();

        // 07:45-08:05 deja pris : un depart a 08:00 chevauche
        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-18 08:00:00']))
            ->assertConflict()
            ->assertExactJson(['message' => 'Vous avez déjà publié un trajet sur ce créneau.']);

        // a 08:05, le premier trajet est arrive : accepte
        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-18 08:05:00']))
            ->assertCreated();
    }

    public function test_un_trajet_annule_ne_bloque_pas_le_creneau(): void
    {
        Sanctum::actingAs($this->conducteur);
        $this->postJson('/api/v1/trajets', $this->trajet())->assertCreated();
        Trajet::query()->update(['statut_trajet' => Trajet::STATUT_ANNULE]);

        $this->postJson('/api/v1/trajets', $this->trajet())->assertCreated();
    }

    public function test_pas_plus_de_quatre_trajets_par_jour(): void
    {
        Sanctum::actingAs($this->conducteur);
        foreach (['07:00', '09:00', '12:00', '17:00'] as $heure) {
            $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => "2026-12-18 {$heure}:00"]))
                ->assertCreated();
        }

        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-18 20:00:00']))
            ->assertConflict()
            ->assertExactJson(['message' => 'Vous avez déjà publié 4 trajets ce jour-là, le maximum autorisé.']);

        // le lendemain est un autre jour
        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-19 07:00:00']))
            ->assertCreated();
    }

    public function test_cartographie_indisponible_renvoie_503(): void
    {
        $this->osrm = 'panne';
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet())
            ->assertStatus(503)
            ->assertJsonPath('message', 'Le calcul d\'itinéraire est momentanément indisponible. Réessayez dans quelques minutes.');

        $this->assertSame(0, Trajet::count());
    }

    public function test_aucune_route_renvoie_422(): void
    {
        $this->osrm = 'sans_route';
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet())
            ->assertUnprocessable()
            ->assertJsonPath('errors.itineraire.0', 'Aucun itinéraire routier ne relie ces points.');

        $this->assertSame(0, Trajet::count());
    }

    public function test_le_conducteur_recoit_une_notification_et_un_e_mail(): void
    {
        Sanctum::actingAs($this->conducteur);

        $this->postJson('/api/v1/trajets', $this->trajet())->assertCreated();

        // depart a 07:45 utc, 08:45 a Paris ; ni adresse ni plaque dans le texte
        $contenu = 'Votre trajet Bayonne - Anglet du 18/12 à 08:45 est publié.';
        $this->assertSame(1, Notification::count());
        $this->assertDatabaseHas('notification', [
            'id_utilisateur' => $this->conducteur->id_utilisateur,
            'titre' => 'Trajet publié',
            'contenu' => $contenu,
            'estEmail_notification' => true,
        ]);
        Mail::assertQueuedCount(1);
        Mail::assertQueued(MailNotification::class, fn (MailNotification $mail) => $mail->hasTo($this->conducteur->email_universitaire)
            && $mail->titre === 'Trajet publié'
            && $mail->contenu === $contenu);
    }

    public function test_rien_n_est_envoye_si_la_publication_est_refusee(): void
    {
        Sanctum::actingAs($this->conducteur);

        // 422 champ invalide, puis 503 osrm en panne
        $this->postJson('/api/v1/trajets', $this->trajet(['date_heure_depart' => '2026-12-16 09:59:00']))->assertUnprocessable();
        $this->osrm = 'panne';
        $this->postJson('/api/v1/trajets', $this->trajet())->assertStatus(503);
        $this->assertSame(0, Notification::count());
        Mail::assertNothingQueued();

        // 409 : creneau deja pris, seul le premier trajet est confirme
        $this->osrm = 'ok';
        $this->postJson('/api/v1/trajets', $this->trajet())->assertCreated();
        $this->postJson('/api/v1/trajets', $this->trajet())->assertConflict();
        $this->assertSame(1, Notification::count());
        Mail::assertQueuedCount(1);
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $this->postJson('/api/v1/trajets', $this->trajet())->assertUnauthorized();
    }
}
