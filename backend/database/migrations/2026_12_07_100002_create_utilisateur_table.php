<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table utilisateur (pas de mot de passe, il est dans keycloak)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('utilisateur', function (Blueprint $table) {
            $table->increments('id_utilisateur');
            // "sub" donne par keycloak
            $table->string('identifiant_keycloak', 100)->unique();
            $table->string('genre', 20)->nullable();
            $table->string('type_membre', 20);
            $table->string('role_utilisateur', 50);
            $table->string('statut_compte', 20)->default('actif');
            $table->dateTime('date_derniere_connexion')->nullable();
            $table->string('nom', 100);
            $table->string('prenom', 100);
            $table->string('email_universitaire', 255)->unique();
            $table->string('photo_url', 255)->nullable();
            $table->string('telephone', 20)->nullable();
            $table->text('description')->nullable();
            $table->dateTime('date_inscription')->useCurrent();
            $table->unsignedInteger('id_universite');
            $table->unsignedInteger('id_campus')->nullable();

            $table->foreign('id_universite')->references('id_universite')->on('universite');
            $table->foreign('id_campus')->references('id_campus')->on('campus')->nullOnDelete();
        });

        // valeurs autorisees (sqlite ne gere pas les ALTER ... CHECK, donc seulement sur mysql)
        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE utilisateur ADD CONSTRAINT chk_utilisateur_type_membre CHECK (type_membre IN ('étudiant', 'personnel'))");
            DB::statement("ALTER TABLE utilisateur ADD CONSTRAINT chk_utilisateur_role CHECK (role_utilisateur IN ('membre', 'admin_etablissement', 'admin_app'))");
            DB::statement("ALTER TABLE utilisateur ADD CONSTRAINT chk_utilisateur_statut CHECK (statut_compte IN ('actif', 'suspendu', 'banni'))");
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('utilisateur');
    }
};
