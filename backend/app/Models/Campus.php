<?php

namespace App\Models;

use Database\Factories\CampusFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Cache;

/**
 * Site physique d'une universite (table campus).
 */
class Campus extends Model
{
    /** @use HasFactory<CampusFactory> */
    use HasFactory;

    protected $table = 'campus';

    protected $primaryKey = 'id_campus';

    public $timestamps = false;

    protected $fillable = [
        'nom_campus',
        'adresse_campus',
        'latitude_campus',
        'longitude_campus',
        'id_universite',
    ];

    protected function casts(): array
    {
        return [
            'latitude_campus' => 'decimal:8',
            'longitude_campus' => 'decimal:8',
        ];
    }

    // cle du cache de GET /api/v1/campus
    const CLE_CACHE = 'campus:liste';

    protected static function booted(): void
    {
        // la liste en cache doit suivre les changements (ajout d'un campus par un admin en V2)
        static::saved(fn () => Cache::forget(self::CLE_CACHE));
        static::deleted(fn () => Cache::forget(self::CLE_CACHE));
    }

    /**
     * L'universite dont depend le campus.
     *
     * @return BelongsTo<Universite, $this>
     */
    public function universite(): BelongsTo
    {
        return $this->belongsTo(Universite::class, 'id_universite');
    }
}
