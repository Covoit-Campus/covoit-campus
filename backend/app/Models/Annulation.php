<?php

namespace App\Models;

use Database\Factories\AnnulationFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use LogicException;

/**
 * Trace de l'annulation d'un trajet ou d'une reservation (table annulation).
 */
class Annulation extends Model
{
    /** @use HasFactory<AnnulationFactory> */
    use HasFactory;

    const TYPE_TRAJET = 'trajet';

    const TYPE_RESERVATION = 'reservation';

    protected $table = 'annulation';

    protected $primaryKey = 'id_annulation';

    const CREATED_AT = 'date_annulation';

    const UPDATED_AT = null;

    protected $fillable = [
        'motif_annulation',
        'type_annulation',
        'id_trajet',
        'id_reservation',
    ];

    protected function casts(): array
    {
        return [
            'date_annulation' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        // regle 4 : soit un trajet, soit une reservation, jamais les deux
        // (pas de CHECK possible en bdd a cause des ON DELETE CASCADE, voir la migration)
        static::saving(function (Annulation $annulation) {
            $ok = match ($annulation->type_annulation) {
                self::TYPE_TRAJET => $annulation->id_trajet !== null && $annulation->id_reservation === null,
                self::TYPE_RESERVATION => $annulation->id_reservation !== null && $annulation->id_trajet === null,
                default => false,
            };

            if (! $ok) {
                throw new LogicException('Une annulation concerne soit un trajet, soit une réservation.');
            }
        });
    }

    /**
     * Le trajet annule (si type trajet).
     *
     * @return BelongsTo<Trajet, $this>
     */
    public function trajet(): BelongsTo
    {
        return $this->belongsTo(Trajet::class, 'id_trajet');
    }

    /**
     * La reservation annulee (si type reservation).
     *
     * @return BelongsTo<Reservation, $this>
     */
    public function reservation(): BelongsTo
    {
        return $this->belongsTo(Reservation::class, 'id_reservation');
    }
}
