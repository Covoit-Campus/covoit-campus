<?php

namespace Tests\Feature;

use App\Models\Trajet;
use App\Models\Utilisateur;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TrajetPolicyTest extends TestCase
{
    use RefreshDatabase;

    public function test_le_conducteur_a_tous_les_droits_sur_son_trajet(): void
    {
        $trajet = Trajet::factory()->create();
        $conducteur = $trajet->conducteur;

        foreach (['view', 'update', 'annuler', 'voirPassagers'] as $action) {
            $this->assertTrue($conducteur->can($action, $trajet), "le conducteur devrait pouvoir : $action");
        }
    }

    public function test_un_autre_membre_peut_seulement_consulter(): void
    {
        $trajet = Trajet::factory()->create();
        $autre = Utilisateur::factory()->create();

        $this->assertTrue($autre->can('view', $trajet));
        foreach (['update', 'annuler', 'voirPassagers'] as $action) {
            $this->assertFalse($autre->can($action, $trajet), "un autre membre ne devrait pas pouvoir : $action");
        }
    }
}
