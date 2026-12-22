<?php

namespace App\Models;

use Database\Factories\UtilisateurFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Membre, admin d'etablissement ou admin de l'appli (table utilisateur).
 * Pas de mot de passe ici : la connexion passe par Keycloak.
 */
class Utilisateur extends Authenticatable
{
    /** @use HasFactory<UtilisateurFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    // valeurs autorisees (dictionnaire des donnees)
    const TYPE_ETUDIANT = 'étudiant';

    const TYPE_PERSONNEL = 'personnel';

    const ROLE_MEMBRE = 'membre';

    const ROLE_ADMIN_ETABLISSEMENT = 'admin_etablissement';

    const ROLE_ADMIN_APP = 'admin_app';

    const STATUT_ACTIF = 'actif';

    const STATUT_SUSPENDU = 'suspendu';

    const STATUT_BANNI = 'banni';

    protected $table = 'utilisateur';

    protected $primaryKey = 'id_utilisateur';

    const CREATED_AT = 'date_inscription';

    const UPDATED_AT = null;

    protected $fillable = [
        'identifiant_keycloak',
        'genre',
        'type_membre',
        'role_utilisateur',
        'statut_compte',
        'date_derniere_connexion',
        'nom',
        'prenom',
        'email_universitaire',
        'photo_url',
        'telephone',
        'description',
        'id_universite',
        'id_campus',
    ];

    protected $hidden = [
        'identifiant_keycloak',
    ];

    protected function casts(): array
    {
        return [
            'date_derniere_connexion' => 'datetime',
            'date_inscription' => 'datetime',
        ];
    }

    /**
     * L'universite de l'utilisateur.
     *
     * @return BelongsTo<Universite, $this>
     */
    public function universite(): BelongsTo
    {
        return $this->belongsTo(Universite::class, 'id_universite');
    }

    /**
     * Son campus de rattachement (facultatif).
     *
     * @return BelongsTo<Campus, $this>
     */
    public function campus(): BelongsTo
    {
        return $this->belongsTo(Campus::class, 'id_campus');
    }

    /**
     * Les voitures dont il est le conducteur.
     *
     * @return HasMany<Voiture, $this>
     */
    public function voitures(): HasMany
    {
        return $this->hasMany(Voiture::class, 'id_conducteur');
    }

    /**
     * Les trajets qu'il a publies comme conducteur.
     *
     * @return HasMany<Trajet, $this>
     */
    public function trajets(): HasMany
    {
        return $this->hasMany(Trajet::class, 'id_conducteur');
    }

    /**
     * Ses demandes de reservation comme passager.
     *
     * @return HasMany<Reservation, $this>
     */
    public function reservations(): HasMany
    {
        return $this->hasMany(Reservation::class, 'id_passager');
    }

    /**
     * Notifications recues (table notification, ecran Notifications). Pas notifications() :
     * ce nom est deja pris par le trait Notifiable de Laravel.
     *
     * @return HasMany<Notification, $this>
     */
    public function notificationsRecues(): HasMany
    {
        return $this->hasMany(Notification::class, 'id_utilisateur');
    }

    /**
     * Vrai si le compte peut utiliser l'appli (ni suspendu, ni banni).
     */
    public function estActif(): bool
    {
        return $this->statut_compte === self::STATUT_ACTIF;
    }

    /**
     * Adresse utilisee pour les notifications par e-mail.
     */
    public function routeNotificationForMail(): string
    {
        return $this->email_universitaire;
    }
}
