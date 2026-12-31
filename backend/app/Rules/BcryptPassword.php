<?php

namespace App\Rules;

use Closure;
use Illuminate\Contracts\Validation\ValidationRule;

final class BcryptPassword implements ValidationRule
{
    public function validate(string $attribute, mixed $value, Closure $fail): void
    {
        if (!is_string($value) || strlen($value) > 72 || str_contains($value, "\0")) {
            $fail('La contraseña debe ocupar hasta 72 bytes y no puede contener caracteres nulos.');
        }
    }
}
