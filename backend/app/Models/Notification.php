<?php

namespace App\Models;

use Database\Factories\NotificationFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Notification recue par un membre (table notification), affichee dans l'ecran Notifications.
 * Les lignes sont ecrites par NotificationCovoit, pas a la main.
 */
class Notification extends Model
{
    /** @use HasFactory<NotificationFactory> */
    use HasFactory;

    protected $table = 'notification';

    protected $primaryKey = 'id_notification';

    // date_envoie est remplie automatiquement, pas de updated_at
    const CREATED_AT = 'date_envoie';

    const UPDATED_AT = null;

    protected $fillable = [
        'titre',
        'contenu',
        'est_lue',
        'estMessage_notification',
        'estEmail_notification',
        'estPush_notification',
        'id_utilisateur',
    ];

    protected $attributes = [
        'est_lue' => false,
        'estMessage_notification' => false,
        'estEmail_notification' => false,
        'estPush_notification' => true,
    ];

    protected function casts(): array
    {
        return [
            'est_lue' => 'boolean',
            'date_envoie' => 'datetime',
            'estMessage_notification' => 'boolean',
            'estEmail_notification' => 'boolean',
            'estPush_notification' => 'boolean',
        ];
    }

    /**
     * @return BelongsTo<Utilisateur, $this>
     */
    public function utilisateur(): BelongsTo
    {
        return $this->belongsTo(Utilisateur::class, 'id_utilisateur');
    }
}
