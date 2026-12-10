<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Remplit la base : php artisan migrate:fresh --seed
     */
    public function run(): void
    {
        $this->call(UniversiteSeeder::class);
    }
}
