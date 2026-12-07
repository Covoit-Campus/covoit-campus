<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// dictionnaire des donnees : table campus
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('campus', function (Blueprint $table) {
            $table->increments('id_campus');
            $table->string('nom_campus', 150);
            $table->string('adresse_campus', 255);
            $table->decimal('latitude_campus', 10, 8);
            $table->decimal('longitude_campus', 11, 8);
            $table->unsignedInteger('id_universite');

            $table->foreign('id_universite')->references('id_universite')->on('universite');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('campus');
    }
};
