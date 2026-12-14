<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Donnees envoyees par l'appli pour recuperer son jeton apres Keycloak.
 */
class EchangeCodeRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            // le code recu dans le deep link covoitcampus://auth?code=...
            'code' => ['required', 'string', 'max:255'],
            // nom de l'appareil (ex : "Pixel 7"), un seul jeton par appareil
            'appareil' => ['sometimes', 'string', 'max:100'],
        ];
    }
}
