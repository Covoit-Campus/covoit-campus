<?php

namespace App\Http\Requests;

use App\Models\Utilisateur;
use App\Models\Voiture;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Donnees envoyees par l'appli pour publier un trajet (POST /api/v1/trajets, scenario 3.5.8).
 *
 * Le conducteur n'est jamais lu dans la requete : le controleur prend toujours le membre connecte.
 * Les adresses et leurs coordonnees viennent des suggestions d'adresses (GET /api/v1/adresses).
 * Un creneau deja pris ou plus de 4 trajets dans la journee ne sont pas des erreurs de saisie :
 * le service repond 409 avec la raison (A5).
 */
class PublierTrajetRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Plaque remise en majuscules, comme a l'ajout du vehicule.
     */
    protected function prepareForValidation(): void
    {
        $plaque = $this->input('plaque_immatriculation');
        if (is_string($plaque)) {
            $this->merge(['plaque_immatriculation' => strtoupper(trim($plaque))]);
        }
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'adresse_depart' => ['required', 'string', 'max:255'],
            'ville_depart' => ['required', 'string', 'max:100'],
            'latitude_depart' => ['required', 'numeric', 'between:-90,90'],
            'longitude_depart' => ['required', 'numeric', 'between:-180,180'],
            'id_campus_depart' => ['nullable', 'integer', 'exists:campus,id_campus'],

            'adresse_arrivee' => ['required', 'string', 'max:255'],
            'ville_arrivee' => ['required', 'string', 'max:100'],
            'latitude_arrivee' => ['required', 'numeric', 'between:-90,90'],
            'longitude_arrivee' => ['required', 'numeric', 'between:-180,180'],
            'id_campus_arrivee' => ['nullable', 'integer', 'exists:campus,id_campus'],

            // A1 : pas de date ni d'heure deja passees
            'date_heure_depart' => ['required', 'date', 'after:now'],

            'plaque_immatriculation' => ['required', 'string', $this->voitureDuConducteur()],
            'nb_places_passagers_proposees' => ['required', 'integer', 'min:1', $this->placesDeLaVoiture()],

            // meme limite que l'apercu de l'itineraire
            'points_rendez_vous' => ['sometimes', 'array', 'max:'.CalculerItineraireRequest::POINTS_MAX],
            'points_rendez_vous.*.adresse_point' => ['required', 'string', 'max:255'],
            'points_rendez_vous.*.latitude_point' => ['required', 'numeric', 'between:-90,90'],
            'points_rendez_vous.*.longitude_point' => ['required', 'numeric', 'between:-180,180'],
        ];
    }

    /**
     * La voiture doit appartenir au membre connecte (CGT V2, figure 6).
     */
    private function voitureDuConducteur(): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec): void {
            if ($this->voiture() === null) {
                $echec('Choisissez un de vos véhicules.');
            }
        };
    }

    /**
     * Pas plus de places que la voiture n'en a, moins celle du conducteur.
     */
    private function placesDeLaVoiture(): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec): void {
            $voiture = $this->voiture();
            if ($voiture !== null && (int) $valeur > $voiture->nb_places - 1) {
                $places = $voiture->nb_places - 1;
                $echec("Votre véhicule permet de proposer au plus {$places} ".($places > 1 ? 'places.' : 'place.'));
            }
        };
    }

    /**
     * La voiture choisie, seulement si elle appartient au membre connecte.
     */
    public function voiture(): ?Voiture
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $this->user();
        $plaque = $this->input('plaque_immatriculation');

        if (! is_string($plaque)) {
            return null;
        }

        return $utilisateur->voitures()->whereKey($plaque)->first();
    }

    /**
     * Messages en francais, affiches par l'appli sous chaque champ (A2).
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'adresse_depart.required' => "L'adresse de départ est obligatoire.",
            'ville_depart.required' => "L'adresse de départ est obligatoire.",
            'latitude_depart.required' => "Choisissez l'adresse de départ dans les suggestions.",
            'longitude_depart.required' => "Choisissez l'adresse de départ dans les suggestions.",
            'adresse_arrivee.required' => "L'adresse d'arrivée est obligatoire.",
            'ville_arrivee.required' => "L'adresse d'arrivée est obligatoire.",
            'latitude_arrivee.required' => "Choisissez l'adresse d'arrivée dans les suggestions.",
            'longitude_arrivee.required' => "Choisissez l'adresse d'arrivée dans les suggestions.",
            '*.numeric' => 'Coordonnées GPS invalides.',
            '*.between' => 'Coordonnées GPS invalides.',
            'id_campus_depart.exists' => "Ce campus n'existe pas.",
            'id_campus_arrivee.exists' => "Ce campus n'existe pas.",
            'date_heure_depart.required' => 'La date et l\'heure de départ sont obligatoires.',
            'date_heure_depart.date' => 'La date de départ est invalide.',
            'date_heure_depart.after' => 'La date et l\'heure de départ sont déjà passées.',
            'plaque_immatriculation.required' => 'Choisissez un de vos véhicules.',
            'nb_places_passagers_proposees.required' => 'Le nombre de places est obligatoire.',
            'nb_places_passagers_proposees.integer' => 'Le nombre de places doit être un nombre entier.',
            'nb_places_passagers_proposees.min' => 'Proposez au moins une place.',
            'points_rendez_vous.array' => 'Les points de rendez-vous sont invalides.',
            'points_rendez_vous.max' => 'Un trajet compte au maximum '.CalculerItineraireRequest::POINTS_MAX.' points de rendez-vous.',
            'points_rendez_vous.*.adresse_point.required' => "L'adresse du point de rendez-vous est obligatoire.",
            'points_rendez_vous.*.latitude_point.required' => 'Choisissez le point de rendez-vous dans les suggestions.',
            'points_rendez_vous.*.longitude_point.required' => 'Choisissez le point de rendez-vous dans les suggestions.',
            '*.string' => 'Ce champ doit être un texte.',
            '*.max' => 'Ce champ est trop long.',
        ];
    }
}
