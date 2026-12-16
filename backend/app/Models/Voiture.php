<?php

namespace App\Models;

use Database\Factories\VoitureFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Vehicule d'un conducteur (table voiture), identifie par sa plaque.
 */
class Voiture extends Model
{
    /** @use HasFactory<VoitureFactory> */
    use HasFactory;

    protected $table = 'voiture';

    protected $primaryKey = 'plaque_immatriculation';

    // la cle primaire est la plaque (texte), pas un id auto-incremente
    public $incrementing = false;

    protected $keyType = 'string';

    public $timestamps = false;

    protected $fillable = [
        'plaque_immatriculation',
        'marque',
        'modele',
        'annee',
        'couleur',
        'nb_places',
        'vignette_critair',
        'photo_url_voiture',
        'id_conducteur',
    ];

    protected function casts(): array
    {
        return [
            'annee' => 'integer',
            'nb_places' => 'integer',
            'vignette_critair' => 'integer',
        ];
    }

    /**
     * Le conducteur proprietaire de la voiture.
     *
     * @return BelongsTo<Utilisateur, $this>
     */
    public function conducteur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'id_conducteur');
    }

    /**
     * Les trajets faits avec cette voiture.
     *
     * @return HasMany<Trajet, $this>
     */
    public function trajets(): HasMany
    {
        return $this->hasMany(Trajet::class, 'plaque_immatriculation');
    }
}
