<?php

namespace Tests\Feature;

use App\Mail\MailNotification;
use App\Models\Notification;
use App\Models\Utilisateur;
use App\Notifications\NotificationEssai;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $membre;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
        $this->membre = Utilisateur::factory()->create(['prenom' => 'Lucas']);
    }

    public function test_la_notification_est_enregistree(): void
    {
        $this->membre->notify(new NotificationEssai(email: false));

        $this->assertDatabaseHas('notification', [
            'id_utilisateur' => $this->membre->id_utilisateur,
            'titre' => 'Notification de test',
            'contenu' => "Les notifications de Covoit'Campus fonctionnent.",
            'est_lue' => false,
            'estEmail_notification' => false,
            'estPush_notification' => true,
            'estMessage_notification' => false,
        ]);
        Mail::assertNothingQueued();
    }

    public function test_l_e_mail_est_mis_en_file_d_attente(): void
    {
        $this->membre->notify(new NotificationEssai);

        $this->assertDatabaseHas('notification', [
            'id_utilisateur' => $this->membre->id_utilisateur,
            'estEmail_notification' => true,
        ]);
        // jamais envoye directement : toujours par la file
        Mail::assertNothingSent();
        Mail::assertQueued(MailNotification::class, function (MailNotification $mail) {
            return $mail->hasTo($this->membre->email_universitaire)
                && $mail->titre === 'Notification de test'
                && $mail->prenom === 'Lucas';
        });
    }

    public function test_le_contenu_de_l_e_mail(): void
    {
        $mail = new MailNotification('Demande acceptée', 'Lucas a accepté votre demande.', 'Sophie');

        $mail->assertHasSubject("Demande acceptée - Covoit'Campus");
        $mail->assertSeeInHtml('Bonjour Sophie');
        $mail->assertSeeInText('Lucas a accepté votre demande.');
    }

    public function test_le_membre_voit_seulement_ses_notifications_la_plus_recente_d_abord(): void
    {
        $ancienne = Notification::factory()->for($this->membre)->create(['date_envoie' => Carbon::parse('2026-12-20 08:00')]);
        $recente = Notification::factory()->for($this->membre)->create(['date_envoie' => Carbon::parse('2026-12-21 09:30'), 'titre' => 'Trajet annulé']);
        Notification::factory()->create();
        Sanctum::actingAs($this->membre);

        $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0', [
                'id_notification' => $recente->id_notification,
                'titre' => 'Trajet annulé',
                'contenu' => 'Lucas a accepté votre demande pour le trajet de demain.',
                'est_lue' => false,
                'date_envoie' => Carbon::parse('2026-12-21 09:30')->toIso8601String(),
                'est_message' => false,
            ])
            ->assertJsonPath('data.1.id_notification', $ancienne->id_notification)
            ->assertJsonPath('meta.non_lues', 2);
    }

    public function test_les_notifications_passent_lues_une_fois_renvoyees(): void
    {
        Notification::factory()->for($this->membre)->create(['est_lue' => true, 'date_envoie' => now()->subDay()]);
        $nouvelle = Notification::factory()->for($this->membre)->create();
        Sanctum::actingAs($this->membre);

        // premier appel : encore non lue (en gras dans l'appli)
        $this->getJson('/api/v1/notifications')
            ->assertJsonPath('meta.non_lues', 1)
            ->assertJsonPath('data.0.est_lue', false);
        $this->assertTrue($nouvelle->fresh()?->est_lue);

        $this->getJson('/api/v1/notifications')
            ->assertJsonPath('meta.non_lues', 0)
            ->assertJsonPath('data.0.est_lue', true);
    }

    public function test_seule_la_page_affichee_passe_lue(): void
    {
        Notification::factory()->count(25)->for($this->membre)->create();
        Sanctum::actingAs($this->membre);

        $this->getJson('/api/v1/notifications')
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('meta.last_page', 2);

        $this->assertSame(5, $this->membre->notificationsRecues()->where('est_lue', false)->count());
    }

    public function test_les_notifications_d_un_autre_ne_sont_pas_marquees_lues(): void
    {
        $autre = Notification::factory()->create();
        Notification::factory()->for($this->membre)->create();
        Sanctum::actingAs($this->membre);

        $this->getJson('/api/v1/notifications')->assertOk();

        $this->assertFalse($autre->fresh()?->est_lue);
    }

    public function test_liste_vide(): void
    {
        Sanctum::actingAs($this->membre);

        $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonCount(0, 'data')
            ->assertJsonPath('meta.non_lues', 0);
    }

    public function test_sans_jeton_401(): void
    {
        $this->getJson('/api/v1/notifications')->assertUnauthorized();
    }

    public function test_la_commande_d_essai(): void
    {
        $this->artisan('notifications:essai', ['email' => $this->membre->email_universitaire])->assertSuccessful();
        $this->artisan('notifications:essai', ['email' => 'inconnu@etud.univ-pau.fr'])->assertFailed();

        $this->assertSame(1, $this->membre->notificationsRecues()->count());
        Mail::assertQueued(MailNotification::class);
    }
}
