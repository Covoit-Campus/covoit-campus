<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Donnees envoyees par l'appli pour ajouter un vehicule (POST /api/v1/voitures, scenario 3.5.36).
 *
 * Le conducteur n'est jamais lu dans la requete : le controleur prend toujours le membre connecte.
 * Une plaque deja enregistree n'est pas une erreur de saisie : le controleur repond 409 (A3).
 */
class AjouterVoitureRequest extends FormRequest
{
    // AB-123-CD, le format des plaques francaises depuis 2009
    const FORMAT_PLAQUE = '/^[A-Z]{2}-\d{3}-[A-Z]{2}$/';

    // en kilo-octets, comme pour la photo de profil
    const PHOTO_MAX_KO = 5120;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Plaque remise en majuscules et sans espaces autour avant la verification.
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
            'plaque_immatriculation' => ['required', 'string', 'regex:'.self::FORMAT_PLAQUE],
            'marque' => ['required', 'string', 'max:50'],
            'modele' => ['required', 'string', 'max:100'],
            'couleur' => ['required', 'string', 'max:50'],
            'annee' => ['nullable', 'integer', 'digits:4'],
            'nb_places' => ['required', 'integer', 'min:2'],
            'vignette_critair' => ['required', 'integer', 'between:0,5'],
            'photo' => ['sometimes', 'image', 'mimes:jpeg,png,webp', 'max:'.self::PHOTO_MAX_KO],
        ];
    }

    /**
     * Messages en francais, affiches par l'appli sous chaque champ (A2).
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'plaque_immatriculation.required' => "La plaque d'immatriculation est obligatoire.",
            'plaque_immatriculation.string' => "La plaque d'immatriculation doit être au format AB-123-CD.",
            'plaque_immatriculation.regex' => "La plaque d'immatriculation doit être au format AB-123-CD.",
            'marque.required' => 'La marque est obligatoire.',
            'marque.max' => 'La marque ne doit pas dépasser 50 caractères.',
            'modele.required' => 'Le modèle est obligatoire.',
            'modele.max' => 'Le modèle ne doit pas dépasser 100 caractères.',
            'couleur.required' => 'La couleur est obligatoire.',
            'couleur.max' => 'La couleur ne doit pas dépasser 50 caractères.',
            'annee.integer' => "L'année doit être écrite sur 4 chiffres (ex : 2018).",
            'annee.digits' => "L'année doit être écrite sur 4 chiffres (ex : 2018).",
            'nb_places.required' => 'Le nombre de places est obligatoire.',
            'nb_places.integer' => 'Le nombre de places doit être un nombre entier.',
            'nb_places.min' => 'Le véhicule doit avoir au moins 2 places.',
            'vignette_critair.required' => "La vignette Crit'Air est obligatoire.",
            'vignette_critair.integer' => "La vignette Crit'Air doit être un nombre de 0 à 5.",
            'vignette_critair.between' => "La vignette Crit'Air doit être un nombre de 0 à 5.",
            'photo.image' => 'La photo doit être une image JPEG, PNG ou WebP.',
            'photo.mimes' => 'La photo doit être une image JPEG, PNG ou WebP.',
            'photo.max' => 'La photo ne doit pas dépasser 5 Mo.',
            'photo.uploaded' => "La photo n'a pas pu être envoyée, réessayez.",
            '*.string' => 'Ce champ doit être un texte.',
        ];
    }
}
