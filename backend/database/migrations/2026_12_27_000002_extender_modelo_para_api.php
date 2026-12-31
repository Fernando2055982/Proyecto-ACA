<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $this->createIfMissing('organizaciones', function (Blueprint $table): void {
            $table->char('id', 24)->primary();
            $table->string('nombre')->unique();
            $table->boolean('activo')->default(true);
            $table->timestamps(3);
        });

        $this->createIfMissing('identidades_usuario', function (Blueprint $table): void {
            $table->char('usuario_id', 24)->primary();
            $table->foreign('usuario_id')->references('id')->on('usuarios');
            $table->string('nombre');
            $table->string('email')->unique();
            $table->string('password');
            $table->boolean('superadmin')->default(false);
            $table->timestamps(3);
        });

        $this->createIfMissing('membresias_empresa', function (Blueprint $table): void {
            $table->char('empresa_id', 24);
            $table->char('usuario_id', 24);
            $table->enum('rol', ['ADMIN_EMPRESA', 'COLABORADOR']);
            $table->boolean('activo')->default(true);
            $table->primary(['empresa_id', 'usuario_id']);
            $table->index(['usuario_id', 'activo']);
            $table->foreign('empresa_id')->references('id')->on('organizaciones');
        });

        if (!collect(Schema::getForeignKeys('membresias_empresa'))->contains('name', 'membresias_empresa_usuario_id_foreign')) {
            Schema::table('membresias_empresa', function (Blueprint $table): void {
                $table->foreign('usuario_id')->references('usuario_id')->on('identidades_usuario');
            });
        }
        if (!Schema::hasColumn('tableros', 'empresa_id')) {
            Schema::table('tableros', function (Blueprint $table): void {
                $table->char('empresa_id', 24)->nullable();
                $table->foreign('empresa_id')->references('id')->on('organizaciones');
            });
        }
        DB::statement("ALTER TABLE tareas MODIFY prioridad ENUM('LOW','MEDIUM','HIGH','URGENT') NOT NULL DEFAULT 'MEDIUM'");

        $this->createIfMissing('personal_access_tokens', function (Blueprint $table): void {
            $table->id();
            $table->string('tokenable_type');
            $table->char('tokenable_id', 24);
            $table->index(['tokenable_type', 'tokenable_id'], 'tokens_propietario');
            $table->string('name');
            $table->string('token', 64)->unique();
            $table->text('abilities')->nullable();
            $table->timestamp('last_used_at')->nullable();
            $table->timestamp('expires_at')->nullable()->index();
            $table->timestamps();
        });

        $this->createIfMissing('historial_tareas', function (Blueprint $table): void {
            $table->char('id', 24)->primary();
            $table->char('empresa_id', 24);
            $table->char('tarea_id', 24);
            $table->char('usuario_id', 24);
            $table->string('evento', 50);
            $table->json('cambios');
            $table->dateTime('ocurrido_en', 3);
            $table->index(['empresa_id', 'ocurrido_en', 'id']);
            $table->index(['tarea_id', 'ocurrido_en', 'id']);
            $table->foreign('empresa_id')->references('id')->on('organizaciones');
            $table->foreign('tarea_id')->references('id')->on('tareas');
            $table->foreign('usuario_id')->references('id')->on('usuarios');
        });

        $this->createIfMissing('salida_mqtt', function (Blueprint $table): void {
            $table->char('evento_id', 24);
            $table->char('usuario_id', 24);
            $table->dateTime('publicado_en', 3)->nullable();
            $table->dateTime('descartado_en', 3)->nullable();
            $table->primary(['evento_id', 'usuario_id']);
            $table->index(['publicado_en', 'descartado_en']);
            $table->foreign('evento_id')->references('id')->on('historial_tareas');
            $table->foreign('usuario_id')->references('id')->on('usuarios');
        });
    }

    private function createIfMissing(string $name, Closure $definition): void
    {
        if (!Schema::hasTable($name)) {
            Schema::create($name, $definition);
        }
    }

    public function down(): void
    {
        if (DB::table('tareas')->where('prioridad', 'URGENT')->exists()) {
            throw new LogicException('Reclasifica las tareas urgentes antes de revertir esta migración.');
        }

        Schema::dropIfExists('salida_mqtt');
        Schema::dropIfExists('historial_tareas');
        Schema::dropIfExists('personal_access_tokens');
        DB::statement("ALTER TABLE tareas MODIFY prioridad ENUM('LOW','MEDIUM','HIGH') NOT NULL DEFAULT 'MEDIUM'");
        Schema::table('tableros', function (Blueprint $table): void {
            $table->dropForeign(['empresa_id']);
            $table->dropColumn('empresa_id');
        });
        Schema::dropIfExists('membresias_empresa');
        Schema::dropIfExists('identidades_usuario');
        Schema::dropIfExists('organizaciones');
    }
};
