<?php

namespace App\Services;

use App\Models\Voiture;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

/**
 * Enregistre la photo du vehicule en version legere (ecoconception, CGT V2 partie 10.1),
 * comme la photo de profil mais un peu plus grande : elle s'affiche en largeur sur la fiche.
 */
class PhotoVoiture
{
    const COTE_MAX = 1024;

    const DOSSIER = 'photos/voitures';

    public function __construct(private CompresseurImage $compresseur) {}

    /**
     * @return string chemin a mettre dans photo_url_voiture (ex : photos/voitures/AB-123-CD-aZ3k9QwErTyUiOp1.webp)
     */
    public function enregistrer(Voiture $voiture, UploadedFile $fichier): string
    {
        $contenu = $this->compresseur->compresser((string) file_get_contents($fichier->getRealPath()), self::COTE_MAX);

        $chemin = self::DOSSIER.'/'.$voiture->plaque_immatriculation.'-'.Str::random(16).'.webp';
        Storage::disk('public')->put($chemin, $contenu);

        return $chemin;
    }
}
