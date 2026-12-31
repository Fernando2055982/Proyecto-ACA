<?php

namespace Database\Seeders;

use App\Support\BoardWorkflow;
use App\Support\TaskEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;

final class DatabaseSeeder extends Seeder
{
    public function run(BoardWorkflow $workflow, TaskEvents $events): void
    {
        $password = config('taskflow.demo_password');
        if (!app()->environment(['local', 'testing']) || !is_string($password)
            || strlen($password) < 12 || strlen($password) > 72 || str_contains($password, "\0")) {
            throw new \LogicException('Configura TASKFLOW_DEMO_PASSWORD en un entorno local o de pruebas.');
        }

        DB::transaction(function () use ($workflow, $events, $password): void {
            $passwordHash = Hash::make($password);
            $this->user($this->id(1), 'Superadministración', 'superadmin@taskflow.test', 'ADMIN', $passwordHash, true);
            $fixtures = [
                [101, 11, 12, 201, 'Equipo Andina', 'andina', [
                    ['Preparar el entorno de pruebas', 'LOW', 'DONE'],
                    ['Validar el tablero con Flutter', 'HIGH', 'DOING'],
                    ['Revisar el contrato de asignaciones', 'MEDIUM', 'TODO'],
                ]],
                [102, 21, 22, 202, 'Equipo Costa', 'costa', [
                    ['Ajustar el flujo de revisión', 'URGENT', 'CUSTOM'],
                    ['Organizar la demostración del equipo', 'MEDIUM', 'TODO'],
                    ['Verificar el reporte semanal', 'HIGH', 'DOING'],
                ]],
            ];

            foreach ($fixtures as [$companyNumber, $adminNumber, $collabNumber, $boardNumber, $name, $slug, $tasks]) {
                $company = $this->id($companyNumber);
                $admin = $this->id($adminNumber);
                $collab = $this->id($collabNumber);
                $board = $this->id($boardNumber);
                $this->user($admin, "Admin {$name}", "admin.{$slug}@taskflow.test", 'MANAGER', $passwordHash);
                $this->user($collab, "Colaborador {$name}", "colab.{$slug}@taskflow.test", 'USER', $passwordHash);

                DB::table('organizaciones')->insertOrIgnore([
                    'id' => $company, 'nombre' => $name, 'created_at' => now(), 'updated_at' => now(),
                ]);
                foreach ([$admin => 'ADMIN_EMPRESA', $collab => 'COLABORADOR'] as $member => $role) {
                    DB::table('membresias_empresa')->insertOrIgnore(['empresa_id' => $company, 'usuario_id' => $member, 'rol' => $role]);
                }
                if (!DB::table('tableros')->where('id', $board)->exists()) {
                    $workflow->create($company, $admin, "Kanban {$name}", 'Datos de demostración de TaskFlow.', $board);
                }
                $states = DB::table('estados')->where('tablero_id', $board)->pluck('id', 'tipo');
                foreach ($tasks as $offset => [$title, $priority, $state]) {
                    $task = $this->id($boardNumber * 10 + $offset);
                    if (DB::table('tareas')->where('id', $task)->exists()) {
                        continue;
                    }
                    DB::table('tareas')->insert([
                        'id' => $task, 'titulo' => $title, 'empresa' => $name, 'tablero_id' => $board,
                        'estado_id' => $states[$state], 'creado_por' => $admin, 'prioridad' => $priority,
                        'fecha_limite' => now()->addDays($offset + 2),
                    ]);
                    $events->record($company, $task, $admin, 'task.created', ['demo' => true]);
                    if ($offset !== 0) {
                        DB::table('tareas_responsables')->insert(['tarea_id' => $task, 'usuario_id' => $collab]);
                        $events->record($company, $task, $admin, 'task.assigned', ['despues' => [$collab], 'demo' => true]);
                    }
                }
            }
        });
    }

    private function user(string $id, string $name, string $email, string $role, string $password, bool $superadmin = false): void
    {
        DB::table('usuarios')->insertOrIgnore(['id' => $id, 'rol' => $role, 'activo' => true]);
        DB::table('identidades_usuario')->insertOrIgnore([
            'usuario_id' => $id, 'nombre' => $name, 'email' => $email, 'password' => $password,
            'superadmin' => $superadmin, 'created_at' => now(), 'updated_at' => now(),
        ]);
    }

    private function id(int $value): string
    {
        return str_pad(dechex($value), 24, '0', STR_PAD_LEFT);
    }
}
