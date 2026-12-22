<?php

namespace Tests\Feature;

use App\Jobs\EnvoyerPush;
use App\Models\Utilisateur;
use App\Notifications\NotificationEssai;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Queue;
use Kreait\Firebase\Contract\Messaging;
use Laravel\Sanctum\Sanctum;
use Mockery;
use NotificationChannels\Fcm\FcmMessage;
use Tests\TestCase;

class NotificationPushTest extends TestCase
{
    use RefreshDatabase;

    private Utilisateur $membre;

    protected function setUp(): void
    {
        parent::setUp();
        Mail::fake();
        $this->membre = Utilisateur::factory()->create(['identifiant_keycloak' => 'kc-lucas-1234']);
    }

    private function activerFirebase(): void
    {
        config(['firebase.projects.app.credentials' => 'storage/app/private/firebase.json']);
    }

    public function test_sans_firebase_pas_de_push(): void
    {
        Queue::fake();

        $this->membre->notify(new NotificationEssai(email: false));

        Queue::assertNotPushed(EnvoyerPush::class);
        // la notification reste enregistree pour l'ecran Notifications
        $this->assertSame(1, $this->membre->notificationsRecues()->count());
    }

    public function test_le_push_part_sur_le_topic_du_membre_par_la_file(): void
    {
        $this->activerFirebase();
        Queue::fake();

        $this->membre->notify(new NotificationEssai(email: false));

        Queue::assertPushed(EnvoyerPush::class, fn (EnvoyerPush $job) => $job->topic === 'kc-lucas-1234'
            && $job->titre === 'Notification de test'
            && $job->contenu === "Les notifications de Covoit'Campus fonctionnent.");
        $this->assertSame(1, $this->membre->notificationsRecues()->count());
    }

    public function test_pas_de_push_si_la_transaction_est_annulee(): void
    {
        $this->activerFirebase();
        // vraie file (sync dans les tests) : Firebase ne doit jamais etre appele
        $messaging = Mockery::mock(Messaging::class);
        $messaging->shouldNotReceive('send');
        $this->app->instance(Messaging::class, $messaging);

        try {
            DB::transaction(function () {
                $this->membre->notify(new NotificationEssai(email: false));
                throw new \RuntimeException('annulation');
            });
        } catch (\RuntimeException) {
        }

        $this->assertSame(0, $this->membre->notificationsRecues()->count());
    }

    public function test_apres_la_transaction_le_push_est_envoye(): void
    {
        $this->activerFirebase();
        $messaging = Mockery::mock(Messaging::class);
        $messaging->shouldReceive('send')->once()->andReturn([]);
        $this->app->instance(Messaging::class, $messaging);

        DB::transaction(fn () => $this->membre->notify(new NotificationEssai(email: false)));

        $this->assertSame(1, $this->membre->notificationsRecues()->count());
    }

    public function test_le_job_envoie_le_message_a_firebase(): void
    {
        $messaging = Mockery::mock(Messaging::class);
        $messaging->shouldReceive('send')->once()->withArgs(function (FcmMessage $message) {
            $json = $message->toArray();

            return $json['topic'] === 'kc-lucas-1234'
                && $json['notification'] === ['title' => 'Demande acceptée', 'body' => 'Lucas a accepté votre demande.']
                && $json['android']['priority'] === 'high';
        })->andReturn([]);

        (new EnvoyerPush('kc-lucas-1234', 'Demande acceptée', 'Lucas a accepté votre demande.'))->handle($messaging);
    }

    public function test_le_job_reessaie_si_firebase_ne_repond_pas(): void
    {
        $job = new EnvoyerPush('kc-lucas-1234', 'Titre', 'Contenu');

        $this->assertSame(3, $job->tries);
        $this->assertSame([10, 60], $job->backoff);
    }

    public function test_le_membre_connait_son_topic_et_lui_seul(): void
    {
        $autre = Utilisateur::factory()->create(['identifiant_keycloak' => 'kc-sophie-5678']);
        Sanctum::actingAs($this->membre);

        $this->getJson('/api/v1/user')
            ->assertOk()
            ->assertJsonPath('topic_push', 'kc-lucas-1234')
            ->assertJsonMissingPath('identifiant_keycloak');
        $this->assertStringNotContainsString($autre->identifiant_keycloak, (string) $this->getJson('/api/v1/user')->getContent());
    }
}
