<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table notification (CGT V2 partie 5.5.14)
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('notification', function (Blueprint $table) {
            $table->increments('id_notification');
            $table->string('titre', 150);
            $table->text('contenu');
            $table->boolean('est_lue')->default(false);
            $table->dateTime('date_envoie')->useCurrent();
            $table->boolean('estMessage_notification')->default(false);
            $table->boolean('estEmail_notification')->default(false);
            $table->boolean('estPush_notification')->default(true);
            $table->unsignedInteger('id_utilisateur');

            $table->foreign('id_utilisateur')->references('id_utilisateur')->on('utilisateur')->cascadeOnDelete();
            // liste d'un membre, la plus recente d'abord
            $table->index(['id_utilisateur', 'date_envoie']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('notification');
    }
};
