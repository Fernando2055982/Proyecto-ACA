<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

final class ActiveAccount
{
    public function handle(Request $request, Closure $next): Response
    {
        abort_unless(
            DB::table('usuarios')->where('id', $request->user()->getKey())->where('activo', true)->exists(),
            403,
            'La cuenta está desactivada.'
        );

        return $next($request);
    }
}
