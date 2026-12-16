<?php

namespace App\Models;

use Database\Factories\ReservationFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

/**
 * Demande de place d'un passager sur un trajet (table reservation).
 */
class Reservation extends Model
{
    /** @use HasFactory<ReservationFactory> */
    use HasFactory;

    // valeurs autorisees pour statut_reservation (regle 2)
    const STATUT_EN_ATTENTE = 'en attente';

    const STATUT_ACCEPTEE = 'acceptée';

    const STATUT_REFUSEE = 'refusée';

    const STATUT_ANNULEE = 'annulée';

    protected $table = 'reservation';

    protected $primaryKey = 'id_reservation';

    // date_demande est remplie automatiquement, pas de updated_at
    const CREATED_AT = 'date_demande';

    const UPDATED_AT = null;

    protected $fillable = [
        'nb_places_reservees',
        'statut_reservation',
        'message_passager',
        'date_reponse',
        'id_passager',
        'id_trajet',
        'id_point_rdv',
    ];

    protected $attributes = [
        'statut_reservation' => self::STATUT_EN_ATTENTE,
    ];

    protected function casts(): array
    {
        return [
            'nb_places_reservees' => 'integer',
            'date_demande' => 'datetime',
            'date_reponse' => 'datetime',
        ];
    }

    /**
     * Le membre qui demande la place.
     *
     * @return BelongsTo<Utilisateur, $this>
     */
    public function passager(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'id_passager');
    }

    /**
     * Le trajet reserve.
     *
     * @return BelongsTo<Trajet, $this>
     */
    public function trajet(): BelongsTo
    {
        return $this->belongsTo(Trajet::class, 'id_trajet');
    }

    /**
     * Le point ou le passager monte (facultatif).
     *
     * @return BelongsTo<PointRendezVous, $this>
     */
    public function pointRendezVous(): BelongsTo
    {
        return $this->belongsTo(PointRendezVous::class, 'id_point_rdv');
    }

    /**
     * L'annulation de la reservation, si elle a ete annulee.
     *
     * @return HasOne<Annulation, $this>
     */
    public function annulation(): HasOne
    {
        return $this->hasOne(Annulation::class, 'id_reservation');
    }
}
