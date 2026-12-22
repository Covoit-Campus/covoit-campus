<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\NotificationResource;
use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class NotificationController extends Controller
{
    const PAR_PAGE = 20;

    /**
     * Consulter ses notifications.
     *
     * Renvoie les notifications du membre connecte, et seulement les siennes, la plus recente
     * d'abord, 20 par page (?page=2 pour la suite). Les notifications renvoyees passent lues
     * apres l'appel : est_lue donne encore l'etat d'avant, pour mettre les nouvelles en gras.
     * meta.non_lues compte les notifications non lues avant l'appel (pastille de la cloche).
     *
     * @return AnonymousResourceCollection<NotificationResource> 200 avec la page demandee, 401 sans jeton valide
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();
        $nonLues = $utilisateur->notificationsRecues()->where('est_lue', false)->count();

        $notifications = $utilisateur->notificationsRecues()
            ->orderByDesc('date_envoie')
            ->orderByDesc('id_notification')
            ->paginate(self::PAR_PAGE);

        // seulement celles de la page affichee
        $aMarquer = $notifications->getCollection()->where('est_lue', false)->pluck('id_notification');
        if ($aMarquer->isNotEmpty()) {
            $utilisateur->notificationsRecues()->whereIn('id_notification', $aMarquer)->update(['est_lue' => true]);
        }

        return NotificationResource::collection($notifications)->additional(['meta' => ['non_lues' => $nonLues]]);
    }
}
