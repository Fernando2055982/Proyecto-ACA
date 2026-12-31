# TaskFlow · Mosquitto y pruebas locales

## Arranque en este PC

Abre PowerShell en la raíz de `Proyecto-ACA` y ejecuta el lanzador.

```powershell
.\Iniciar-TaskFlow.ps1 -SoloBackend
```

El lanzador reutiliza la configuración local de Mosquitto en
`../taskflow-backend/.local/mqtt` e inicia el publicador. En otro entorno,
configura un broker con autenticación y permisos sobre los tópicos. Rellena
las variables `MQTT_*` de `.env` y ejecuta
`php artisan taskflow:publicar-eventos --continuo` desde `backend`.

## Conexión para Flutter

| Dato | Valor |
| --- | --- |
| Frontend web de TaskFlow | http://localhost:8080 |
| API REST | http://127.0.0.1:8010/api |
| MQTT para Flutter Web | `ws://127.0.0.1:9001/mqtt` |
| MQTT TCP para Laravel | `127.0.0.1:1883` |
| Entrega | QoS 1, sin retención |
| Tópico | `taskflow/empresa/{empresa_id}/usuario/{usuario_id}` |

El puerto WebSocket funciona desde un navegador en este mismo PC. En otro equipo,
`127.0.0.1` indica su propio equipo. La configuración local usa autenticación y
acceso por tópico. Un despliegue remoto requiere WSS, TLS y credenciales de
suscripción emitidas según la sesión y los permisos vigentes.

En este PC, `../taskflow-backend/.local/mqtt/credenciales-demo.json` (desde la raíz
del repositorio) contiene cuatro perfiles de suscripción
para las cuentas ficticias. Usa el perfil correspondiente a la sesión de la
API. Cada perfil tiene `username`, `password` y el tópico que puede leer. Usa
estas credenciales mediante configuración local al probar Flutter y evita
publicarlas en el repositorio.

1. Inicia sesión con Laravel y selecciona la empresa.
2. Abre el WebSocket y suscríbete al tópico de ese perfil con QoS 1.
3. Al recibir un evento, usa su `id` para deduplicar y vuelve a consultar la
   tarea o el tablero en la API. Al reconectar, recupera el estado por REST
   y suscríbete de nuevo. Cierra la conexión al cambiar de empresa o salir.

El mensaje incluye `id`, `evento`, `empresa_id`, `tarea_id` y `ocurrido_en`
en UTC. El publicador emite `task.created`, `task.updated`,
`task.assigned`, `task.status_changed`, `task.completed`,
`task.archived` y `task.commented` cuando corresponda. Laravel guarda el
cambio y su evento juntos. El publicador procesa la cola después de la
transacción.

## Recorrido para probar el proyecto

Empieza con `admin.andina@taskflow.test` y la variable
`TASKFLOW_DEMO_PASSWORD` del `.env` del backend. Usa tareas de prueba
identificables para encontrarlas en DBeaver.

| Qué probar | Qué deberías observar |
| --- | --- |
| Entrar con Andina y abrir su tablero | Aparecen los estados y tareas de Andina. |
| Crear una tarea y recargar el navegador | La tarea aparece inicialmente en Pendiente y sigue ahí tras la recarga. |
| Editar el título y comentar | El título actualizado persiste. El comentario se puede comprobar por API o en MySQL. |
| Mover una tarea | Avanza de Pendiente a En progreso, En revisión y Completada. El administrador aprueba el cierre. |
| Entrar como administrador de Costa en otro perfil del navegador | Aparecen los tableros de Costa. Los cambios de Andina quedan fuera. |
| Archivar una tarea de prueba | Aparece en la sección archivada y su historial sigue disponible. |
| Revisar un aviso MQTT | El cliente suscrito recibe el identificador de la tarea y el tipo de evento. |

La asignación se puede verificar por API. El selector de responsables y la
suscripción MQTT todavía corresponden al cliente Flutter.

Si encuentras un fallo, anota la cuenta y empresa, el paso exacto, qué
esperabas y qué ocurrió. Adjunta una captura y, si existe, el estado HTTP
que se ve en la pestaña Red del navegador.

## Repetir la verificación MQTT

La prueba usa las cuentas ficticias de este PC. Crea una tarea, comprueba el
aviso de creación y asignación por WebSocket, valida el aislamiento entre
empresas y archiva la tarea al terminar.

```powershell
npm.cmd install --prefix ../taskflow-backend/.local/mqtt-test --no-audit --no-fund --ignore-scripts mqtt@5
node.exe backend/tests/mqtt-local.mjs
```

Si hay un error, revisa `taskflow-mqtt-stderr.log` y `taskflow-eventos-stderr.log`
en la carpeta de herramientas locales. La tabla `salida_mqtt` registra
`publicado_en` cuando el broker confirma la publicación.
