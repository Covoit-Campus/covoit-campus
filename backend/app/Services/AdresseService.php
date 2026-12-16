<?php

namespace App\Services;

use App\Exceptions\AdressesIndisponiblesException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

/**
 * Suggestions d'adresses avec l'API de geocodage de l'IGN, la Geoplateforme (CGT V2 partie 3.5, TS21).
 *
 * L'appli n'appelle jamais l'IGN elle-meme : ce service limite, met en cache et normalise les reponses.
 *
 * @phpstan-type Adresse array{libelle: string, ville: string, code_postal: string|null, latitude: float, longitude: float}
 */
class AdresseService
{
    const RESULTATS_MAX = 5;

    // les adresses changent tres rarement
    const JOURS_DE_CACHE = 7;

    // en dessous de ce score (de 0 a 1), l'adresse cherchee n'est sans doute pas dans les departements proches
    const SCORE_LOCAL_SUFFISANT = 0.75;

    // avantage donne aux adresses proches quand on les compare a celles du reste de la France
    const BONUS_LOCAL = 0.1;

    // une rue se reconnait a son premier mot ; si une voie rare manque ici, on fait juste un appel de plus
    const TYPES_DE_VOIE = '/^(rue|avenue|place|allees?|chemin|route|boulevard|impasse|quai|cours|square|esplanade'
        .'|passage|promenade|rond-point|lotissement|residence|voie|sentier|pont|cote|faubourg)\b/';

    /**
     * @param  string  $recherche  debut d'adresse, 3 caracteres au moins
     * @return list<Adresse> 5 suggestions au maximum, la plus probable d'abord ; vide si rien ne correspond
     *
     * @throws AdressesIndisponiblesException ign injoignable, trop lent ou en erreur (503)
     */
    public function suggerer(string $recherche): array
    {
        $recherche = mb_strtolower(trim($recherche));

        // empreinte : la cle ne contient pas l'adresse, qui peut etre celle d'un membre
        return Cache::remember(
            'adresses:'.hash('sha256', $recherche),
            now()->addDays(self::JOURS_DE_CACHE),
            fn () => $this->chercher($recherche),
        );
    }

    /**
     * Cherche d'abord autour des campus, puis dans toute la France si rien de proche ne correspond bien.
     *
     * @return list<Adresse>
     */
    private function chercher(string $recherche): array
    {
        $proches = $this->demander($recherche, ['depcode' => (string) config('services.geocodage.departements')]);

        // cas habituel : un seul appel a l'ign. un hameau ne suffit pas : « bordeaux » et « paris » existent
        // dans les Landes, il faut aussi proposer les villes
        if ($proches !== [] && ! $proches[0]['hameau'] && $proches[0]['score'] >= self::SCORE_LOCAL_SUFFISANT) {
            return array_column($proches, 'adresse');
        }

        $trouvees = [];
        foreach ($this->demander($recherche) as $resultat) {
            $trouvees[$resultat['adresse']['libelle']] = $resultat;
        }
        foreach ($proches as $resultat) {
            $resultat['score'] += $resultat['hameau'] ? 0 : self::BONUS_LOCAL;
            $trouvees[$resultat['adresse']['libelle']] = $resultat;
        }
        usort($trouvees, fn (array $a, array $b) => $b['score'] <=> $a['score']);

        return array_column(array_slice($trouvees, 0, self::RESULTATS_MAX), 'adresse');
    }

    /**
     * @param  array<string, string>  $filtres
     * @return list<array{score: float, hameau: bool, adresse: Adresse}> triees par l'ign, la plus probable d'abord
     */
    private function demander(string $recherche, array $filtres = []): array
    {
        $geocodage = config('services.geocodage');

        try {
            $reponse = Http::acceptJson()
                ->withUserAgent('CovoitCampus/1.0 (projet universitaire)')
                ->timeout((int) $geocodage['delai'])
                ->get(rtrim((string) $geocodage['url'], '/').'/search', [
                    'q' => $recherche,
                    'limit' => self::RESULTATS_MAX,
                    'autocomplete' => 1,
                    // a score egal, l'ign prefere les adresses proches de ce point
                    'lat' => $geocodage['latitude'],
                    'lon' => $geocodage['longitude'],
                    ...$filtres,
                ]);
        } catch (ConnectionException $e) {
            // jamais le message de l'erreur : il contient l'adresse cherchee
            Log::warning('API de géocodage de l\'IGN injoignable.');
            throw new AdressesIndisponiblesException($e);
        }

        $lignes = $reponse->json('features');
        if (! $reponse->successful() || ! is_array($lignes)) {
            Log::warning('API de géocodage de l\'IGN : réponse inattendue (HTTP '.$reponse->status().')');
            throw new AdressesIndisponiblesException;
        }

        $resultats = [];
        foreach ($lignes as $ligne) {
            $adresse = self::adresse($ligne);
            if ($adresse !== null) {
                $resultats[] = [
                    'score' => (float) data_get($ligne, 'properties.score', 0),
                    'hameau' => self::estUnHameau($ligne, $recherche),
                    'adresse' => $adresse,
                ];
            }
        }

        return $resultats;
    }

    /**
     * Vrai si l'adresse porte le nom cherche sans etre une commune ni une rue : peut-etre un homonyme d'une ville.
     */
    private static function estUnHameau(mixed $ligne, string $recherche): bool
    {
        if (in_array(data_get($ligne, 'properties.type'), ['municipality', 'housenumber'], true)) {
            return false;
        }
        $nom = Str::lower(Str::ascii((string) data_get($ligne, 'properties.name', '')));

        return str_starts_with($nom, Str::lower(Str::ascii($recherche)))
            && preg_match(self::TYPES_DE_VOIE, $nom) !== 1;
    }

    /**
     * Garde seulement les champs utiles a l'appli.
     *
     * @return Adresse|null null si l'ign n'a pas donne de libelle ou de position
     */
    private static function adresse(mixed $ligne): ?array
    {
        $libelle = data_get($ligne, 'properties.label');
        // geojson : longitude puis latitude
        $longitude = data_get($ligne, 'geometry.coordinates.0');
        $latitude = data_get($ligne, 'geometry.coordinates.1');

        if (! is_string($libelle) || ! is_numeric($latitude) || ! is_numeric($longitude)) {
            return null;
        }

        $codePostal = data_get($ligne, 'properties.postcode');

        return [
            'libelle' => $libelle,
            'ville' => (string) data_get($ligne, 'properties.city', ''),
            'code_postal' => is_string($codePostal) ? $codePostal : null,
            'latitude' => (float) $latitude,
            'longitude' => (float) $longitude,
        ];
    }
}
