<?php

namespace App\Services;

use App\Models\Utilisateur;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Enregistre la photo de profil en version legere (ecoconception, CGT V2 partie 10.1).
 *
 * Une photo de telephone pese souvent 3 a 5 Mo. On la ramene a 512 px de cote maximum
 * et on la convertit en WebP : elle ne pese plus que quelques dizaines de Ko.
 */
class PhotoProfil
{
    // largeur ou hauteur maximale, assez pour un avatar affiche en grand sur le profil
    const COTE_MAX = 512;

    const QUALITE_WEBP = 80;

    const DOSSIER = 'photos';

    /**
     * Compresse la photo, la range sur le disque public et supprime l'ancienne.
     *
     * @return string chemin a mettre dans photo_url (ex : photos/42-aZ3k9QwErTyUiOp1.webp)
     */
    public function enregistrer(Utilisateur $utilisateur, UploadedFile $fichier): string
    {
        $contenu = $this->compresser((string) file_get_contents($fichier->getRealPath()));

        // nom au hasard : l'appli ne garde pas l'ancienne photo en cache
        $chemin = self::DOSSIER.'/'.$utilisateur->id_utilisateur.'-'.Str::random(16).'.webp';
        Storage::disk('public')->put($chemin, $contenu);

        $ancienne = $utilisateur->photo_url;
        if ($ancienne !== null && str_starts_with($ancienne, self::DOSSIER.'/')) {
            Storage::disk('public')->delete($ancienne);
        }

        return $chemin;
    }

    /**
     * Redimensionne (sans jamais agrandir) puis encode en WebP.
     */
    private function compresser(string $donnees): string
    {
        $image = @imagecreatefromstring($donnees);
        if ($image === false) {
            throw new RuntimeException('Image illisible.');
        }

        $largeur = imagesx($image);
        $hauteur = imagesy($image);
        $ratio = min(1, self::COTE_MAX / max($largeur, $hauteur));

        if ($ratio < 1) {
            $nouvelle = imagescale($image, max(1, (int) round($largeur * $ratio)), max(1, (int) round($hauteur * $ratio)));
            if ($nouvelle === false) {
                throw new RuntimeException('Redimensionnement impossible.');
            }
            $image = $nouvelle;
        }

        // garde la transparence des png
        imagepalettetotruecolor($image);
        imagealphablending($image, false);
        imagesavealpha($image, true);

        ob_start();
        imagewebp($image, null, self::QUALITE_WEBP);

        return (string) ob_get_clean();
    }
}
