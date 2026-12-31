<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

final class BoardWorkflow
{
    public const TRANSITIONS = [
        'TODO' => ['DOING'],
        'DOING' => ['TODO', 'CUSTOM'],
        'CUSTOM' => ['DOING', 'DONE'],
        'DONE' => [],
        'ARCHIVED' => [],
    ];

    public function create(string $company, string $owner, string $name, ?string $description = null, ?string $id = null): string
    {
        $id ??= bin2hex(random_bytes(12));

        DB::transaction(function () use ($id, $company, $owner, $name, $description): void {
            DB::table('tableros')->insert([
                'id' => $id, 'empresa_id' => $company, 'propietario_id' => $owner,
                'nombre' => $name, 'descripcion' => $description,
            ]);
            $states = [
                ['Pendiente', 'TODO', '#64748B'],
                ['En progreso', 'DOING', '#2563EB'],
                ['En revisión', 'CUSTOM', '#A16207'],
                ['Completada', 'DONE', '#15803D'],
                ['Cancelada o archivada', 'ARCHIVED', '#475569'],
            ];
            foreach ($states as $order => [$title, $type, $color]) {
                DB::table('estados')->insert([
                    'id' => bin2hex(random_bytes(12)), 'tablero_id' => $id, 'nombre' => $title,
                    'tipo' => $type, 'color' => $color, 'orden' => $order, 'por_defecto' => $order === 0,
                    'creado_por' => $owner,
                ]);
            }
        });

        return $id;
    }
}
