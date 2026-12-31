<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

final class User extends Authenticatable
{
    use HasApiTokens;

    protected $table = 'identidades_usuario';
    protected $primaryKey = 'usuario_id';
    protected $keyType = 'string';
    public $incrementing = false;
    protected $hidden = ['password'];
    protected $casts = ['superadmin' => 'boolean'];
}
