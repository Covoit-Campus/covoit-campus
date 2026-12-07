<?php

namespace App\Models;

use Database\Factories\UniversiteFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Etablissement partenaire (table universite).
 */
class Universite extends Model
{
    /** @use HasFactory<UniversiteFactory> */
    use HasFactory;

    protected $table = 'universite';

    protected $primaryKey = 'id_universite';

    // date_ajout est remplie automatiquement, pas de updated_at
    const CREATED_AT = 'date_ajout';

    const UPDATED_AT = null;

    protected $fillable = [
        'nom_univ',
        'adresse_siege',
        'nom_domaine_email',
        'nb_personnes',
    ];

    protected function casts(): array
    {
        return [
            'nb_personnes' => 'integer',
            'date_ajout' => 'datetime',
        ];
    }

    /**
     * Les campus de l'universite.
     *
     * @return HasMany<Campus, $this>
     */
    public function campus(): HasMany
    {
        return $this->hasMany(Campus::class, 'id_universite');
    }

    /**
     * Les membres rattaches a l'universite.
     *
     * @return HasMany<Utilisateur, $this>
     */
    public function utilisateurs(): HasMany
    {
        return $this->hasMany(Utilisateur::class, 'id_universite');
    }

    /**
     * Liste des domaines de messagerie (nom_domaine_email est separe par des virgules).
     *
     * @return list<string> ex : ['univ-pau.fr', 'etud.univ-pau.fr']
     */
    public function domaines(): array
    {
        return array_values(array_filter(array_map(
            fn (string $domaine) => strtolower(trim($domaine)),
            explode(',', $this->nom_domaine_email),
        )));
    }

    /**
     * Retrouve l'universite d'une adresse e-mail grace a son domaine
     * (sert a rattacher un nouvel inscrit a son universite).
     *
     * @param  string  $email  ex : lea.martin@etud.univ-pau.fr
     * @return Universite|null null si le domaine n'est pas celui d'un partenaire
     */
    public static function pourEmail(string $email): ?self
    {
        $arobase = strrchr($email, '@');
        if ($arobase === false) {
            return null;
        }
        $domaine = strtolower(substr($arobase, 1));

        return static::all()->first(fn (Universite $universite) => in_array($domaine, $universite->domaines(), true));
    }
}
