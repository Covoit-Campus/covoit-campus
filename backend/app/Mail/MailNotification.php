<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

/**
 * E-mail qui double une notification importante, toujours envoye par la file d'attente.
 */
class MailNotification extends Mailable implements ShouldQueue
{
    use Queueable, SerializesModels;

    public function __construct(
        public string $titre,
        public string $contenu,
        public string $prenom,
    ) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: $this->titre." - Covoit'Campus");
    }

    public function content(): Content
    {
        return new Content(markdown: 'emails.notification');
    }
}
