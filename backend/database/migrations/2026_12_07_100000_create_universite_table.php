<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table universite
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('universite', function (Blueprint $table) {
            $table->increments('id_universite');
            $table->string('nom_univ', 150);
            $table->string('adresse_siege', 255);
            // ex : "univ-pau.fr,etud.univ-pau.fr"
            $table->string('nom_domaine_email', 100);
            $table->integer('nb_personnes')->default(0);
            $table->dateTime('date_ajout')->useCurrent();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('universite');
    }
};
