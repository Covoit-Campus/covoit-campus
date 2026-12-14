<?php

namespace App\Http\Resources;

use App\Models\Utilisateur;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Le profil du membre connecte (GET /api/v1/me).
 *
 * On liste les champs a la main plutot que de renvoyer le modele entier.
 * Comme ca un champ ajoute plus tard dans la table ne part pas tout seul vers l'appli.
 * L'identifiant keycloak, le statut du compte et les dates de connexion restent cote serveur.
 *
 * @mixin Utilisateur
 */
class ProfilResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id_utilisateur' => $this->id_utilisateur,
            'nom' => $this->nom,
            'prenom' => $this->prenom,
            'email_universitaire' => $this->email_universitaire,
            'genre' => $this->genre,
            'photo_url' => self::adressePhoto($this->photo_url),
            'telephone' => $this->telephone,
            'description' => $this->description,
            'type_membre' => $this->type_membre,
            'role_utilisateur' => $this->role_utilisateur,
            // whenLoaded evite une requete cachee si le controleur a oublie le load()
            'universite' => $this->whenLoaded('universite', fn () => [
                'id_universite' => $this->universite->id_universite,
                'nom_univ' => $this->universite->nom_univ,
            ]),
            // le campus est facultatif, l'appli recoit null s'il n'y en a pas
            'campus' => $this->whenLoaded('campus', fn () => $this->campus === null ? null : [
                'id_campus' => $this->campus->id_campus,
                'nom_campus' => $this->campus->nom_campus,
            ]),
            // liste vide si le membre n'est pas conducteur, l'appli affiche alors "Devenir conducteur"
            'voitures' => VoitureResource::collection($this->whenLoaded('voitures')),
        ];
    }

    /**
     * En base on garde le chemin (photos/42-xxx.webp), l'appli a besoin d'une adresse complete.
     * asset() part de l'adresse de la requete : localhost:8000 depuis le PC, 10.0.2.2:8000 depuis l'emulateur.
     */
    public static function adressePhoto(?string $chemin): ?string
    {
        if ($chemin === null || str_starts_with($chemin, 'http')) {
            return $chemin;
        }

        return asset('storage/'.$chemin);
    }
}
