<?php

namespace App\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Criteres de recherche de trajets (GET /api/v1/trajets, scenario 3.5.14, regles de gestion 2.4).
 *
 * Depart et arrivee : une ville ou un campus (au moins l'un des deux). Date obligatoire, jamais passee (A2).
 * Heure facultative : heure de depart minimale ce jour-la. Places facultatives : 1 par defaut.
 */
class RechercherTrajetsRequest extends FormRequest
{
    const PLACES_MAX = 8;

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
            'ville_depart' => ['required_without:id_campus_depart', 'nullable', 'string', 'max:100'],
            'id_campus_depart' => ['required_without:ville_depart', 'nullable', 'integer', 'exists:campus,id_campus'],
            'ville_arrivee' => ['required_without:id_campus_arrivee', 'nullable', 'string', 'max:100'],
            'id_campus_arrivee' => ['required_without:ville_arrivee', 'nullable', 'integer', 'exists:campus,id_campus'],
            'date' => ['required', 'date_format:Y-m-d', 'after_or_equal:today'],
            'heure' => ['sometimes', 'nullable', 'date_format:H:i'],
            'places' => ['sometimes', 'nullable', 'integer', 'min:1', 'max:'.self::PLACES_MAX],
            'page' => ['sometimes', 'integer', 'min:1'],
        ];
    }

    /**
     * Messages affiches par l'appli sous chaque champ (A2).
     *
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'ville_depart.required_without' => 'Indiquez une ville ou un campus de départ.',
            'id_campus_depart.required_without' => 'Indiquez une ville ou un campus de départ.',
            'ville_arrivee.required_without' => 'Indiquez une ville ou un campus d\'arrivée.',
            'id_campus_arrivee.required_without' => 'Indiquez une ville ou un campus d\'arrivée.',
            'id_campus_depart.exists' => 'Ce campus n\'existe pas.',
            'id_campus_arrivee.exists' => 'Ce campus n\'existe pas.',
            'date.required' => 'La date est obligatoire.',
            'date.date_format' => 'La date doit être au format AAAA-MM-JJ.',
            'date.after_or_equal' => 'La date ne peut pas être passée.',
            'heure.date_format' => 'L\'heure doit être au format HH:MM.',
            'places.integer' => 'Le nombre de places doit être compris entre 1 et '.self::PLACES_MAX.'.',
            'places.min' => 'Le nombre de places doit être compris entre 1 et '.self::PLACES_MAX.'.',
            'places.max' => 'Le nombre de places doit être compris entre 1 et '.self::PLACES_MAX.'.',
        ];
    }

    /**
     * Debut de la recherche : la date a l'heure demandee (minuit sinon), jamais avant maintenant.
     */
    public function debut(): CarbonImmutable
    {
        $heure = $this->filled('heure') ? (string) $this->input('heure') : '00:00';
        $debut = CarbonImmutable::createFromFormat('Y-m-d H:i', (string) $this->input('date').' '.$heure, (string) config('app.timezone'));
        $maintenant = CarbonImmutable::now();

        return $debut instanceof CarbonImmutable && $debut->greaterThan($maintenant) ? $debut : $maintenant;
    }

    public function places(): int
    {
        return $this->filled('places') ? (int) $this->input('places') : 1;
    }
}
