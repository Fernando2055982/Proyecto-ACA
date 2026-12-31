<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Database\Query\Builder;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

final class CompanyAccess
{
    public function memberships(User $user): Builder
    {
        return DB::table('membresias_empresa as m')
            ->join('organizaciones as e', 'e.id', '=', 'm.empresa_id')
            ->where('m.usuario_id', $user->getKey())
            ->where('m.activo', true)
            ->where('e.activo', true)
            ->select('e.id', 'e.nombre', 'm.rol');
    }

    public function forRequest(Request $request): object
    {
        $selector = $request->header('X-Empresa-Id');
        if ($selector !== null) {
            abort_unless(preg_match('/\A[a-f0-9]{24}\z/', $selector), 422, 'X-Empresa-Id tiene un formato inválido.');
        }

        if ($request->user()->superadmin) {
            abort_if($selector === null, 422, 'Indica X-Empresa-Id para operar en una empresa.');
            $company = DB::table('organizaciones')->where('id', $selector)->where('activo', true)->first(['id', 'nombre']);
            abort_unless($company, 404, 'Empresa activa no encontrada.');
            $company->rol = 'SUPERADMIN';

            return $company;
        }

        $memberships = $this->memberships($request->user());
        if ($selector !== null) {
            $company = $memberships->where('e.id', $selector)->first();
            abort_unless($company, 403, 'No tienes acceso a esa empresa.');

            return $company;
        }

        $companies = $memberships->limit(2)->get();
        abort_if($companies->isEmpty(), 403, 'No tienes una membresía activa.');
        abort_if($companies->count() > 1, 422, 'Selecciona la empresa con X-Empresa-Id.');

        return $companies->first();
    }
}
