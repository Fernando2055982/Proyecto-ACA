<?php

namespace App\Http\Controllers;

use App\Support\CompanyAccess;
use App\Support\TaskAccess;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

final class TaskActivityController
{
    public function __construct(private readonly CompanyAccess $access, private readonly TaskAccess $tasks) {}

    public function history(Request $request, ?string $id = null): JsonResponse
    {
        $actor = $request->user();
        $query = DB::table('historial_tareas');
        if (!$actor->superadmin || $id !== null || $request->hasHeader('X-Empresa-Id')) {
            $company = $this->access->forRequest($request);
            $query->where('empresa_id', $company->id)
                ->whereIn('tarea_id', $this->tasks->visibleTo($company, $actor)->select('t.id'));
            if ($id !== null) {
                $this->tasks->find($company, $actor, $id);
                $query->where('tarea_id', $id);
            }
        }
        $items = $query->orderByDesc('ocurrido_en')->orderByDesc('id')->paginate(30);
        $items->through(function (object $entry) {
            $entry->cambios = json_decode($entry->cambios, true, flags: JSON_THROW_ON_ERROR);

            return $entry;
        });

        return $this->response($items);
    }

    public function notifications(Request $request): JsonResponse
    {
        $company = $this->access->forRequest($request);
        $query = DB::table('notificaciones')->where('usuario_id', $request->user()->getKey())
            ->whereIn('tarea_id', $this->tasks->visibleTo($company, $request->user())->select('t.id'));

        return $this->response($query->orderByDesc('creado_en')->orderByDesc('id')->paginate(30));
    }

    public function reports(Request $request): JsonResponse
    {
        $company = $this->access->forRequest($request);
        $query = $this->tasks->visibleTo($company, $request->user())->join('estados as e', function ($join): void {
            $join->on('e.id', '=', 't.estado_id')->on('e.tablero_id', '=', 't.tablero_id');
        });
        $counts = (clone $query)->selectRaw('e.tipo, COUNT(*) as total')->groupBy('e.tipo')->pluck('total', 'tipo');
        $overdue = $query->whereNotIn('e.tipo', ['DONE', 'ARCHIVED'])->where('t.fecha_limite', '<', now())->count();

        return $this->response(['por_estado' => $counts, 'atrasadas' => $overdue]);
    }

    private function response(mixed $data): JsonResponse
    {
        return response()->json(['success' => true, 'data' => $data]);
    }
}
