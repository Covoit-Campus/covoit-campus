<?php

namespace App\Http\Requests;

use App\Models\Trajet;
use App\Services\AnnulationTrajet;
use Illuminate\Foundation\Http\FormRequest;

/**
 * Motif envoye par l'appli pour annuler un trajet (POST /api/v1/trajets/{id}/annulation, scenario 3.5.11).
 */
class AnnulerTrajetRequest extends FormRequest
{
    /**
     * 403 pour un autre membre que le conducteur, puis 409 si le trajet ne peut plus etre annule.
     */
    public function authorize(): bool
    {
        if ($this->user()?->can('annuler', $this->trajet()) !== true) {
            return false;
        }
        AnnulationTrajet::verifierAnnulable($this->trajet());

        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'motif' => ['required', 'string', 'max:500'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'motif.required' => "Indiquez la raison de l'annulation.",
            'motif.string' => 'Raison invalide.',
            'motif.max' => 'La raison ne doit pas dépasser 500 caractères.',
        ];
    }

    /**
     * Le trajet de l'adresse, deja charge par laravel (404 s'il n'existe pas).
     */
    private function trajet(): Trajet
    {
        /** @var Trajet $trajet */
        $trajet = $this->route('trajet');

        return $trajet;
    }
}
