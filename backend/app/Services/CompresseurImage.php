<?php

namespace App\Services;

use RuntimeException;

/**
 * Allege les photos envoyees par l'appli (ecoconception, CGT V2 partie 10.1).
 *
 * Utilise pour la photo de profil (TS14) et la photo du vehicule (TS16) :
 * l'image est reduite a un cote maximal puis convertie en WebP.
 */
class CompresseurImage
{
    const QUALITE_WEBP = 80;

    /**
     * Redimensionne (sans jamais agrandir) puis encode en WebP.
     *
     * @param  int  $coteMax  largeur ou hauteur maximale en pixels
     */
    public function compresser(string $donnees, int $coteMax): string
    {
        $image = @imagecreatefromstring($donnees);
        if ($image === false) {
            throw new RuntimeException('Image illisible.');
        }

        $largeur = imagesx($image);
        $hauteur = imagesy($image);
        $ratio = min(1, $coteMax / max($largeur, $hauteur));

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
