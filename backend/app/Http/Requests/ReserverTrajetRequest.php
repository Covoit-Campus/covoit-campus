<?php

namespace App\Http\Requests;

use App\Models\Trajet;
use App\Services\DemandeReservation;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

/**
 * Donnees envoyees par l'appli pour reserver (POST /api/v1/trajets/{id}/reservations, scenario 3.5.16).
 *
 * Le passager n'est jamais lu dans la requete : c'est toujours le membre connecte.
 * Trop de places demandees n'est pas une erreur de saisie : le service repond 409 (A2).
 */
class ReserverTrajetRequest extends FormRequest
{
    /**
     * 403 pour le conducteur du trajet (A4), puis 409 si le trajet n'est plus reservable :
     * inutile de signaler des erreurs de saisie sur un trajet annule.
     */
    public function authorize(): bool
    {
        if ($this->user()?->can('reserver', $this->trajet()) !== true) {
            return false;
        }
        DemandeReservation::verifierReservable($this->trajet());

        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'nb_places_reservees' => ['required', 'integer', 'min:1'],
            // absent ou null : le passager monte au depart
            'id_point_rdv' => [
                'nullable',
                'integer',
                Rule::exists('point_rendez_vous', 'id_point_rdv')->where('id_trajet', $this->trajet()->id_trajet),
            ],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'nb_places_reservees.required' => 'Indiquez le nombre de places.',
            'nb_places_reservees.integer' => 'Nombre de places invalide.',
            'nb_places_reservees.min' => 'Réservez au moins une place.',
            'id_point_rdv.integer' => 'Point de rendez-vous invalide.',
            'id_point_rdv.exists' => "Ce point de rendez-vous n'appartient pas au trajet.",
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
