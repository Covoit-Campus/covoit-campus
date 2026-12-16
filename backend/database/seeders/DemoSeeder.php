<?php

namespace Database\Seeders;

use App\Http\Controllers\Api\DevController;
use App\Models\Annulation;
use App\Models\Campus;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Universite;
use App\Models\Utilisateur;
use App\Models\Voiture;
use Illuminate\Database\Seeder;

/**
 * Donnees de demo du Sprint 2 (local seulement) : quelques trajets, deux passagers acceptes.
 *
 * Le compte du mode dev (test@etud.univ-pau.fr) est conducteur du trajet principal,
 * pour tester Mes trajets, le detail, l'itinéraire et les passagers sans passer par Keycloak.
 * Les noms reprennent ceux des maquettes Figma.
 */
class DemoSeeder extends Seeder
{
    public function run(): void
    {
        $uppa = Universite::where('nom_univ', "Université de Pau et des Pays de l'Adour")->firstOrFail();
        $montaury = Campus::where('nom_campus', 'Montaury')->firstOrFail();
        $nive = Campus::where('nom_campus', 'Nive')->firstOrFail();

        $test = $this->membre($uppa, DevController::EMAIL_TEST, 'Utilisateur', 'TEST', 'dev-utilisateur-test');

        // deja rempli : on ne recree pas les trajets a chaque db:seed
        if ($test->trajets()->exists()) {
            return;
        }

        $lucas = $this->membre($uppa, 'lucas.martin@etud.univ-pau.fr', 'Lucas', 'MARTIN', 'demo-lucas');
        $sophie = $this->membre($uppa, 'sophie.guerin@etud.univ-pau.fr', 'Sophie', 'GUERIN', 'demo-sophie');
        $hugo = $this->membre($uppa, 'hugo.bernard@etud.univ-pau.fr', 'Hugo', 'BERNARD', 'demo-hugo');
        $sarah = $this->membre($uppa, 'sarah.legrand@etud.univ-pau.fr', 'Sarah', 'LEGRAND', 'demo-sarah');

        $voitureTest = Voiture::updateOrCreate(['plaque_immatriculation' => 'AB-123-CD'], [
            'marque' => 'Peugeot', 'modele' => '208', 'annee' => 2019, 'couleur' => 'Blanche',
            'nb_places' => 5, 'vignette_critair' => 1, 'id_conducteur' => $test->id_utilisateur,
        ]);
        $voitureLucas = Voiture::updateOrCreate(['plaque_immatriculation' => 'EF-456-GH'], [
            'marque' => 'Renault', 'modele' => 'Clio', 'annee' => 2017, 'couleur' => 'Grise',
            'nb_places' => 5, 'vignette_critair' => 2, 'id_conducteur' => $lucas->id_utilisateur,
        ]);

        // 1. trajet principal des maquettes : Bidart -> Montaury demain, un arret, 2 places prises sur 3
        $demain = now()->addDay()->setTime(8, 15);
        $principal = Trajet::create([
            'adresse_depart' => 'Place de la Mairie, 64210 Bidart', 'ville_depart' => 'Bidart',
            'latitude_depart' => 43.43590000, 'longitude_depart' => -1.59130000,
            'adresse_arrivee' => $montaury->adresse_campus, 'ville_arrivee' => 'Anglet',
            'latitude_arrivee' => $montaury->latitude_campus, 'longitude_arrivee' => $montaury->longitude_campus,
            'date_heure_depart' => $demain, 'date_heure_arrivee' => $demain->copy()->addMinutes(20),
            'nb_places_passagers_proposees' => 3, 'nb_places_passagers_libres' => 3,
            'distance_km' => 14.00, 'duree_estimee_minutes' => 20, 'nb_arrets' => 1,
            'id_conducteur' => $test->id_utilisateur, 'plaque_immatriculation' => $voitureTest->plaque_immatriculation,
            'id_campus_arrivee' => $montaury->id_campus,
        ]);
        $negresse = $principal->pointsRendezVous()->create([
            'adresse_point' => 'Rond-point de la Négresse, 64200 Biarritz',
            'latitude_point' => 43.46470000, 'longitude_point' => -1.54640000,
            'ordre_passage' => 1, 'heure_passage' => $demain->copy()->addMinutes(7),
        ]);
        $this->reserver($principal, $sophie, Reservation::STATUT_ACCEPTEE, $negresse->id_point_rdv);
        $this->reserver($principal, $hugo, Reservation::STATUT_ACCEPTEE);
        // demande en attente : ne retire pas de place (regle 2)
        $this->reserver($principal, $sarah, Reservation::STATUT_EN_ATTENTE, null, 'Je serai devant la mairie.');

        // 2. trajet de Lucas a venir, sans passager (pour la recherche)
        $apresDemain = now()->addDays(2)->setTime(17, 30);
        Trajet::create([
            'adresse_depart' => 'Place des Cinq Cantons, 64600 Anglet', 'ville_depart' => 'Anglet',
            'latitude_depart' => 43.49200000, 'longitude_depart' => -1.51500000,
            'adresse_arrivee' => $nive->adresse_campus, 'ville_arrivee' => 'Bayonne',
            'latitude_arrivee' => $nive->latitude_campus, 'longitude_arrivee' => $nive->longitude_campus,
            'date_heure_depart' => $apresDemain, 'date_heure_arrivee' => $apresDemain->copy()->addMinutes(15),
            'nb_places_passagers_proposees' => 2, 'nb_places_passagers_libres' => 2,
            'distance_km' => 5.20, 'duree_estimee_minutes' => 15,
            'id_conducteur' => $lucas->id_utilisateur, 'plaque_immatriculation' => $voitureLucas->plaque_immatriculation,
            'id_campus_arrivee' => $nive->id_campus,
        ]);

        // 3. trajet de Lucas deja fait (statut termine)
        $passe = now()->subDays(2)->setTime(8, 0);
        $termine = Trajet::create([
            'adresse_depart' => 'Avenue de Verdun, 64200 Biarritz', 'ville_depart' => 'Biarritz',
            'latitude_depart' => 43.48320000, 'longitude_depart' => -1.55860000,
            'adresse_arrivee' => $montaury->adresse_campus, 'ville_arrivee' => 'Anglet',
            'latitude_arrivee' => $montaury->latitude_campus, 'longitude_arrivee' => $montaury->longitude_campus,
            'date_heure_depart' => $passe, 'date_heure_arrivee' => $passe->copy()->addMinutes(15),
            'nb_places_passagers_proposees' => 3, 'nb_places_passagers_libres' => 3,
            'distance_km' => 6.80, 'duree_estimee_minutes' => 15, 'statut_trajet' => Trajet::STATUT_TERMINE,
            'id_conducteur' => $lucas->id_utilisateur, 'plaque_immatriculation' => $voitureLucas->plaque_immatriculation,
            'id_campus_arrivee' => $montaury->id_campus,
        ]);
        $this->reserver($termine, $sarah, Reservation::STATUT_ACCEPTEE);

        // 4. trajet du compte de test annule (pour le statut « Annulé » de Mes trajets)
        $semaine = now()->addWeek()->setTime(8, 15);
        $annule = Trajet::create([
            'adresse_depart' => 'Place de la Mairie, 64210 Bidart', 'ville_depart' => 'Bidart',
            'latitude_depart' => 43.43590000, 'longitude_depart' => -1.59130000,
            'adresse_arrivee' => $nive->adresse_campus, 'ville_arrivee' => 'Bayonne',
            'latitude_arrivee' => $nive->latitude_campus, 'longitude_arrivee' => $nive->longitude_campus,
            'date_heure_depart' => $semaine, 'date_heure_arrivee' => $semaine->copy()->addMinutes(25),
            'nb_places_passagers_proposees' => 3, 'nb_places_passagers_libres' => 3,
            'distance_km' => 12.50, 'duree_estimee_minutes' => 25, 'statut_trajet' => Trajet::STATUT_ANNULE,
            'id_conducteur' => $test->id_utilisateur, 'plaque_immatriculation' => $voitureTest->plaque_immatriculation,
            'id_campus_arrivee' => $nive->id_campus,
        ]);
        Annulation::create([
            'type_annulation' => Annulation::TYPE_TRAJET,
            'id_trajet' => $annule->id_trajet,
            'motif_annulation' => 'Voiture plus en état',
        ]);
    }

    private function membre(Universite $universite, string $email, string $prenom, string $nom, string $sub): Utilisateur
    {
        return Utilisateur::firstOrCreate(['email_universitaire' => $email], [
            'identifiant_keycloak' => $sub,
            'type_membre' => Utilisateur::TYPE_ETUDIANT,
            'role_utilisateur' => Utilisateur::ROLE_MEMBRE,
            'statut_compte' => Utilisateur::STATUT_ACTIF,
            'prenom' => $prenom,
            'nom' => $nom,
            'id_universite' => $universite->id_universite,
        ]);
    }

    /**
     * Cree une reservation ; si elle est acceptee, ses places sont retirees du trajet.
     */
    private function reserver(Trajet $trajet, Utilisateur $passager, string $statut, ?int $idPoint = null, ?string $message = null): void
    {
        $trajet->reservations()->create([
            'nb_places_reservees' => 1,
            'statut_reservation' => $statut,
            'message_passager' => $message,
            'date_reponse' => $statut === Reservation::STATUT_EN_ATTENTE ? null : now(),
            'id_passager' => $passager->id_utilisateur,
            'id_point_rdv' => $idPoint,
        ]);

        if ($statut === Reservation::STATUT_ACCEPTEE) {
            $trajet->decrement('nb_places_passagers_libres');
        }
    }
}
