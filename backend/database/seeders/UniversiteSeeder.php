<?php

namespace Database\Seeders;

use App\Models\Universite;
use Illuminate\Database\Seeder;

/**
 * Etablissements partenaires de la V1 et leurs campus.
 * (la creation d'une universite depuis l'appli n'arrive qu'en V2)
 */
class UniversiteSeeder extends Seeder
{
    public function run(): void
    {
        $uppa = Universite::updateOrCreate(
            ['nom_univ' => "Université de Pau et des Pays de l'Adour"],
            [
                'adresse_siege' => "Avenue de l'Université, 64000 Pau",
                'nom_domaine_email' => 'univ-pau.fr,etud.univ-pau.fr',
            ],
        );

        // coordonnees : Montaury = dictionnaire des donnees, Nive = site de l'UPPA (IAE)
        $campus = [
            [
                'nom_campus' => 'Nive',
                'adresse_campus' => '8 allée des Platanes, 64100 Bayonne',
                'latitude_campus' => 43.48830300,
                'longitude_campus' => -1.47244700,
            ],
            [
                'nom_campus' => 'Montaury',
                'adresse_campus' => '2 allée du Parc Montaury, 64600 Anglet',
                'latitude_campus' => 43.47952100,
                'longitude_campus' => -1.50943700,
            ],
        ];

        foreach ($campus as $unCampus) {
            $uppa->campus()->updateOrCreate(['nom_campus' => $unCampus['nom_campus']], $unCampus);
        }
    }
}
