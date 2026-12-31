<?php

namespace App\Http\Controllers;

use App\Support\BoardWorkflow;
use App\Support\CompanyAccess;
use App\Support\TaskAccess;
use App\Support\TaskEvents;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

final class TaskController
{
    private const ID = 'regex:/\A[a-f0-9]{24}\z/';
    public function __construct(
        private readonly CompanyAccess $access,
        private readonly TaskAccess $tasks,
        private readonly BoardWorkflow $workflow,
        private readonly TaskEvents $events,
    ) {}

    public function boards(Request $request): JsonResponse
    {
        $company = $this->access->forRequest($request);
        $boards = DB::table('tableros')->where('empresa_id', $company->id);
        if ($company->rol === 'COLABORADOR') {
            $boards->whereIn('id', $this->tasks->visibleTo($company, $request->user())->select('t.tablero_id'));
        }
        $result = $boards->orderBy('nombre')->paginate(30, ['id', 'empresa_id', 'nombre', 'descripcion']);
        $states = DB::table('estados')->whereIn('tablero_id', $result->getCollection()->pluck('id'))
            ->orderBy('orden')->get(['id', 'tablero_id', 'nombre', 'tipo', 'color', 'orden'])->groupBy('tablero_id');
        $result->through(function (object $board) use ($states) {
            $board->estados = $states->get($board->id, []);

            return $board;
        });

        return $this->response($result);
    }

    public function createBoard(Request $request): JsonResponse
    {
        $company = $this->forEditing($request);
        $data = $request->validate(['nombre' => ['required', 'string', 'max:255'], 'descripcion' => ['nullable', 'string', 'max:5000']]);
        $id = $this->workflow->create($company->id, $request->user()->getKey(), $data['nombre'], $data['descripcion'] ?? null);

        return $this->response(['id' => $id, 'empresa_id' => $company->id, 'nombre' => $data['nombre']], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $company = $this->access->forRequest($request);
        $data = $request->validate([
            'tablero_id' => ['sometimes', self::ID],
            'estado_id' => ['sometimes', self::ID],
            'prioridad' => ['sometimes', Rule::in(['LOW', 'MEDIUM', 'HIGH', 'URGENT'])],
            'por_pagina' => ['sometimes', 'integer', 'between:1,100'],
        ]);
        return $this->response($this->tasks->paginate($company, $request->user(), $data));
    }

    public function store(Request $request): JsonResponse
    {
        $company = $this->forEditing($request);
        $data = $this->taskData($request, true);
        $board = DB::table('tableros')->where('id', $data['tablero_id'])->where('empresa_id', $company->id)->first();
        abort_unless($board, 404, 'Tablero no encontrado.');
        $state = DB::table('estados')->where('tablero_id', $board->id)->where('por_defecto', true)->orderBy('orden')->value('id');
        abort_unless($state, 409, 'El tablero requiere un estado inicial.');
        $this->ensureDates($data['fecha_inicio'] ?? null, $data['fecha_limite'] ?? null);

        $id = bin2hex(random_bytes(12));
        DB::transaction(function () use ($data, $board, $company, $request, $id, $state): void {
            DB::table('tareas')->insert($data + [
                'id' => $id, 'estado_id' => $state, 'empresa' => $company->nombre,
                'creado_por' => $request->user()->getKey(),
            ]);
            $this->events->record($company->id, $id, $request->user()->getKey(), 'task.created', [
                'despues' => ['tablero_id' => $board->id, 'estado_id' => $state] + $data,
            ]);
        });

        return $this->response($this->tasks->find($company, $request->user(), $id), 201);
    }

    public function show(Request $request, string $id): JsonResponse
    {
        $company = $this->access->forRequest($request);
        $task = $this->tasks->find($company, $request->user(), $id);
        $task->responsables = DB::table('tareas_responsables')->where('tarea_id', $id)->pluck('usuario_id');
        $task->comentarios = DB::table('comentarios')->where('tarea_id', $id)->orderByDesc('creado_en')
            ->orderBy('id')->paginate(30, ['id', 'usuario_id', 'texto', 'creado_en'], 'pagina_comentarios');

        return $this->response($task);
    }

    public function update(Request $request, string $id): JsonResponse
    {
        $company = $this->forEditing($request);
        $data = $this->taskData($request, false);
        if (!$data) {
            return $this->response($this->tasks->find($company, $request->user(), $id));
        }

        DB::transaction(function () use ($company, $request, $id, $data): void {
            $task = $this->tasks->find($company, $request->user(), $id, lock: true);
            $this->ensureDates(
                array_key_exists('fecha_inicio', $data) ? $data['fecha_inicio'] : $task->fecha_inicio,
                array_key_exists('fecha_limite', $data) ? $data['fecha_limite'] : $task->fecha_limite
            );
            $before = array_intersect_key((array) $task, $data);
            if ($before != $data) {
                DB::table('tareas')->where('id', $id)->update($data);
                $this->events->record($company->id, $id, $request->user()->getKey(), 'task.updated', [
                    'antes' => $before, 'despues' => $data,
                ]);
            }
        });

        return $this->response($this->tasks->find($company, $request->user(), $id));
    }

    public function changeStatus(Request $request, string $id): JsonResponse
    {
        $company = $this->access->forRequest($request);
        abort_if($company->rol === 'SUPERADMIN', 403);
        $data = $request->validate(['estado_id' => ['required', self::ID]]);

        DB::transaction(function () use ($company, $request, $id, $data): void {
            $task = $this->tasks->find($company, $request->user(), $id, lock: true);
            $target = DB::table('estados')->where('tablero_id', $task->tablero_id)->find($data['estado_id']);
            abort_unless($target, 422, 'El estado debe pertenecer al mismo tablero.');
            if ($target->id === $task->estado_id) {
                return;
            }
            $current = DB::table('estados')->where('tablero_id', $task->tablero_id)->where('id', $task->estado_id)->value('tipo');
            abort_if($target->tipo === 'DONE' && $company->rol !== 'ADMIN_EMPRESA', 403, 'Un administrador debe aprobar la tarea.');
            abort_unless(in_array($target->tipo, BoardWorkflow::TRANSITIONS[$current] ?? [], true), 409, 'Transición de estado no permitida.');
            $event = $target->tipo === 'DONE' ? 'task.completed' : 'task.status_changed';
            $this->writeStatus($company, $request, $task, $target->id, $event);
        });

        return $this->response($this->tasks->find($company, $request->user(), $id));
    }

    public function archive(Request $request, string $id): JsonResponse
    {
        $company = $this->forEditing($request);
        DB::transaction(function () use ($company, $request, $id): void {
            $task = $this->tasks->find($company, $request->user(), $id, lock: true);
            $archive = DB::table('estados')->where('tablero_id', $task->tablero_id)
                ->where('tipo', 'ARCHIVED')->orderBy('orden')->value('id');
            abort_unless($archive, 409, 'El tablero requiere un estado de archivo.');
            if ($task->estado_id !== $archive) {
                $this->writeStatus($company, $request, $task, $archive, 'task.archived');
            }
        });

        return $this->response($this->tasks->find($company, $request->user(), $id));
    }

    public function assign(Request $request, string $id): JsonResponse
    {
        $company = $this->forEditing($request);
        $user = $request->validate(['usuario_id' => ['required', self::ID]])['usuario_id'];
        DB::transaction(function () use ($company, $request, $id, $user): void {
            $this->tasks->find($company, $request->user(), $id, lock: true);
            $eligible = DB::table('membresias_empresa as m')->join('usuarios as u', 'u.id', '=', 'm.usuario_id')
                ->where(['m.empresa_id' => $company->id, 'm.usuario_id' => $user, 'm.activo' => true, 'u.activo' => true])
                ->lockForUpdate()->first(['m.usuario_id']);
            abort_unless($eligible, 422, 'El responsable debe tener una membresía activa en esta empresa.');
            $assigned = DB::table('tareas_responsables')->where('tarea_id', $id);
            $before = (clone $assigned)->pluck('usuario_id')->all();
            if ($before === [$user]) {
                return;
            }
            $assigned->delete();
            DB::table('tareas_responsables')->insert(['tarea_id' => $id, 'usuario_id' => $user]);
            $this->events->record($company->id, $id, $request->user()->getKey(), 'task.assigned', [
                'antes' => $before, 'despues' => [$user],
            ]);
        });

        return $this->response(['tarea_id' => $id, 'usuario_id' => $user]);
    }

    public function comment(Request $request, string $id): JsonResponse
    {
        $company = $this->access->forRequest($request);
        abort_if($company->rol === 'SUPERADMIN', 403);
        $text = $request->validate(['texto' => ['required', 'string', 'max:4000']])['texto'];
        $comment = [
            'id' => bin2hex(random_bytes(12)), 'tarea_id' => $id, 'usuario_id' => $request->user()->getKey(), 'texto' => $text,
        ];
        DB::transaction(function () use ($company, $request, $id, $comment): void {
            $this->tasks->find($company, $request->user(), $id, lock: true);
            DB::table('comentarios')->insert($comment);
            $this->events->record($company->id, $id, $comment['usuario_id'], 'task.commented', ['comentario_id' => $comment['id']]);
        });

        return $this->response(DB::table('comentarios')->find($comment['id']), 201);
    }

    private function forEditing(Request $request): object
    {
        $company = $this->access->forRequest($request);
        abort_unless($company->rol === 'ADMIN_EMPRESA', 403);

        return $company;
    }

    private function taskData(Request $request, bool $new): array
    {
        $data = $request->validate([
            'tablero_id' => $new ? ['required', self::ID] : ['missing'],
            'titulo' => [$new ? 'required' : 'sometimes', 'filled', 'string', 'max:500'],
            'descripcion' => ['sometimes', 'nullable', 'string', 'max:10000'],
            'prioridad' => ['sometimes', Rule::in(['LOW', 'MEDIUM', 'HIGH', 'URGENT'])],
            'fecha_inicio' => ['sometimes', 'nullable', 'date'],
            'fecha_limite' => ['sometimes', 'nullable', 'date'],
        ]);
        foreach (['fecha_inicio', 'fecha_limite'] as $field) {
            if (isset($data[$field])) {
                $data[$field] = CarbonImmutable::parse($data[$field])->utc()->format('Y-m-d H:i:s.v');
            }
        }

        return $data;
    }

    private function ensureDates(?string $start, ?string $due): void
    {
        if ($start !== null && $due !== null && CarbonImmutable::parse($start)->gt(CarbonImmutable::parse($due))) {
            throw ValidationException::withMessages(['fecha_limite' => 'La fecha límite debe ser igual o posterior al inicio.']);
        }
    }

    private function writeStatus(object $company, Request $request, object $task, string $target, string $event): void
    {
        DB::table('tareas')->where('id', $task->id)->update(['estado_id' => $target]);
        DB::table('eventos_estado')->insert([
            'id' => bin2hex(random_bytes(12)), 'tarea_id' => $task->id, 'tablero_id' => $task->tablero_id,
            'usuario_id' => $request->user()->getKey(), 'estado_origen_id' => $task->estado_id,
            'estado_destino_id' => $target, 'ocurrido_en' => now()->format('Y-m-d H:i:s.v'),
        ]);
        $this->events->record($company->id, $task->id, $request->user()->getKey(), $event, [
            'antes' => ['estado_id' => $task->estado_id], 'despues' => ['estado_id' => $target],
        ]);
    }

    private function response(mixed $data, int $status = 200): JsonResponse
    {
        return response()->json(['success' => true, 'data' => $data], $status);
    }
}
