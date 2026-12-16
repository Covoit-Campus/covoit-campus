<?php

namespace Tests\Feature;

use App\Models\Campus;
use App\Models\PointRendezVous;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class TrajetDetailTest extends TestCase
{
    use RefreshDatabase;

    private function connecter(Utilisateur $utilisateur): void
    {
        Sanctum::actingAs($utilisateur);
    }

    public function test_le_conducteur_voit_son_trajet_complet(): void
    {
        $campus = Campus::factory()->create(['nom_campus' => 'Montaury']);
        $trajet = Trajet::factory()->create(['id_campus_arrivee' => $campus->id_campus, 'nb_arrets' => 2]);
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 2, 'adresse_point' => 'Gare de Biarritz']);
        PointRendezVous::factory()->create(['id_trajet' => $trajet->id_trajet, 'ordre_passage' => 1, 'adresse_point' => 'Rond-point de la Négresse']);
        $this->connecter($trajet->conducteur);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertOk()
            ->assertJsonPath('data.id_trajet', $trajet->id_trajet)
            ->assertJsonPath('data.statut_trajet', Trajet::STATUT_PUBLIE)
            ->assertJsonPath('data.depart.ville', 'Bidart')
            ->assertJsonPath('data.arrivee.campus', 'Montaury')
            ->assertJsonPath('data.nb_places_passagers_libres', 3)
            ->assertJsonPath('data.distance_km', 14)
            // les points arrivent dans l'ordre de passage, pas dans l'ordre de creation
            ->assertJsonPath('data.points_rendez_vous.0.adresse', 'Rond-point de la Négresse')
            ->assertJsonPath('data.points_rendez_vous.1.ordre_passage', 2)
            ->assertJsonPath('data.conducteur.prenom', $trajet->conducteur->prenom)
            ->assertJsonPath('data.voiture.plaque_immatriculation', $trajet->plaque_immatriculation)
            ->assertJsonPath('data.voiture.marque', $trajet->voiture->marque)
            ->assertJsonPath('data.est_conducteur', true)
            ->assertJsonStructure(['data' => [
                'date_heure_depart', 'date_heure_arrivee', 'duree_estimee_minutes', 'nb_places_passagers_proposees',
                'depart' => ['adresse', 'latitude', 'longitude'],
                'conducteur' => ['id_utilisateur', 'nom', 'photo_url'],
                'voiture' => ['modele', 'couleur', 'nb_places', 'vignette_critair', 'photo_url_voiture'],
            ]]);
    }

    public function test_un_autre_membre_voit_le_trajet_sans_actions_ni_plaque(): void
    {
        $trajet = Trajet::factory()->create();
        $this->connecter(Utilisateur::factory()->create());

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertOk()
            ->assertJsonPath('data.est_conducteur', false)
            ->assertJsonPath('data.voiture.marque', $trajet->voiture->marque)
            ->assertJsonMissingPath('data.voiture.plaque_immatriculation')
            // rien sur les autres passagers ni le compte du conducteur
            ->assertJsonMissingPath('data.reservations')
            ->assertJsonMissingPath('data.conducteur.email_universitaire');
    }

    public function test_un_passager_accepte_voit_la_plaque(): void
    {
        $trajet = Trajet::factory()->create();
        $reservation = Reservation::factory()->acceptee()->create(['id_trajet' => $trajet->id_trajet]);
        $this->connecter($reservation->passager);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertOk()
            ->assertJsonPath('data.est_conducteur', false)
            ->assertJsonPath('data.voiture.plaque_immatriculation', $trajet->plaque_immatriculation);
    }

    public function test_une_demande_en_attente_ne_donne_pas_la_plaque(): void
    {
        $trajet = Trajet::factory()->create();
        $reservation = Reservation::factory()->create(['id_trajet' => $trajet->id_trajet]);
        $this->connecter($reservation->passager);

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertOk()
            ->assertJsonMissingPath('data.voiture.plaque_immatriculation');
    }

    public function test_un_trajet_annule_est_renvoye_avec_son_statut(): void
    {
        $trajet = Trajet::factory()->annule()->create();
        $this->connecter(Utilisateur::factory()->create());

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertOk()
            ->assertJsonPath('data.statut_trajet', Trajet::STATUT_ANNULE);
    }

    public function test_l_administrateur_de_l_application_peut_consulter(): void
    {
        $trajet = Trajet::factory()->create();
        $this->connecter(Utilisateur::factory()->create(['role_utilisateur' => Utilisateur::ROLE_ADMIN_APP]));

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")->assertOk();
    }

    public function test_trajet_inconnu_renvoie_404(): void
    {
        $this->connecter(Utilisateur::factory()->create());

        $this->getJson('/api/v1/trajets/9999')
            ->assertNotFound()
            ->assertJsonPath('message', 'Ressource introuvable.');
    }

    public function test_sans_jeton_renvoie_401(): void
    {
        $trajet = Trajet::factory()->create();

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")
            ->assertUnauthorized()
            ->assertJsonPath('message', 'Vous devez être connecté.');
    }

    public function test_compte_suspendu_renvoie_403(): void
    {
        $trajet = Trajet::factory()->create();
        $this->connecter(Utilisateur::factory()->create(['statut_compte' => Utilisateur::STATUT_SUSPENDU]));

        $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")->assertForbidden();
    }

    public function test_pas_de_requetes_en_plus_quand_il_y_a_plus_de_points(): void
    {
        $avecUnPoint = Trajet::factory()->create();
        PointRendezVous::factory()->create(['id_trajet' => $avecUnPoint->id_trajet]);
        $avecTroisPoints = Trajet::factory()->create();
        foreach ([1, 2, 3] as $ordre) {
            PointRendezVous::factory()->create(['id_trajet' => $avecTroisPoints->id_trajet, 'ordre_passage' => $ordre]);
        }
        $this->connecter(Utilisateur::factory()->create());

        $nbRequetes = function (Trajet $trajet): int {
            DB::flushQueryLog();
            DB::enableQueryLog();
            $this->getJson("/api/v1/trajets/{$trajet->id_trajet}")->assertOk();

            return count(DB::getQueryLog());
        };

        // chargement groupe : le nombre de requetes ne depend pas du nombre de points (pas de N+1)
        $this->assertSame($nbRequetes($avecUnPoint), $nbRequetes($avecTroisPoints));
    }
}
