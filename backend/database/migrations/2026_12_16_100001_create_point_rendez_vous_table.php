<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table point_rendez_vous (CGT V2 partie 5.5.6)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('point_rendez_vous', function (Blueprint $table) {
            $table->increments('id_point_rdv');
            $table->string('adresse_point', 255);
            $table->decimal('latitude_point', 10, 8);
            $table->decimal('longitude_point', 11, 8);
            $table->integer('ordre_passage');
            // calculee par l'itineraire (TS22), peut manquer si osrm ne repond pas
            $table->dateTime('heure_passage')->nullable();
            $table->unsignedInteger('id_trajet');

            $table->foreign('id_trajet')->references('id_trajet')->on('trajet')->cascadeOnDelete();
            // deux points du meme trajet ne peuvent pas avoir le meme numero
            $table->unique(['id_trajet', 'ordre_passage']);
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement('ALTER TABLE point_rendez_vous ADD CONSTRAINT chk_point_ordre CHECK (ordre_passage >= 1)');
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('point_rendez_vous');
    }
};
