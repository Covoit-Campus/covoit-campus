<?php

namespace App\Policies;

use App\Models\Trajet;
use App\Models\Utilisateur;

/**
 * Qui a le droit de faire quoi sur un trajet.
 *
 * Laravel la trouve tout seul (App\Models\Trajet -> App\Policies\TrajetPolicy).
 * Le compte actif est deja verifie par le middleware compte.actif avant d'arriver ici.
 * Utilisation dans un controleur : $this->authorize('annuler', $trajet) -> 403 si refuse.
 */
class TrajetPolicy
{
    /**
     * Tout membre connecte peut voir le detail et l'itineraire d'un trajet (US15, US26).
     */
    public function view(Utilisateur $utilisateur, Trajet $trajet): bool
    {
        return true;
    }

    /**
     * Seul le conducteur modifie son trajet (US10).
     */
    public function update(Utilisateur $utilisateur, Trajet $trajet): bool
    {
        return $trajet->estConducteur($utilisateur);
    }

    /**
     * Seul le conducteur annule son trajet (US11).
     */
    public function annuler(Utilisateur $utilisateur, Trajet $trajet): bool
    {
        return $trajet->estConducteur($utilisateur);
    }

    /**
     * Seul le conducteur voit la liste de ses passagers (US42).
     */
    public function voirPassagers(Utilisateur $utilisateur, Trajet $trajet): bool
    {
        return $trajet->estConducteur($utilisateur);
    }

    /**
     * Le conducteur ne reserve pas sur son propre trajet (US16, A4).
     */
    public function reserver(Utilisateur $utilisateur, Trajet $trajet): bool
    {
        return ! $trajet->estConducteur($utilisateur);
    }
}
