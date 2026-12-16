<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Une suggestion d'adresse (TS21).
 *
 * @property array{libelle: string, ville: string, code_postal: string|null, latitude: float, longitude: float} $resource
 */
class AdresseResource extends JsonResource
{
    /**
     * @return array{libelle: string, ville: string, code_postal: string|null, latitude: float, longitude: float}
     */
    public function toArray(Request $request): array
    {
        return [
            'libelle' => $this->resource['libelle'],
            'ville' => $this->resource['ville'],
            /** @var string|null */
            'code_postal' => $this->resource['code_postal'],
            'latitude' => (float) $this->resource['latitude'],
            'longitude' => (float) $this->resource['longitude'],
        ];
    }
}
