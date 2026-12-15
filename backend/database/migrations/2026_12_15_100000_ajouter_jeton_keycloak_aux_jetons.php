<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// refresh token keycloak de la connexion, chiffre (TS11) : il permet a l'api de fermer la session keycloak
// a la deconnexion. null pour les connexions sans keycloak (mode dev) et celles d'avant cette migration.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('personal_access_tokens', function (Blueprint $table) {
            $table->text('jeton_keycloak')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('personal_access_tokens', function (Blueprint $table) {
            $table->dropColumn('jeton_keycloak');
        });
    }
};
