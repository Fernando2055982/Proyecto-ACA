<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        $ddl = file_get_contents(database_path('schema/modelo-base-datos.sql'));
        $ddl = preg_replace('/^\h*--.*$/m', '', $ddl);

        DB::statement('SET SESSION FOREIGN_KEY_CHECKS = 0');
        try {
            foreach (explode(';', $ddl) as $statement) {
                $statement = trim($statement);
                if (preg_match('/^CREATE TABLE ([a-z_]+)\s*\(/', $statement, $table) && !Schema::hasTable($table[1])) {
                    DB::unprepared($statement);
                }
            }
        } finally {
            DB::statement('SET SESSION FOREIGN_KEY_CHECKS = 1');
        }
    }

    public function down(): void
    {
        // El esquema de referencia también puede haber sido importado por el equipo de datos.
    }
};
