<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AnnulerTrajetRequest;
use App\Http\Requests\ModifierTrajetRequest;
use App\Http\Requests\PublierTrajetRequest;
use App\Http\Requests\RechercherTrajetsRequest;
use App\Http\Resources\TrajetRechercheResource;
use App\Http\Resources\TrajetResource;
use App\Models\Reservation;
use App\Models\Trajet;
use App\Models\Utilisateur;
use App\Services\AnnulationTrajet;
use App\Services\ModificationTrajet;
use App\Services\PublicationTrajet;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Gate;

class TrajetController extends Controller
{
    const PAR_PAGE = 20;

    // recherche par heure d'arrivee : trajets arrives au plus une heure avant le cours
    const FENETRE_ARRIVEE_MINUTES = 60;

    /**
     * Rechercher des trajets.
     *
     * Route publique (scenario 3.5.14). Depart et arrivee : ville (ville_depart, sans tenir compte des majuscules)
     * ou campus (id_campus_depart), au moins l'un des deux ; les deux ensemble = l'un ou l'autre. Date obligatoire
     * (AAAA-MM-JJ, jamais passee), heure de depart minimale (HH:MM) et nombre de places (1 par defaut) facultatifs.
     *
     * Seulement les trajets publies, a venir, avec assez de places libres, tries par heure de depart,
     * 20 par page (parametre page). Sans jeton : lieux, date, heure et places libres. Avec jeton :
     * en plus id_trajet et le conducteur (identifiant, prenom, photo).
     *
     * @unauthenticated
     *
     * @return AnonymousResourceCollection 200 avec les trajets (liste vide si aucun resultat, A1),
     *                                     422 si un critere manque ou si la date est passee (A2)
     */
    public function index(RechercherTrajetsRequest $request): AnonymousResourceCollection
    {
        $debut = $request->debut();
        $arrivee = $request->arriveeVoulue();

        $requete = Trajet::query()
            ->where('statut_trajet', Trajet::STATUT_PUBLIE)
            // a venir, le jour demande, a partir de l'heure demandee
            ->where('date_heure_depart', '>=', $debut)
            ->where('date_heure_depart', '<=', $request->finJournee())
            ->where('nb_places_passagers_libres', '>=', $request->places())
            ->with(['campusDepart:id_campus,nom_campus', 'campusArrivee:id_campus,nom_campus']);

        self::filtrerLieu($requete, 'depart', $request->input('ville_depart'), $request->input('id_campus_depart'));
        self::filtrerLieu($requete, 'arrivee', $request->input('ville_arrivee'), $request->input('id_campus_arrivee'));

        // vers un campus : arriver dans l'heure avant le debut du cours, le plus proche d'abord
        if ($arrivee !== null) {
            $requete->whereBetween('date_heure_arrivee', [$arrivee->subMinutes(self::FENETRE_ARRIVEE_MINUTES), $arrivee])
                ->orderByDesc('date_heure_arrivee');
        }

        // les infos du conducteur ne sont chargees que pour un membre connecte
        if (TrajetRechercheResource::membreConnecte($request)) {
            $requete->with('conducteur:id_utilisateur,prenom,photo_url');
        }

        $trajets = $requete
            ->orderBy('date_heure_depart')
            ->orderBy('id_trajet')
            ->paginate(self::PAR_PAGE)
            ->withQueryString();

        return TrajetRechercheResource::collection($trajets);
    }

    /**
     * Filtre sur la ville et/ou le campus (de depart ou d'arrivee) : l'un ou l'autre doit correspondre.
     *
     * @param  Builder<Trajet>  $requete
     * @param  'depart'|'arrivee'  $sens
     */
    private static function filtrerLieu(Builder $requete, string $sens, mixed $ville, mixed $idCampus): void
    {
        $ville = is_string($ville) ? mb_strtolower(trim($ville)) : '';
        $idCampus = is_numeric($idCampus) ? (int) $idCampus : null;

        $requete->where(function (Builder $lieu) use ($sens, $ville, $idCampus) {
            if ($idCampus !== null) {
                $lieu->orWhere('id_campus_'.$sens, $idCampus);
            }
            if ($ville !== '') {
                $lieu->orWhereRaw('LOWER(ville_'.$sens.') = ?', [$ville]);
            }
        });
    }

    /**
     * Consulter le detail d'un trajet.
     *
     * Conducteur, dates, depart, arrivee, points de rendez-vous dans l'ordre, places libres, statut et vehicule.
     * Un trajet annule ou termine est quand meme renvoye : l'appli affiche son statut (scenario 3.5.15, A1).
     * Le champ est_conducteur dit a l'appli si elle affiche les actions du conducteur.
     * La plaque n'est donnee qu'au conducteur et aux passagers acceptes, qui doivent reconnaitre la voiture.
     *
     * @return TrajetResource 200 avec le trajet, 401 sans jeton valide, 403 compte suspendu, 404 trajet inconnu
     */
    public function show(Request $request, Trajet $trajet): TrajetResource
    {
        Gate::authorize('view', $trajet);

        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // toutes les relations en une fois : une requete par relation, quel que soit le nombre de points
        $trajet->load([
            'conducteur:id_utilisateur,prenom,nom,photo_url',
            'voiture',
            'pointsRendezVous',
            'campusDepart:id_campus,nom_campus',
            'campusArrivee:id_campus,nom_campus',
        ]);

        $ressource = new TrajetResource($trajet);
        $ressource->plaqueVisible = $trajet->estConducteur($utilisateur)
            || $trajet->reservations()
                ->where('id_passager', $utilisateur->id_utilisateur)
                ->where('statut_reservation', Reservation::STATUT_ACCEPTEE)
                ->exists();

        return $ressource;
    }

    /**
     * Publier un trajet.
     *
     * Le conducteur connecte publie un trajet avec un de ses vehicules (scenario 3.5.8, US08).
     * La distance, la duree, l'heure d'arrivee et l'heure de passage a chaque point de rendez-vous
     * sont calculees par OSRM (TS22). Le conducteur envoye par l'appli est ignore.
     * Le conducteur recoit une notification et un e-mail de confirmation.
     *
     * @return JsonResponse 201 avec le trajet publie, 401 sans jeton valide, 403 compte suspendu,
     *                      409 creneau deja pris ou 4 trajets deja publies ce jour-la (A5),
     *                      422 champ invalide, date passee ou aucune route (A1, A2),
     *                      503 calcul d'itineraire indisponible (E1)
     */
    public function store(PublierTrajetRequest $request, PublicationTrajet $publication): JsonResponse
    {
        /** @var Utilisateur $conducteur */
        $conducteur = $request->user();

        $trajet = $publication->publier($conducteur, $request->validated());

        return $this->detailPourConducteur($trajet)->response()->setStatusCode(201);
    }

    /**
     * Modifier un trajet.
     *
     * Reserve au conducteur du trajet (scenario 3.5.10, US10). Seuls les champs envoyes changent ; un lieu
     * s'envoie en entier (adresse, ville, latitude, longitude, et id_campus si c'en est un).
     * Si un lieu ou un point de rendez-vous change, la distance, la duree et les heures sont recalculees par OSRM.
     *
     * points_rendez_vous remplace toute la liste : renvoyer id_point_rdv pour garder un point existant
     * (et les passagers qui y montent), l'omettre pour en ajouter un. Liste vide : plus aucun point.
     *
     * @param  Trajet  $trajet  identifiant du trajet
     * @return TrajetResource 200 avec le trajet mis a jour, 401 sans jeton valide, 403 si le membre n'est pas
     *                        le conducteur, 404 trajet inconnu, 409 trajet annule, termine ou deja parti (A4),
     *                        creneau deja pris ou 4 trajets deja publies ce jour-la, 422 champ invalide (A2),
     *                        moins de places que deja reservees (A3) ou aucune route, 503 calcul d'itineraire indisponible
     */
    public function update(ModifierTrajetRequest $request, Trajet $trajet, ModificationTrajet $modification): TrajetResource
    {
        return $this->detailPourConducteur($modification->modifier($trajet, $request->validated()));
    }

    /**
     * Annuler son trajet.
     *
     * Le conducteur annule son trajet avec une raison (scenario 3.5.11, US11). Le trajet passe
     * « annule », une ligne est ajoutee dans la table annulation et les reservations en attente ou
     * acceptees passent « annulee ». Le trajet ne sort plus dans la recherche.
     *
     * @param  Trajet  $trajet  identifiant du trajet
     * @return TrajetResource 200 avec le trajet annule (meme format que le detail), 401 sans jeton valide,
     *                        403 pour un autre membre, 404 trajet inconnu, 409 trajet deja annule,
     *                        termine ou deja parti, 422 raison manquante
     */
    public function annuler(AnnulerTrajetRequest $request, Trajet $trajet, AnnulationTrajet $annulation): TrajetResource
    {
        return $this->detailPourConducteur($annulation->annuler($trajet, (string) $request->validated('motif')));
    }

    /**
     * Meme reponse que le detail (TS33) : le conducteur voit sa plaque.
     */
    private function detailPourConducteur(Trajet $trajet): TrajetResource
    {
        $trajet->load([
            'conducteur:id_utilisateur,prenom,nom,photo_url',
            'voiture',
            'pointsRendezVous',
            'campusDepart:id_campus,nom_campus',
            'campusArrivee:id_campus,nom_campus',
        ]);
        $ressource = new TrajetResource($trajet);
        $ressource->plaqueVisible = true;

        return $ressource;
    }
}
