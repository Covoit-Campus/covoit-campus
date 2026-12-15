<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// la vignette crit'air est facultative a l'ajout d'un vehicule (maquette 109, TS17) : la colonne accepte null.
// la contrainte chk_voiture_critair (entre 0 et 5) reste, mysql laisse passer null.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('voiture', function (Blueprint $table) {
            $table->integer('vignette_critair')->nullable()->change();
        });
    }

    public function down(): void
    {
        // echoue s'il reste des voitures sans vignette : a completer a la main avant le retour arriere
        Schema::table('voiture', function (Blueprint $table) {
            $table->integer('vignette_critair')->nullable(false)->change();
        });
    }
};
