<?php

namespace App\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Criteres de recherche de trajets (GET /api/v1/trajets, scenario 3.5.14, regles de gestion 2.4).
 *
 * Depart et arrivee : une ville ou un campus (au moins l'un des deux). Date obligatoire, jamais passee (A2).
 * Heure facultative, celle du cours du passager :
 * - heure : depuis un campus, heure de depart minimale ce jour-la (fin du cours) ;
 * - heure_arrivee : vers un campus, le trajet doit arriver dans l'heure qui precede (debut du cours).
 * Places facultatives : 1 par defaut.
 */
class RechercherTrajetsRequest extends FormRequest
{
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
            'heure_arrivee' => ['sometimes', 'nullable', 'date_format:H:i', 'prohibits:heure'],
            'places' => ['sometimes', 'nullable', 'integer', 'min:1'],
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
            'heure_arrivee.date_format' => 'L\'heure doit être au format HH:MM.',
            'heure_arrivee.prohibits' => 'Choisissez une heure de départ ou une heure d\'arrivée, pas les deux.',
            'places.integer' => 'Le nombre de places doit être un nombre entier.',
            'places.min' => 'Il faut au moins une place.',
        ];
    }

    /**
     * Debut de la recherche : la date a l'heure demandee (minuit sinon), jamais avant maintenant.
     * La date et l'heure sont celles du membre (heure de Paris), converties en UTC comme la base.
     */
    public function debut(): CarbonImmutable
    {
        $heure = $this->filled('heure') ? (string) $this->input('heure') : '00:00';
        $debut = $this->instant($heure);
        $maintenant = CarbonImmutable::now();

        return $debut !== null && $debut->greaterThan($maintenant) ? $debut : $maintenant;
    }

    /**
     * Fin de la journee demandee, a minuit heure de Paris (en UTC).
     */
    public function finJournee(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->input('date'), $this->fuseau())->endOfDay()->utc();
    }

    /**
     * Date demandee a l'heure HH:MM du membre, convertie en UTC.
     */
    private function instant(string $heure): ?CarbonImmutable
    {
        $instant = CarbonImmutable::createFromFormat('Y-m-d H:i', (string) $this->input('date').' '.$heure, $this->fuseau());

        return $instant instanceof CarbonImmutable ? $instant->utc() : null;
    }

    private function fuseau(): string
    {
        return (string) config('app.fuseau_membres');
    }

    /**
     * Heure d'arrivee voulue (debut du cours), ou null si le passager cherche par heure de depart.
     */
    public function arriveeVoulue(): ?CarbonImmutable
    {
        if (! $this->filled('heure_arrivee')) {
            return null;
        }

        return $this->instant((string) $this->input('heure_arrivee'));
    }

    public function places(): int
    {
        return $this->filled('places') ? (int) $this->input('places') : 1;
    }
}
