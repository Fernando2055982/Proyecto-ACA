<?php

namespace App\Support;

use Illuminate\Support\Facades\DB;

final class TaskEvents
{
    /**
     * Se invoca dentro de la transacción que modifica la tarea.
     */
    public function record(string $company, string $task, string $actor, string $type, array $changes): void
    {
        $event = bin2hex(random_bytes(12));
        DB::table('historial_tareas')->insert([
            'id' => $event,
            'empresa_id' => $company,
            'tarea_id' => $task,
            'usuario_id' => $actor,
            'evento' => $type,
            'cambios' => json_encode($changes, JSON_THROW_ON_ERROR),
            'ocurrido_en' => now()->format('Y-m-d H:i:s.v'),
        ]);

        $assignees = DB::table('tareas_responsables')->where('tarea_id', $task)->pluck('usuario_id');
        $recipients = DB::table('membresias_empresa as m')
            ->join('usuarios as u', 'u.id', '=', 'm.usuario_id')
            ->where('m.empresa_id', $company)
            ->where('m.activo', true)
            ->where('u.activo', true)
            ->where(fn ($query) => $query->where('m.rol', 'ADMIN_EMPRESA')->orWhereIn('m.usuario_id', $assignees))
            ->pluck('m.usuario_id');

        foreach ($recipients as $recipient) {
            DB::table('salida_mqtt')->insert(['evento_id' => $event, 'usuario_id' => $recipient]);
        }

        $notification = match ($type) {
            'task.assigned' => 'TAREA_ASIGNADA',
            'task.status_changed', 'task.completed', 'task.archived' => 'TAREA_MOVIDA',
            default => null,
        };
        if ($notification === null) {
            return;
        }

        $board = DB::table('tareas')->where('id', $task)->value('tablero_id');
        $notified = $type === 'task.assigned' ? $assignees->intersect($recipients) : $recipients;
        foreach ($notified->reject(fn ($recipient) => $recipient === $actor) as $recipient) {
            DB::table('notificaciones')->insert([
                'id' => bin2hex(random_bytes(12)), 'usuario_id' => $recipient, 'tablero_id' => $board,
                'tarea_id' => $task, 'tipo_notificacion' => $notification,
            ]);
        }
    }
}
