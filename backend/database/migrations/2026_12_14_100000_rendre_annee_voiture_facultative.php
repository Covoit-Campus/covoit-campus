<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// l'annee du vehicule est facultative a l'ajout (US36, TS16) : la colonne accepte null.
// la contrainte chk_voiture_annee (entre 1000 et 9999) reste, mysql laisse passer null.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('voiture', function (Blueprint $table) {
            $table->unsignedSmallInteger('annee')->nullable()->change();
        });
    }

    public function down(): void
    {
        // echoue s'il reste des voitures sans annee : a completer a la main avant le retour arriere
        Schema::table('voiture', function (Blueprint $table) {
            $table->unsignedSmallInteger('annee')->nullable(false)->change();
        });
    }
};
