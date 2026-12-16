<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table trajet (CGT V2 partie 5.5.5)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('trajet', function (Blueprint $table) {
            $table->increments('id_trajet');
            $table->string('adresse_depart', 255);
            $table->string('ville_depart', 100);
            $table->string('adresse_arrivee', 255);
            $table->string('ville_arrivee', 100);
            $table->dateTime('date_heure_depart');
            $table->dateTime('date_heure_arrivee');
            $table->integer('nb_places_passagers_proposees');
            $table->integer('nb_places_passagers_libres');
            $table->decimal('distance_km', 8, 2);
            $table->integer('duree_estimee_minutes');
            $table->string('statut_trajet', 20)->default('publié');
            $table->decimal('latitude_depart', 10, 8);
            $table->decimal('longitude_depart', 11, 8);
            $table->decimal('latitude_arrivee', 10, 8);
            $table->decimal('longitude_arrivee', 11, 8);
            $table->integer('nb_arrets')->default(0);
            $table->unsignedInteger('id_conducteur');
            $table->string('plaque_immatriculation', 20);
            $table->unsignedInteger('id_campus_depart')->nullable();
            $table->unsignedInteger('id_campus_arrivee')->nullable();

            // compte supprime -> ses voitures et ses trajets partent avec (meme choix que pour voiture)
            $table->foreign('id_conducteur')->references('id_utilisateur')->on('utilisateur')->cascadeOnDelete();
            $table->foreign('plaque_immatriculation')->references('plaque_immatriculation')->on('voiture')->cascadeOnDelete();
            // le campus est facultatif : s'il disparait, le trajet reste sans campus
            $table->foreign('id_campus_depart')->references('id_campus')->on('campus')->nullOnDelete();
            $table->foreign('id_campus_arrivee')->references('id_campus')->on('campus')->nullOnDelete();

            // index de la recherche (TS31) : on filtre toujours sur la date, souvent sur le campus
            $table->index(['date_heure_depart', 'id_campus_depart'], 'trajet_recherche_index');
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE trajet ADD CONSTRAINT chk_trajet_statut CHECK (statut_trajet IN ('publié', 'annulé', 'terminé'))");
            DB::statement('ALTER TABLE trajet ADD CONSTRAINT chk_trajet_places CHECK (nb_places_passagers_proposees >= 1 AND nb_places_passagers_libres BETWEEN 0 AND nb_places_passagers_proposees)');
            DB::statement('ALTER TABLE trajet ADD CONSTRAINT chk_trajet_arrets CHECK (nb_arrets >= 0)');
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('trajet');
    }
};
