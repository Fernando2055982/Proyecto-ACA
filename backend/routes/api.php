<?php

use App\Http\Controllers\AccessController;
use App\Http\Controllers\TaskActivityController;
use App\Http\Controllers\TaskController;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/salud', function () {
    DB::table('organizaciones')->limit(1)->get(['id']);

    $status = ['status' => 'ok', 'servicio' => 'taskflow'];
    if (app()->environment('testing') && DB::connection()->getDatabaseName() === 'sistema_tareas_pruebas') {
        $status['pruebas'] = true;
    }

    return response()->json($status);
});

Route::post('/login', [AccessController::class, 'login'])->middleware('throttle:10,1');
Route::pattern('id', '[a-f0-9]{24}');

Route::middleware(['auth:sanctum', 'active.account'])->group(function (): void {
    Route::post('/logout', [AccessController::class, 'logout']);
    Route::get('/me', [AccessController::class, 'me']);
    Route::get('/empresas', [AccessController::class, 'companies']);
    Route::post('/empresas', [AccessController::class, 'createCompany']);
    Route::patch('/empresas/{id}', [AccessController::class, 'updateCompany']);
    Route::get('/usuarios', [AccessController::class, 'users']);
    Route::post('/usuarios', [AccessController::class, 'createUser']);
    Route::patch('/usuarios/{id}', [AccessController::class, 'updateUser']);
    Route::get('/tableros', [TaskController::class, 'boards']);
    Route::post('/tableros', [TaskController::class, 'createBoard']);
    Route::get('/tareas', [TaskController::class, 'index']);
    Route::post('/tareas', [TaskController::class, 'store']);
    Route::get('/tareas/{id}', [TaskController::class, 'show']);
    Route::match(['put', 'patch'], '/tareas/{id}', [TaskController::class, 'update']);
    Route::delete('/tareas/{id}', [TaskController::class, 'archive']);
    Route::patch('/tareas/{id}/estado', [TaskController::class, 'changeStatus']);
    Route::post('/tareas/{id}/asignaciones', [TaskController::class, 'assign']);
    Route::post('/tareas/{id}/comentarios', [TaskController::class, 'comment']);
    Route::get('/tareas/{id}/historial', [TaskActivityController::class, 'history']);
    Route::get('/historial', [TaskActivityController::class, 'history']);
    Route::get('/notificaciones', [TaskActivityController::class, 'notifications']);
    Route::get('/reportes', [TaskActivityController::class, 'reports']);
});
