<?php

namespace App\Jobs;

use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Kreait\Firebase\Contract\Messaging;
use NotificationChannels\Fcm\FcmMessage;
use NotificationChannels\Fcm\Resources\Notification as NotificationFcm;

/**
 * Envoie une notification push sur le topic d'un membre (TS40), depuis le service queue.
 */
class EnvoyerPush implements ShouldQueue
{
    use Queueable;

    // Firebase injoignable : nouvel essai 10 s puis 60 s plus tard
    public int $tries = 3;

    /** @var list<int> */
    public array $backoff = [10, 60];

    public function __construct(
        public string $topic,
        public string $titre,
        public string $contenu,
    ) {}

    public function handle(Messaging $messaging): void
    {
        $message = FcmMessage::create()
            ->topic($this->topic)
            ->notification(new NotificationFcm(title: $this->titre, body: $this->contenu))
            // affichee tout de suite meme si le telephone est en veille
            ->android(['priority' => 'high', 'notification' => ['channel_id' => 'covoit_campus']]);

        $messaging->send($message);
    }
}
