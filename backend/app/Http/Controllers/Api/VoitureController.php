<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AjouterVoitureRequest;
use App\Http\Resources\VoitureResource;
use App\Models\Utilisateur;
use App\Models\Voiture;
use App\Services\PhotoVoiture;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\Storage;

class VoitureController extends Controller
{
    const MESSAGE_PLAQUE_EXISTANTE = 'Cette plaque d\'immatriculation est déjà enregistrée pour un autre véhicule.';

    /**
     * Ajouter un vehicule.
     *
     * Le membre connecte declare sa voiture : plaque (AB-123-CD, minuscules acceptees), marque, modele,
     * couleur, nombre de places (au moins 2). Vignette Crit'Air (0 a 5), annee sur 4 chiffres et photo sont
     * facultatives. Le conducteur est toujours le membre connecte, jamais une valeur envoyee par l'appli.
     *
     * Avec une photo, l'appli envoie un formulaire multipart. La photo est reduite et convertie en WebP.
     *
     * @return JsonResponse 201 avec la fiche du vehicule, 422 avec les erreurs champ par champ,
     *                      409 si la plaque est deja enregistree (scenario 3.5.36, A3), 401 sans jeton valide
     */
    public function store(AjouterVoitureRequest $request, PhotoVoiture $photos): JsonResponse
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();
        $donnees = $request->safe()->except('photo');

        if (Voiture::whereKey($donnees['plaque_immatriculation'])->exists()) {
            abort(409, self::MESSAGE_PLAQUE_EXISTANTE);
        }

        $voiture = new Voiture($donnees);
        $voiture->id_conducteur = $utilisateur->id_utilisateur;

        $photo = $request->file('photo');
        if ($photo instanceof UploadedFile) {
            $voiture->photo_url_voiture = $photos->enregistrer($voiture, $photo);
        }

        try {
            $voiture->save();
        } catch (UniqueConstraintViolationException) {
            // deux ajouts de la meme plaque au meme moment : le second tombe ici, sa photo ne sert plus
            if ($voiture->photo_url_voiture !== null) {
                Storage::disk('public')->delete($voiture->photo_url_voiture);
            }
            abort(409, self::MESSAGE_PLAQUE_EXISTANTE);
        }

        return (new VoitureResource($voiture))->response()->setStatusCode(201);
    }

    /**
     * Consulter un vehicule.
     *
     * Renvoie la fiche d'une voiture a partir de sa plaque, pour tout membre connecte.
     * Le champ peut_modifier dit a l'appli si elle affiche les actions de modification
     * et de suppression (proprietaire, maquette 111) ou non (autre membre, maquette 112).
     *
     * @param  string  $plaque  plaque d'immatriculation, ex : AB-123-CD (minuscules acceptees)
     * @return VoitureResource 200 avec la fiche, 401 sans jeton valide, 404 si la plaque est inconnue
     */
    public function show(string $plaque): VoitureResource
    {
        // les plaques sont rangees en majuscules, on accepte ab-123-cd
        $voiture = Voiture::findOrFail(strtoupper(trim($plaque)));

        Gate::authorize('view', $voiture);

        return new VoitureResource($voiture);
    }
}
