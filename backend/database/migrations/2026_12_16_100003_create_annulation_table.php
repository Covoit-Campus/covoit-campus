<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table annulation (CGT V2 partie 5.5.8)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('annulation', function (Blueprint $table) {
            $table->increments('id_annulation');
            $table->dateTime('date_annulation')->useCurrent();
            $table->text('motif_annulation')->nullable();
            $table->string('type_annulation', 20);
            // regle 4 : un trajet ou une reservation n'est annule qu'une fois, d'ou les unique
            $table->unsignedInteger('id_trajet')->nullable()->unique();
            $table->unsignedInteger('id_reservation')->nullable()->unique();

            $table->foreign('id_trajet')->references('id_trajet')->on('trajet')->cascadeOnDelete();
            $table->foreign('id_reservation')->references('id_reservation')->on('reservation')->cascadeOnDelete();
        });

        // regle 4 "soit un trajet, soit une reservation" : verifiee dans le modele Annulation,
        // mysql refuse un CHECK sur une colonne qui a un ON DELETE CASCADE
    }

    public function down(): void
    {
        Schema::dropIfExists('annulation');
    }
};
