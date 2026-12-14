<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ModifierProfilRequest;
use App\Http\Resources\ProfilResource;
use App\Models\Utilisateur;
use App\Services\PhotoProfil;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;

class ProfilController extends Controller
{
    /**
     * Consulter son profil.
     *
     * Renvoie le profil du membre connecte avec son universite, son campus et ses voitures.
     * Sert a l'ecran Profil de l'appli (US04, maquettes 12 a 14).
     *
     * @return ProfilResource 200 avec le profil, 401 sans jeton valide
     */
    public function show(Request $request): ProfilResource
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();

        // les trois relations sont chargees ici en une fois (une requete par relation, pas de N+1)
        $utilisateur->load(['universite', 'campus', 'voitures']);

        return new ProfilResource($utilisateur);
    }

    /**
     * Modifier son profil.
     *
     * Champs modifiables : genre (Femme, Homme, Autre), telephone (numero francais), description (500 caracteres max)
     * et photo (JPEG, PNG ou WebP, 5 Mo max). Un champ absent n'est pas touche, un champ vide ou null est efface.
     * Nom, prenom, e-mail et universite viennent de Keycloak : les envoyer donne une 422 (scenario 3.5.5, A3).
     *
     * Avec une photo, l'appli envoie un formulaire multipart en POST avec _method=PATCH
     * (php ne lit pas les fichiers d'une vraie requete PATCH). Sans photo, un PATCH en JSON suffit.
     *
     * @return ProfilResource 200 avec le profil mis a jour, 422 avec les erreurs champ par champ, 401 sans jeton valide
     */
    public function update(ModifierProfilRequest $request, PhotoProfil $photos): ProfilResource
    {
        /** @var Utilisateur $utilisateur */
        $utilisateur = $request->user();
        $donnees = $request->safe()->except('photo');

        if (array_key_exists('telephone', $donnees)) {
            $donnees['telephone'] = ModifierProfilRequest::normaliserTelephone($donnees['telephone']);
        }

        $photo = $request->file('photo');
        if ($photo instanceof UploadedFile) {
            $donnees['photo_url'] = $photos->enregistrer($utilisateur, $photo);
        }

        $utilisateur->forceFill($donnees)->save();

        return $this->show($request);
    }
}
