<?php

namespace App\Policies;

use App\Models\Utilisateur;
use App\Models\Voiture;

/**
 * Qui a le droit de faire quoi sur une voiture.
 *
 * Laravel la trouve tout seul (App\Models\Voiture -> App\Policies\VoiturePolicy).
 * Le compte actif est deja verifie par le middleware compte.actif avant d'arriver ici.
 */
class VoiturePolicy
{
    /**
     * Tout membre connecte peut voir la fiche d'une voiture
     * (la sienne, ou celle du conducteur d'un trajet au Sprint 2).
     */
    public function view(Utilisateur $utilisateur, Voiture $voiture): bool
    {
        return true;
    }

    /**
     * Seul le proprietaire peut modifier sa voiture (route prevue en V2).
     */
    public function update(Utilisateur $utilisateur, Voiture $voiture): bool
    {
        return $this->estProprietaire($utilisateur, $voiture);
    }

    /**
     * Seul le proprietaire peut supprimer sa voiture (route prevue en V2).
     */
    public function delete(Utilisateur $utilisateur, Voiture $voiture): bool
    {
        return $this->estProprietaire($utilisateur, $voiture);
    }

    private function estProprietaire(Utilisateur $utilisateur, Voiture $voiture): bool
    {
        // cast en int : selon le pilote sql la colonne peut revenir en texte
        return (int) $voiture->id_conducteur === (int) $utilisateur->id_utilisateur;
    }
}
