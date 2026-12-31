<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Rules\BcryptPassword;
use App\Support\CompanyAccess;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

final class AccessController
{
    public function __construct(private readonly CompanyAccess $access) {}

    public function login(Request $request): JsonResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'email', 'max:255'],
            'password' => ['bail', 'required', 'string', new BcryptPassword],
        ]);

        $user = User::query()->where('email', Str::lower($credentials['email']))->first();
        if (!$user) {
            // Keep password verification work comparable for unknown and known accounts.
            Hash::make($credentials['password']);
        }
        if (!$user || !Hash::check($credentials['password'], $user->password)
            || !DB::table('usuarios')->where('id', $user->getKey())->where('activo', true)->exists()) {
            throw ValidationException::withMessages(['email' => 'Credenciales inválidas o cuenta desactivada.']);
        }
        abort_unless($user->superadmin || $this->access->memberships($user)->exists(), 403, 'No tienes una membresía activa.');

        $expires = now()->addHours(8);
        $token = $user->createToken('taskflow', ['*'], $expires);

        return $this->response([
            'token' => $token->plainTextToken,
            'token_type' => 'Bearer',
            'expira_en' => $expires->toISOString(),
            'usuario' => $this->profile($user),
        ])->header('Cache-Control', 'no-store');
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return $this->response(null);
    }

    public function me(Request $request): JsonResponse
    {
        return $this->response($this->profile($request->user()));
    }

    public function companies(Request $request): JsonResponse
    {
        $rows = $request->user()->superadmin
            ? DB::table('organizaciones')->orderBy('nombre')->paginate(30)
            : $this->access->memberships($request->user())->orderBy('e.nombre')->paginate(30);

        return $this->response($rows);
    }

    public function createCompany(Request $request): JsonResponse
    {
        abort_unless($request->user()->superadmin, 403);
        $company = $request->validate(['nombre' => ['required', 'string', 'max:255', 'unique:organizaciones,nombre']]);
        $company += ['id' => bin2hex(random_bytes(12)), 'activo' => true, 'created_at' => now(), 'updated_at' => now()];
        DB::table('organizaciones')->insert($company);

        return $this->response($company, 201);
    }

    public function updateCompany(Request $request, string $id): JsonResponse
    {
        abort_unless($request->user()->superadmin, 403);
        abort_unless(DB::table('organizaciones')->where('id', $id)->exists(), 404);
        $data = $request->validate([
            'nombre' => ['sometimes', 'required', 'string', 'max:255', Rule::unique('organizaciones')->ignore($id)],
            'activo' => ['sometimes', 'boolean'],
        ]);
        DB::table('organizaciones')->where('id', $id)->update($data + ['updated_at' => now()]);

        return $this->response(DB::table('organizaciones')->find($id));
    }

    public function users(Request $request): JsonResponse
    {
        $company = $this->forManagement($request);

        return $this->response(DB::table('membresias_empresa as m')
            ->join('identidades_usuario as i', 'i.usuario_id', '=', 'm.usuario_id')
            ->join('usuarios as u', 'u.id', '=', 'm.usuario_id')
            ->where('m.empresa_id', $company->id)
            ->select('i.usuario_id as id', 'i.nombre', 'i.email', 'm.rol', 'm.activo', 'u.activo as cuenta_activa')
            ->orderBy('i.nombre')->paginate(30));
    }

    public function createUser(Request $request): JsonResponse
    {
        $company = $this->forManagement($request);
        $data = $request->validate([
            'nombre' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:identidades_usuario,email'],
            'password' => ['bail', 'required', 'string', 'min:12', new BcryptPassword],
            'rol' => ['sometimes', Rule::in($company->rol === 'SUPERADMIN'
                ? ['ADMIN_EMPRESA', 'COLABORADOR'] : ['COLABORADOR'])],
        ]);
        $id = bin2hex(random_bytes(12));
        $role = $data['rol'] ?? 'COLABORADOR';

        DB::transaction(function () use ($id, $company, $data, $role): void {
            DB::table('usuarios')->insert(['id' => $id, 'rol' => $role === 'ADMIN_EMPRESA' ? 'MANAGER' : 'USER', 'activo' => true]);
            DB::table('identidades_usuario')->insert([
                'usuario_id' => $id,
                'nombre' => $data['nombre'],
                'email' => Str::lower($data['email']),
                'password' => Hash::make($data['password']),
                'created_at' => now(),
                'updated_at' => now(),
            ]);
            DB::table('membresias_empresa')->insert([
                'empresa_id' => $company->id, 'usuario_id' => $id, 'rol' => $role, 'activo' => true,
            ]);
        });

        return $this->response(['id' => $id, 'nombre' => $data['nombre'], 'email' => Str::lower($data['email']), 'rol' => $role], 201);
    }

    public function updateUser(Request $request, string $id): JsonResponse
    {
        $company = $this->forManagement($request);
        $data = $request->validate([
            'activo' => ['required', 'boolean'],
            'rol' => ['sometimes', Rule::in(['ADMIN_EMPRESA', 'COLABORADOR'])],
        ]);

        $membership = DB::transaction(function () use ($company, $id, $data) {
            $member = DB::table('membresias_empresa')->where(['empresa_id' => $company->id, 'usuario_id' => $id]);
            $current = (clone $member)->lockForUpdate()->first();
            abort_unless($current, 404);
            abort_if($company->rol !== 'SUPERADMIN' && ($current->rol !== 'COLABORADOR' || isset($data['rol'])), 403);
            $member->update($data);

            return $member->first();
        });

        return $this->response($membership);
    }

    private function forManagement(Request $request): object
    {
        $company = $this->access->forRequest($request);
        abort_if($company->rol === 'COLABORADOR', 403);

        return $company;
    }

    private function profile(User $user): array
    {
        return [
            'id' => $user->getKey(),
            'nombre' => $user->nombre,
            'email' => $user->email,
            'superadmin' => $user->superadmin,
            'empresas' => $this->access->memberships($user)->orderBy('e.nombre')->get(),
        ];
    }

    private function response(mixed $data, int $status = 200): JsonResponse
    {
        return response()->json(['success' => true, 'data' => $data], $status);
    }
}
