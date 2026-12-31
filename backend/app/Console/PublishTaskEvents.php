<?php

namespace App\Console;

use Carbon\CarbonImmutable;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use PhpMqtt\Client\ConnectionSettings;
use PhpMqtt\Client\MqttClient;
use Throwable;

final class PublishTaskEvents extends Command
{
    protected $signature = 'taskflow:publicar-eventos {--continuo : Mantiene activo el publicador de eventos}';
    protected $description = 'Publica los eventos confirmados de TaskFlow en el broker MQTT';

    public function handle(): int
    {
        $config = config('taskflow.mqtt');
        if (!$config['host'] || !$config['username'] || !$config['password']) {
            $this->error('Configura el servidor y las credenciales MQTT del publicador.');

            return self::FAILURE;
        }
        if (!$config['tls'] && !in_array($config['host'], ['localhost', '127.0.0.1', '::1'], true)) {
            $this->error('El broker remoto requiere TLS.');

            return self::FAILURE;
        }

        if (!$this->option('continuo')) {
            return $this->publishBatch($config);
        }

        while (true) {
            $this->publishBatch($config);
            sleep(5);
        }
    }

    private function publishBatch(array $config): int
    {
        $lock = Cache::lock('taskflow.publicador-mqtt', 300);
        if (!$lock->get()) {
            return self::SUCCESS;
        }

        try {
            return $this->publish($config);
        } catch (Throwable $exception) {
            report($exception);
            $this->error('Falló la publicación. Los eventos pendientes se conservan para reintento.');

            return self::FAILURE;
        } finally {
            $lock->release();
        }
    }

    private function publish(array $config): int
    {
        $events = DB::table('salida_mqtt as s')
            ->join('historial_tareas as h', 'h.id', '=', 's.evento_id')
            ->whereNull('s.publicado_en')->whereNull('s.descartado_en')
            ->orderBy('h.ocurrido_en')->orderBy('h.id')->limit(25)
            ->get(['s.usuario_id', 's.evento_id', 'h.empresa_id', 'h.tarea_id', 'h.evento', 'h.ocurrido_en']);
        if ($events->isEmpty()) {
            if (!$this->option('continuo')) {
                $this->line('Sin eventos pendientes.');
            }

            return self::SUCCESS;
        }

        $client = new MqttClient($config['host'], $config['port'], 'taskflow-'.bin2hex(random_bytes(6)), MqttClient::MQTT_3_1_1);
        $settings = (new ConnectionSettings())
            ->setUsername($config['username'])->setPassword($config['password'])
            ->setConnectTimeout(5)->setSocketTimeout(5)->setUseTls($config['tls'])
            ->setTlsVerifyPeer(true)->setTlsVerifyPeerName(true);
        $client->connect($settings, true);
        $count = 0;

        try {
            foreach ($events as $event) {
                $row = DB::table('salida_mqtt')->where(['evento_id' => $event->evento_id, 'usuario_id' => $event->usuario_id]);
                if (!$this->canReceive($event)) {
                    $row->update(['descartado_en' => now()]);
                    continue;
                }
                $topic = "taskflow/empresa/{$event->empresa_id}/usuario/{$event->usuario_id}";
                $body = json_encode([
                    'id' => $event->evento_id,
                    'evento' => $event->evento,
                    'empresa_id' => $event->empresa_id,
                    'tarea_id' => $event->tarea_id,
                    'ocurrido_en' => CarbonImmutable::parse($event->ocurrido_en, 'UTC')->toISOString(),
                ], JSON_THROW_ON_ERROR);
                $client->publish($topic, $body, MqttClient::QOS_AT_LEAST_ONCE, false);
                $start = microtime(true);
                $client->loop(true, true, 5);
                if (microtime(true) - $start >= 5) {
                    throw new \RuntimeException('El broker no confirmó la publicación dentro del plazo.');
                }
                $row->update(['publicado_en' => now()]);
                $count++;
            }
        } finally {
            $client->disconnect();
        }

        $this->info("Eventos publicados: {$count}");

        return self::SUCCESS;
    }

    private function canReceive(object $event): bool
    {
        return DB::table('membresias_empresa as m')
            ->join('organizaciones as e', 'e.id', '=', 'm.empresa_id')
            ->join('usuarios as u', 'u.id', '=', 'm.usuario_id')
            ->where([
                'm.empresa_id' => $event->empresa_id, 'm.usuario_id' => $event->usuario_id,
                'm.activo' => true, 'e.activo' => true, 'u.activo' => true,
            ])
            ->where(fn ($query) => $query->where('m.rol', 'ADMIN_EMPRESA')->orWhereExists(
                fn ($responsible) => $responsible->selectRaw('1')->from('tareas_responsables as a')
                    ->where('a.tarea_id', $event->tarea_id)->whereColumn('a.usuario_id', 'm.usuario_id')
            ))->exists();
    }
}
