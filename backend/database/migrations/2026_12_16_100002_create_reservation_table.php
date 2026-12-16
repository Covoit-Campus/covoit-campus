<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table reservation (CGT V2 partie 5.5.7)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reservation', function (Blueprint $table) {
            $table->increments('id_reservation');
            $table->integer('nb_places_reservees');
            $table->string('statut_reservation', 20)->default('en attente');
            $table->text('message_passager')->nullable();
            $table->dateTime('date_demande')->useCurrent();
            $table->dateTime('date_reponse')->nullable();
            $table->unsignedInteger('id_passager');
            $table->unsignedInteger('id_trajet');
            $table->unsignedInteger('id_point_rdv')->nullable();

            $table->foreign('id_passager')->references('id_utilisateur')->on('utilisateur')->cascadeOnDelete();
            $table->foreign('id_trajet')->references('id_trajet')->on('trajet')->cascadeOnDelete();
            // point de rendez-vous facultatif (le passager peut monter au depart)
            $table->foreign('id_point_rdv')->references('id_point_rdv')->on('point_rendez_vous')->nullOnDelete();
        });

        if (DB::getDriverName() === 'mysql') {
            DB::statement("ALTER TABLE reservation ADD CONSTRAINT chk_reservation_statut CHECK (statut_reservation IN ('en attente', 'acceptée', 'refusée', 'annulée'))");
            DB::statement('ALTER TABLE reservation ADD CONSTRAINT chk_reservation_places CHECK (nb_places_reservees >= 1)');
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('reservation');
    }
};
