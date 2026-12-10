<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table voiture (cle primaire = la plaque)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('voiture', function (Blueprint $table) {
            $table->string('plaque_immatriculation', 20)->primary();
            $table->string('marque', 50);
            $table->string('modele', 100);
            $table->unsignedSmallInteger('annee');
            $table->string('couleur', 50);
            $table->integer('nb_places');
            $table->integer('vignette_critair');
            $table->string('photo_url_voiture', 255)->nullable();
            $table->unsignedInteger('id_conducteur');

            // si le compte est supprime, ses voitures aussi
            $table->foreign('id_conducteur')->references('id_utilisateur')->on('utilisateur')->cascadeOnDelete();
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement('ALTER TABLE voiture ADD CONSTRAINT chk_voiture_nb_places CHECK (nb_places > 1)');
            DB::statement('ALTER TABLE voiture ADD CONSTRAINT chk_voiture_critair CHECK (vignette_critair BETWEEN 0 AND 5)');
            DB::statement('ALTER TABLE voiture ADD CONSTRAINT chk_voiture_annee CHECK (annee BETWEEN 1000 AND 9999)');
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('voiture');
    }
};
