<?php

namespace App\Models;

use Database\Factories\CampusFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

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
