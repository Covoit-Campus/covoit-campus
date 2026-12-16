<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Debut d'adresse saisi dans l'appli (GET /api/v1/adresses?q=, TS21).
 */
class SuggererAdressesRequest extends FormRequest
{
    // pas d'appel a l'IGN avant 3 caracteres (ecoconception, CGT V2 partie 3.5)
    const LONGUEUR_MIN = 3;

    // limite de l'API de l'IGN
    const LONGUEUR_MAX = 200;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Espaces en trop retires avant la verification : « 12   rue » et « 12 rue » sont la meme recherche.
     */
    protected function prepareForValidation(): void
    {
        $q = $this->input('q');
        if (is_string($q)) {
            $this->merge(['q' => trim((string) preg_replace('/\s+/u', ' ', $q))]);
        }
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            // Debut de l'adresse, qui commence par une lettre ou un chiffre (regle de l'IGN).
            'q' => ['required', 'string', 'min:'.self::LONGUEUR_MIN, 'max:'.self::LONGUEUR_MAX, 'regex:/^[\pL\pN]/u'],
        ];
    }

    /**
     * @return array<string, string>
     */
    public function messages(): array
    {
        return [
            'q.required' => 'Saisissez une adresse.',
            'q.string' => 'L\'adresse doit être un texte.',
            'q.min' => 'Saisissez au moins '.self::LONGUEUR_MIN.' caractères.',
            'q.max' => 'L\'adresse ne doit pas dépasser '.self::LONGUEUR_MAX.' caractères.',
            'q.regex' => 'L\'adresse doit commencer par une lettre ou un chiffre.',
        ];
    }
}
