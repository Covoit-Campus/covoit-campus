<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Donnees envoyees par l'appli pour modifier le profil (PATCH /api/v1/me, scenario 3.5.5).
 *
 * Seuls genre, telephone, description et photo sont modifiables.
 * Nom, prenom, e-mail et universite viennent de Keycloak : on les refuse avec un message clair (A3).
 * Tout autre champ (role, statut...) est ignore, le controleur ne lit que validated().
 */
class ModifierProfilRequest extends FormRequest
{
    const GENRES = ['Femme', 'Homme', 'Autre'];

    const DESCRIPTION_MAX = 500;

    // en kilo-octets, comme la regle "max" de laravel pour les fichiers
    const PHOTO_MAX_KO = 5120;

    // 06 12 34 56 78, 0612345678, 06.12.34.56.78, +33 6 12 34 56 78...
    const FORMAT_TELEPHONE = '/^(?:0|\+33 ?)[1-9](?:[ .-]?\d{2}){4}$/';

    const MESSAGE_KEYCLOAK = 'Cette information est gérée par Keycloak, elle ne peut pas être modifiée ici.';

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'genre' => ['sometimes', 'nullable', Rule::in(self::GENRES)],
            'telephone' => ['sometimes', 'nullable', 'string', 'regex:'.self::FORMAT_TELEPHONE],
            'description' => ['sometimes', 'nullable', 'string', 'max:'.self::DESCRIPTION_MAX],
            'photo' => ['sometimes', 'image', 'mimes:jpeg,png,webp', 'max:'.self::PHOTO_MAX_KO],

            // infos issues de l'inscription keycloak (A3)
            'nom' => ['prohibited'],
            'prenom' => ['prohibited'],
            'email_universitaire' => ['prohibited'],
            'id_universite' => ['prohibited'],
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
            'genre.in' => 'Le genre doit être Femme, Homme ou Autre.',
            'telephone.string' => 'Le numéro de téléphone doit être un numéro français (ex : 06 12 34 56 78).',
            'telephone.regex' => 'Le numéro de téléphone doit être un numéro français (ex : 06 12 34 56 78).',
            'description.string' => 'La description doit être un texte.',
            'description.max' => 'La description ne doit pas dépasser '.self::DESCRIPTION_MAX.' caractères.',
            'photo.image' => 'La photo doit être une image JPEG, PNG ou WebP.',
            'photo.mimes' => 'La photo doit être une image JPEG, PNG ou WebP.',
            'photo.max' => 'La photo ne doit pas dépasser 5 Mo.',
            'photo.uploaded' => "La photo n'a pas pu être envoyée, réessayez.",
            '*.prohibited' => self::MESSAGE_KEYCLOAK,
        ];
    }

    /**
     * Telephone remis au format 06 12 34 56 78 avant l'enregistrement,
     * pour que tous les numeros s'affichent pareil dans l'appli.
     */
    public static function normaliserTelephone(?string $telephone): ?string
    {
        if ($telephone === null) {
            return null;
        }

        $chiffres = preg_replace('/\D/', '', $telephone) ?? '';
        if (str_starts_with($chiffres, '33')) {
            $chiffres = '0'.substr($chiffres, 2);
        }

        return implode(' ', str_split($chiffres, 2));
    }
}
