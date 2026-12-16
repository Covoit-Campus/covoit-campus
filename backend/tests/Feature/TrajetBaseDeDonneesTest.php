<?php

namespace Tests\Feature;

use App\Models\Annulation;
use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Schema;
use LogicException;
use Tests\TestCase;

class TrajetBaseDeDonneesTest extends TestCase
{
    use RefreshDatabase;

    public function test_les_tables_du_sprint_2_existent(): void
    {
        foreach (['trajet', 'point_rendez_vous', 'reservation', 'annulation'] as $table) {
            $this->assertTrue(Schema::hasTable($table), "table $table manquante");
        }

        $this->assertTrue(Schema::hasIndex('trajet', 'trajet_recherche_index'));
    }

    public function test_valeurs_par_defaut_d_un_trajet_et_d_une_reservation(): void
    {
        $trajet = Trajet::factory()->create()->fresh();
        $reservation = Reservation::factory()->create(['id_trajet' => $trajet->id_trajet])->fresh();

        $this->assertSame(Trajet::STATUT_PUBLIE, $trajet->statut_trajet);
        $this->assertSame(0, $trajet->nb_arrets);
        $this->assertSame(Reservation::STATUT_EN_ATTENTE, $reservation->statut_reservation);
        $this->assertNotNull($reservation->date_demande);
    }

    public function test_la_voiture_du_trajet_appartient_au_conducteur(): void
    {
        $trajet = Trajet::factory()->create();

        $this->assertSame($trajet->id_conducteur, $trajet->voiture->id_conducteur);
        $this->assertTrue($trajet->estConducteur($trajet->conducteur));
        $this->assertFalse($trajet->estConducteur(Utilisateur::factory()->create()));
    }

    public function test_relations_entre_les_modeles(): void
    {
        $trajet = Trajet::factory()->create();
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 2]);
        $premier = PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 1]);
        $reservation = Reservation::factory()->create(['id_trajet' => $trajet->id_trajet, 'id_point_rdv' => $premier->id_point_rdv]);

        // les points reviennent toujours dans l'ordre de passage
        $this->assertSame([1, 2], $trajet->pointsRendezVous->pluck('ordre_passage')->all());
        $this->assertTrue($reservation->trajet->is($trajet));
        $this->assertTrue($reservation->pointRendezVous->is($premier));
        $this->assertTrue($reservation->passager->reservations->first()->is($reservation));
        $this->assertTrue($trajet->conducteur->trajets->first()->is($trajet));
        $this->assertTrue($trajet->voiture->trajets->first()->is($trajet));
    }

    public function test_deux_points_ne_peuvent_pas_avoir_le_meme_ordre(): void
    {
        $trajet = Trajet::factory()->create();
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 1]);

        $this->expectException(QueryException::class);
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 1]);
    }

    public function test_une_reservation_acceptee_retire_ses_places(): void
    {
        $trajet = Trajet::factory()->create();
        Reservation::factory()->acceptee()->create(['id_trajet' => $trajet->id_trajet, 'nb_places_reservees' => 2]);
        // une demande en attente ne bloque rien (regle 2)
        Reservation::factory()->create(['id_trajet' => $trajet->id_trajet]);

        $this->assertSame(1, $trajet->fresh()->nb_places_passagers_libres);
    }

    public function test_trajet_annule_avec_son_annulation(): void
    {
        $trajet = Trajet::factory()->annule('Voiture en panne')->create();

        $this->assertSame(Trajet::STATUT_ANNULE, $trajet->fresh()->statut_trajet);
        $this->assertSame('Voiture en panne', $trajet->annulation->motif_annulation);
        $this->assertSame(Annulation::TYPE_TRAJET, $trajet->annulation->type_annulation);
    }

    public function test_un_trajet_n_est_annule_qu_une_fois(): void
    {
        $trajet = Trajet::factory()->annule()->create();

        $this->expectException(QueryException::class);
        Annulation::factory()->create(['id_trajet' => $trajet->id_trajet]);
    }

    public function test_une_annulation_vise_un_trajet_ou_une_reservation_pas_les_deux(): void
    {
        $reservation = Reservation::factory()->create();

        $this->expectException(LogicException::class);
        Annulation::create([
            'type_annulation' => Annulation::TYPE_TRAJET,
            'id_trajet' => $reservation->id_trajet,
            'id_reservation' => $reservation->id_reservation,
        ]);
    }

    public function test_supprimer_un_trajet_supprime_ses_points_reservations_et_annulation(): void
    {
        $trajet = Trajet::factory()->annule()->create();
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet]);
        Reservation::factory()->create(['id_trajet' => $trajet->id_trajet]);

        $trajet->delete();

        $this->assertSame(0, PointRendezVous::count());
        $this->assertSame(0, Reservation::count());
        $this->assertSame(0, Annulation::count());
    }

    public function test_le_seeder_de_demo(): void
    {
        $this->seed(DatabaseSeeder::class);
        // une 2e fois pour verifier qu'il ne cree pas de doublons
        $this->seed(DatabaseSeeder::class);

        $this->assertSame(4, Trajet::count());
        $this->assertSame(2, Voiture::count());

        $test = Utilisateur::where('email_universitaire', 'test@etud.univ-pau.fr')->sole();
        $principal = $test->trajets()->where('statut_trajet', Trajet::STATUT_PUBLIE)->sole();
        // 3 places, Sophie et Hugo acceptes, Sarah en attente -> 1 place libre
        $this->assertSame(1, $principal->nb_places_passagers_libres);
        $this->assertSame(2, $principal->reservations()->where('statut_reservation', Reservation::STATUT_ACCEPTEE)->count());
        $this->assertSame(1, $principal->pointsRendezVous()->count());
        $this->assertSame(1, $test->trajets()->where('statut_trajet', Trajet::STATUT_ANNULE)->count());
        $this->assertSame(1, Trajet::where('statut_trajet', Trajet::STATUT_TERMINE)->count());
    }

    public function test_le_mode_dev_reprend_le_compte_du_seeder(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->postJson('/api/v1/dev/login')->assertOk();

        // pas de deuxieme compte de test : le jeton donne acces aux trajets de demo
        $this->assertSame(1, Utilisateur::where('email_universitaire', 'test@etud.univ-pau.fr')->count());
    }
}
