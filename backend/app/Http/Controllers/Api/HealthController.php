<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Throwable;

class HealthController extends Controller
{
    /**
     * Verifie que l'api repond et que la bdd est joignable.
     * Utilisee a la fin du deploiement pour savoir si tout marche.
     *
     * @return JsonResponse 200 si tout est ok, 503 si la bdd ne repond pas
     *
     * @unauthenticated
     */
    public function __invoke(): JsonResponse
    {
        try {
            DB::select('select 1');
            $bddOk = true;
        } catch (Throwable) {
            $bddOk = false;
        }

        return response()->json([
            'status' => $bddOk ? 'ok' : 'erreur',
            'bdd' => $bddOk ? 'ok' : 'injoignable',
        ], $bddOk ? 200 : 503);
    }
}
