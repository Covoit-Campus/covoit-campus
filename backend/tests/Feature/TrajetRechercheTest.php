<?php

namespace Tests\Feature;

use App\Http\Resources\ProfilResource;
use App\Models\Campus;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TrajetRechercheTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // on fige l'heure a midi : les trajets de "ce matin" sont passes, ceux de "cet apres-midi" a venir
        $this->travelTo(now()->setTime(12, 0));
    }

    /**
     * Par defaut : Bidart -> Anglet demain (comme TrajetFactory).
     *
     * @param  array<string, mixed>  $criteres
     * @return TestResponse<JsonResponse>
     */
    private function rechercher(array $criteres = []): TestResponse
    {
        $criteres = array_merge([
            'ville_depart' => 'Bidart',
            'ville_arrivee' => 'Anglet',
            'date' => now()->addDay()->toDateString(),
        ], $criteres);

        return $this->getJson('/api/v1/trajets?'.http_build_query($criteres));
    }

    /**
     * @return list<int>
     */
    private function idsTrouves(TestResponse $reponse): array
    {
        return collect($reponse->json('data'))->pluck('id_trajet')->map(fn ($id) => (int) $id)->all();
    }

    public function test_sans_jeton_seulement_lieux_date_heure_et_places(): void
    {
        Trajet::factory()->create();

        $reponse = $this->rechercher()->assertOk()->assertJsonCount(1, 'data');

        $this->assertSame([
            'ville_depart',
            'campus_depart',
            'ville_arrivee',
            'campus_arrivee',
            'date_heure_depart',
            'date_heure_arrivee',
            'nb_places_passagers_libres',
        ], array_keys($reponse->json('data.0')));
        $reponse->assertJsonPath('data.0.ville_depart', 'Bidart')
            ->assertJsonPath('data.0.nb_places_passagers_libres', 3);
    }

    public function test_avec_jeton_identifiant_et_conducteur_en_plus(): void
    {
        $trajet = Trajet::factory()->create();
        $conducteur = $trajet->conducteur;
        $conducteur->forceFill(['photo_url' => 'photos/1-abc.webp'])->save();
        Sanctum::actingAs(Utilisateur::factory()->create());

        $this->rechercher()
            ->assertOk()
            ->assertJsonPath('data.0.id_trajet', $trajet->id_trajet)
            ->assertJsonPath('data.0.conducteur', [
                'id_utilisateur' => $conducteur->id_utilisateur,
                'prenom' => $conducteur->prenom,
                'photo_url' => ProfilResource::adressePhoto('photos/1-abc.webp'),
            ]);
    }

    public function test_trajets_annules_passes_et_complets_exclus(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $aujourdhui = now()->toDateString();

        $bon = Trajet::factory()->create(['date_heure_depart' => now()->setTime(15, 0), 'date_heure_arrivee' => now()->setTime(15, 20)]);
        Trajet::factory()->annule()->create(['date_heure_depart' => now()->setTime(16, 0), 'date_heure_arrivee' => now()->setTime(16, 20)]);
        // deja parti ce matin, meme s'il est encore "publie"
        Trajet::factory()->create(['date_heure_depart' => now()->setTime(9, 0), 'date_heure_arrivee' => now()->setTime(9, 20)]);
        Trajet::factory()->create(['date_heure_depart' => now()->setTime(17, 0), 'date_heure_arrivee' => now()->setTime(17, 20), 'nb_places_passagers_libres' => 0]);

        $this->assertSame([$bon->id_trajet], $this->idsTrouves($this->rechercher(['date' => $aujourdhui])->assertOk()));
    }

    public function test_nombre_de_places_demande(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $troisPlaces = Trajet::factory()->create();
        Trajet::factory()->create(['nb_places_passagers_libres' => 1]);

        $this->assertSame([$troisPlaces->id_trajet], $this->idsTrouves($this->rechercher(['places' => 2])));
    }

    public function test_filtre_par_ville_sans_tenir_compte_des_majuscules(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $bidart = Trajet::factory()->create();
        Trajet::factory()->create(['ville_depart' => 'Biarritz']);
        Trajet::factory()->create(['ville_arrivee' => 'Pau']);

        $this->assertSame([$bidart->id_trajet], $this->idsTrouves($this->rechercher(['ville_depart' => 'bidart', 'ville_arrivee' => 'ANGLET'])));
    }

    public function test_filtre_par_campus(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $campus = Campus::factory()->create();
        $versCampus = Trajet::factory()->create(['id_campus_arrivee' => $campus->id_campus, 'ville_arrivee' => 'Anglet']);
        Trajet::factory()->create();

        $reponse = $this->rechercher(['ville_arrivee' => null, 'id_campus_arrivee' => $campus->id_campus])->assertOk();

        $this->assertSame([$versCampus->id_trajet], $this->idsTrouves($reponse));
        $reponse->assertJsonPath('data.0.campus_arrivee', $campus->nom_campus);
    }

    public function test_filtre_par_heure_et_tri_par_heure_de_depart(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $demain = now()->addDay();
        $soir = Trajet::factory()->create(['date_heure_depart' => $demain->copy()->setTime(18, 0), 'date_heure_arrivee' => $demain->copy()->setTime(18, 20)]);
        $aprem = Trajet::factory()->create(['date_heure_depart' => $demain->copy()->setTime(14, 0), 'date_heure_arrivee' => $demain->copy()->setTime(14, 20)]);
        Trajet::factory()->create(); // demain 8h15, avant l'heure demandee
        // apres-demain : autre jour, exclu
        Trajet::factory()->create(['date_heure_depart' => now()->addDays(2)->setTime(14, 0), 'date_heure_arrivee' => now()->addDays(2)->setTime(14, 20)]);

        $this->assertSame([$aprem->id_trajet, $soir->id_trajet], $this->idsTrouves($this->rechercher(['heure' => '12:00'])));
    }

    public function test_vers_un_campus_par_heure_d_arrivee(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        $demain = now()->addDay()->toDateString();
        // heures de Paris, enregistrees en UTC comme quand l'appli publie
        $paris = fn (string $heure) => Carbon::parse($demain.' '.$heure, 'Europe/Paris')->utc();
        $trajet = fn (string $depart, string $arrivee) => Trajet::factory()->create([
            'date_heure_depart' => $paris($depart),
            'date_heure_arrivee' => $paris($arrivee),
        ]);
        $juste = $trajet('07:35', '07:55');
        $tot = $trajet('07:10', '07:30');
        $trajet('06:30', '06:50'); // arrive plus d'une heure avant le cours
        $trajet('07:50', '08:10'); // arrive apres le debut du cours

        // cours a 8h : le trajet qui arrive le plus pres de 8h d'abord
        $this->assertSame([$juste->id_trajet, $tot->id_trajet], $this->idsTrouves($this->rechercher(['heure_arrivee' => '08:00'])));
    }

    public function test_l_heure_saisie_est_celle_de_paris(): void
    {
        Sanctum::actingAs(Utilisateur::factory()->create());
        // hiver : Paris = UTC+1 ; l'appli a publie un depart a 17h20 heure de Paris (16h20 UTC)
        $demain = now()->addDay()->toDateString();
        $trajet = Trajet::factory()->create([
            'date_heure_depart' => Carbon::parse($demain.' 17:20', 'Europe/Paris')->utc(),
            'date_heure_arrivee' => Carbon::parse($demain.' 17:40', 'Europe/Paris')->utc(),
        ]);

        // fin de cours a 17h15 heure de Paris : le trajet de 17h20 est propose
        $this->assertSame([$trajet->id_trajet], $this->idsTrouves($this->rechercher(['heure' => '17:15'])));
        // a 17h30 il est deja parti
        $this->assertSame([], $this->idsTrouves($this->rechercher(['heure' => '17:30'])));
    }

    public function test_heure_de_depart_et_d_arrivee_ensemble_donnent_422(): void
    {
        $this->rechercher(['heure' => '17:15', 'heure_arrivee' => '08:00'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['heure_arrivee']);
    }

    public function test_pagination_par_20(): void
    {
        Trajet::factory()->count(21)->create();

        $this->rechercher()
            ->assertOk()
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('meta.total', 21)
            ->assertJsonPath('meta.per_page', 20)
            ->assertJsonPath('meta.last_page', 2);

        $this->rechercher(['page' => 2])->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_aucun_resultat_donne_une_liste_vide(): void
    {
        $this->rechercher()->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_date_passee_donne_422(): void
    {
        $this->rechercher(['date' => now()->subDay()->toDateString()])
            ->assertUnprocessable()
            ->assertJsonPath('errors.date.0', 'La date ne peut pas être passée.');
    }

    public function test_criteres_manquants_donnent_422(): void
    {
        $this->getJson('/api/v1/trajets')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['ville_depart', 'id_campus_depart', 'ville_arrivee', 'id_campus_arrivee', 'date']);
    }

    public function test_heure_et_places_invalides_donnent_422(): void
    {
        $this->rechercher(['heure' => '25h', 'places' => 0])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['heure', 'places']);
    }
}
