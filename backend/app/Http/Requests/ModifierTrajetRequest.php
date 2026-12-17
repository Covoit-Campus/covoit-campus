<?php

namespace App\Http\Requests;

use App\Models\Trajet;
use App\Services\ModificationTrajet;
use Closure;

/**
 * Donnees envoyees par l'appli pour modifier un trajet (PATCH /api/v1/trajets/{id}, scenario 3.5.10).
 *
 * Memes regles que la publication, mais tous les champs sont facultatifs : un champ absent garde
 * sa valeur actuelle. Un lieu se change en entier (adresse, ville, coordonnees) : sinon l'adresse
 * affichee ne correspondrait plus au point sur la carte.
 */
class ModifierTrajetRequest extends PublierTrajetRequest
{
    const CHAMPS_LIEU = ['adresse', 'ville', 'latitude', 'longitude', 'id_campus'];

    /**
     * 403 pour un autre membre, puis 409 si le trajet n'est plus modifiable (A4) : inutile de
     * signaler des erreurs de saisie sur un trajet annule.
     */
    public function authorize(): bool
    {
        if ($this->user()?->can('update', $this->trajet()) !== true) {
            return false;
        }
        ModificationTrajet::verifierModifiable($this->trajet());

        return true;
    }

    /**
     * Complete la requete avec les valeurs actuelles du trajet : les regles de la publication
     * s'appliquent alors au trajet tel qu'il sera enregistre (ex : nouvelle voiture trop petite
     * pour le nombre de places deja propose).
     */
    protected function prepareForValidation(): void
    {
        parent::prepareForValidation();
        $trajet = $this->trajet();

        $actuel = [
            'date_heure_depart' => $trajet->date_heure_depart->toIso8601String(),
            'plaque_immatriculation' => $trajet->plaque_immatriculation,
            'nb_places_passagers_proposees' => $trajet->nb_places_passagers_proposees,
        ];
        foreach (['depart', 'arrivee'] as $sens) {
            $champs = array_map(fn (string $champ) => "{$champ}_{$sens}", self::CHAMPS_LIEU);
            // un seul champ du lieu envoye : les autres sont attendus aussi (null -> 422),
            // sauf le campus, retire si le nouveau lieu n'en est pas un
            $lieuEnvoye = $this->hasAny($champs);
            foreach ($champs as $champ) {
                $actuel[$champ] = $lieuEnvoye ? null : $trajet->getAttribute($champ);
            }
        }

        $this->mergeIfMissing($actuel);
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $regles = [];
        foreach (parent::rules() as $champ => $regle) {
            $regles[$champ] = str_contains($champ, '*') ? $regle : array_values(array_unique(['sometimes', ...$regle], SORT_REGULAR));
        }

        // renvoyer l'identifiant d'un point existant le garde, avec les passagers qui y montent
        $regles['points_rendez_vous.*.id_point_rdv'] = ['nullable', 'integer', 'distinct', $this->pointDuTrajet()];

        return $regles;
    }

    private function pointDuTrajet(): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec): void {
            if (! $this->trajet()->pointsRendezVous()->whereKey($valeur)->exists()) {
                $echec("Ce point de rendez-vous n'appartient pas au trajet.");
            }
        };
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

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return array_merge(parent::messages(), [
            'points_rendez_vous.*.id_point_rdv.integer' => 'Point de rendez-vous invalide.',
            'points_rendez_vous.*.id_point_rdv.distinct' => 'Le même point de rendez-vous est envoyé deux fois.',
        ]);
    }
}
