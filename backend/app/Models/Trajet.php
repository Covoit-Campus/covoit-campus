<?php

namespace App\Models;

use Database\Factories\TrajetFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Carbon;

/**
 * Trajet publie par un conducteur (table trajet).
 *
 * @property Carbon $date_heure_depart
 * @property Carbon $date_heure_arrivee
 */
class Trajet extends Model
{
    /** @use HasFactory<TrajetFactory> */
    use HasFactory;

    // valeurs autorisees pour statut_trajet (regle 3)
    const STATUT_PUBLIE = 'publié';

    const STATUT_ANNULE = 'annulé';

    const STATUT_TERMINE = 'terminé';

    protected $table = 'trajet';

    protected $primaryKey = 'id_trajet';

    public $timestamps = false;

    protected $fillable = [
        'adresse_depart',
        'ville_depart',
        'adresse_arrivee',
        'ville_arrivee',
        'date_heure_depart',
        'date_heure_arrivee',
        'nb_places_passagers_proposees',
        'nb_places_passagers_libres',
        'distance_km',
        'duree_estimee_minutes',
        'statut_trajet',
        'latitude_depart',
        'longitude_depart',
        'latitude_arrivee',
        'longitude_arrivee',
        'nb_arrets',
        'id_conducteur',
        'plaque_immatriculation',
        'id_campus_depart',
        'id_campus_arrivee',
    ];

    protected $attributes = [
        'statut_trajet' => self::STATUT_PUBLIE,
        'nb_arrets' => 0,
    ];

    protected function casts(): array
    {
        return [
            'date_heure_depart' => 'datetime',
            'date_heure_arrivee' => 'datetime',
            'nb_places_passagers_proposees' => 'integer',
            'nb_places_passagers_libres' => 'integer',
            'distance_km' => 'decimal:2',
            'duree_estimee_minutes' => 'integer',
            'latitude_depart' => 'decimal:8',
            'longitude_depart' => 'decimal:8',
            'latitude_arrivee' => 'decimal:8',
            'longitude_arrivee' => 'decimal:8',
            'nb_arrets' => 'integer',
        ];
    }

    /**
     * Le membre qui a publie le trajet.
     *
     * @return BelongsTo<Utilisateur, $this>
     */
    public function conducteur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'id_conducteur');
    }

    /**
     * La voiture utilisee.
     *
     * @return BelongsTo<Voiture, $this>
     */
    public function voiture(): BelongsTo
    {
        return $this->belongsTo(Voiture::class, 'plaque_immatriculation');
    }

    /**
     * Campus de depart (facultatif).
     *
     * @return BelongsTo<Campus, $this>
     */
    public function campusDepart(): BelongsTo
    {
        return $this->belongsTo(Campus::class, 'id_campus_depart');
    }

    /**
     * Campus d'arrivee (facultatif).
     *
     * @return BelongsTo<Campus, $this>
     */
    public function campusArrivee(): BelongsTo
    {
        return $this->belongsTo(Campus::class, 'id_campus_arrivee');
    }

    /**
     * Points de rendez-vous, toujours dans l'ordre de passage.
     *
     * @return HasMany<PointRendezVous, $this>
     */
    public function pointsRendezVous(): HasMany
    {
        return $this->hasMany(PointRendezVous::class, 'id_trajet')->orderBy('ordre_passage');
    }

    /**
     * Toutes les demandes de reservation, quel que soit leur statut.
     *
     * @return HasMany<Reservation, $this>
     */
    public function reservations(): HasMany
    {
        return $this->hasMany(Reservation::class, 'id_trajet');
    }

    /**
     * L'annulation du trajet, s'il a ete annule.
     *
     * @return HasOne<Annulation, $this>
     */
    public function annulation(): HasOne
    {
        return $this->hasOne(Annulation::class, 'id_trajet');
    }

    /**
     * Vrai si ce membre est le conducteur du trajet.
     */
    public function estConducteur(Utilisateur $utilisateur): bool
    {
        // cast en int : selon le pilote sql la colonne peut revenir en texte
        return (int) $this->id_conducteur === (int) $utilisateur->id_utilisateur;
    }
}
