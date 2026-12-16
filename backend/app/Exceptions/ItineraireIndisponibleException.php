<?php

namespace App\Exceptions;

use Symfony\Component\HttpKernel\Exception\HttpException;
use Throwable;

/**
 * OSRM ne repond pas (panne, delai depasse, reponse illisible) : 503 avec un message lisible (TS22).
 */
class ItineraireIndisponibleException extends HttpException
{
    const MESSAGE = 'Le calcul d\'itinéraire est momentanément indisponible. Réessayez dans quelques minutes.';

    // secondes conseillees a l'appli avant de reessayer (en-tete Retry-After)
    const REESSAYER_APRES = 60;

    public function __construct(?Throwable $precedente = null)
    {
        parent::__construct(503, self::MESSAGE, $precedente, ['Retry-After' => (string) self::REESSAYER_APRES]);
    }
}
