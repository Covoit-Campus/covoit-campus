<?php

namespace App\Models;

use Database\Factories\PointRendezVousFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * Point de rendez-vous ou etape d'un trajet (table point_rendez_vous).
 *
 * @property Carbon|null $heure_passage
 */
class PointRendezVous extends Model
{
    /** @use HasFactory<PointRendezVousFactory> */
    use HasFactory;

    protected $table = 'point_rendez_vous';

    protected $primaryKey = 'id_point_rdv';

    public $timestamps = false;

    protected $fillable = [
        'adresse_point',
        'latitude_point',
        'longitude_point',
        'ordre_passage',
        'heure_passage',
        'id_trajet',
    ];

    protected function casts(): array
    {
        return [
            'latitude_point' => 'decimal:8',
            'longitude_point' => 'decimal:8',
            'ordre_passage' => 'integer',
            'heure_passage' => 'datetime',
        ];
    }

    /**
     * Le trajet du point.
     *
     * @return BelongsTo<Trajet, $this>
     */
    public function trajet(): BelongsTo
    {
        return $this->belongsTo(Trajet::class, 'id_trajet');
    }

    /**
     * Les reservations des passagers qui montent ici.
     *
     * @return HasMany<Reservation, $this>
     */
    public function reservations(): HasMany
    {
        return $this->hasMany(Reservation::class, 'id_point_rdv');
    }
}
