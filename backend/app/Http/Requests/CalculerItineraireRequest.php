<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Depart, arrivee et points de rendez-vous envoyes par l'appli pour l'apercu d'un itineraire (TS22).
 * Memes noms que les colonnes des tables trajet et point_rendez_vous.
 */
class CalculerItineraireRequest extends FormRequest
{
    // nombre maximum de points de rendez-vous entre le depart et l'arrivee
    const POINTS_MAX = 5;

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
            'latitude_depart' => ['required', 'numeric', 'between:-90,90'],
            'longitude_depart' => ['required', 'numeric', 'between:-180,180'],
            'latitude_arrivee' => ['required', 'numeric', 'between:-90,90'],
            'longitude_arrivee' => ['required', 'numeric', 'between:-180,180'],
            'points_rendez_vous' => ['sometimes', 'array', 'max:'.self::POINTS_MAX],
            'points_rendez_vous.*.latitude_point' => ['required', 'numeric', 'between:-90,90'],
            'points_rendez_vous.*.longitude_point' => ['required', 'numeric', 'between:-180,180'],
            'date_heure_depart' => ['sometimes', 'nullable', 'date'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'required' => 'Ce champ est obligatoire.',
            'numeric' => 'La coordonnée doit être un nombre.',
            'between' => 'La coordonnée est hors limites.',
            'points_rendez_vous.array' => 'Les points de rendez-vous doivent être une liste.',
            'points_rendez_vous.max' => 'Un trajet compte au maximum '.self::POINTS_MAX.' points de rendez-vous.',
            'date_heure_depart.date' => 'La date de départ est invalide.',
        ];
    }

    /**
     * @return array{latitude: float, longitude: float}
     */
    public function depart(): array
    {
        return [
            'latitude' => (float) $this->input('latitude_depart'),
            'longitude' => (float) $this->input('longitude_depart'),
        ];
    }

    /**
     * @return array{latitude: float, longitude: float}
     */
    public function arrivee(): array
    {
        return [
            'latitude' => (float) $this->input('latitude_arrivee'),
            'longitude' => (float) $this->input('longitude_arrivee'),
        ];
    }

    /**
     * Points de rendez-vous dans l'ordre de passage (ordre de la liste envoyee).
     *
     * @return list<array{latitude: float, longitude: float}>
     */
    public function pointsRendezVous(): array
    {
        $points = [];
        foreach ((array) $this->input('points_rendez_vous', []) as $point) {
            if (is_array($point)) {
                $points[] = [
                    'latitude' => (float) ($point['latitude_point'] ?? 0),
                    'longitude' => (float) ($point['longitude_point'] ?? 0),
                ];
            }
        }

        return $points;
    }
}
