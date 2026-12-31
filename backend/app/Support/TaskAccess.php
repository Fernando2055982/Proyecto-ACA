<?php

namespace App\Support;

use App\Models\User;
use Illuminate\Contracts\Pagination\LengthAwarePaginator;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

final class TaskAccess
{
    private const COLUMNS = [
        't.id', 't.tablero_id', 't.estado_id', 'b.empresa_id', 't.titulo', 't.descripcion',
        't.prioridad', 't.fecha_inicio', 't.fecha_limite', 't.creado_por', 't.creado_en', 't.actualizado_en',
    ];

    public function visibleTo(object $company, User $user): Builder
    {
        $query = DB::table('tareas as t')->join('tableros as b', 'b.id', '=', 't.tablero_id')->where('b.empresa_id', $company->id);
        if ($company->rol === 'COLABORADOR') {
            $query->whereExists(fn (Builder $assigned) => $assigned->selectRaw('1')
                ->from('tareas_responsables as a')->whereColumn('a.tarea_id', 't.id')
                ->where('a.usuario_id', $user->getKey()));
        }

        return $query;
    }

    public function find(object $company, User $user, string $id, bool $lock = false): object
    {
        $query = $this->visibleTo($company, $user)->where('t.id', $id);
        $task = ($lock ? $query->lockForUpdate() : $query)->first(self::COLUMNS);
        abort_unless($task, 404, 'Tarea no encontrada.');

        return $task;
    }

    public function paginate(object $company, User $user, array $filters): LengthAwarePaginator
    {
        $query = $this->visibleTo($company, $user);
        foreach (['tablero_id', 'estado_id', 'prioridad'] as $field) {
            if (isset($filters[$field])) {
                $query->where('t.'.$field, $filters[$field]);
            }
        }

        return $query->orderByDesc('t.creado_en')->orderBy('t.id')->paginate($filters['por_pagina'] ?? 30, self::COLUMNS);
    }
}
