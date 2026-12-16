<?php

namespace App\Exceptions;

use Symfony\Component\HttpKernel\Exception\HttpException;
use Throwable;

/**
 * L'API de geocodage de l'IGN ne repond pas (panne, delai depasse, limite atteinte) : 503 avec un message lisible (TS21).
 */
class AdressesIndisponiblesException extends HttpException
{
    const MESSAGE = 'Les suggestions d\'adresses sont momentanément indisponibles. Réessayez dans quelques instants.';

    // secondes conseillees a l'appli avant de reessayer (en-tete Retry-After)
    const REESSAYER_APRES = 30;

    public function __construct(?Throwable $precedente = null)
    {
        parent::__construct(503, self::MESSAGE, $precedente, ['Retry-After' => (string) self::REESSAYER_APRES]);
    }
}
