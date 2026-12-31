# TaskFlow · Backend

API REST de tareas multiempresa en Laravel 13 y MySQL 8.4. El equipo de base de datos conserva el esquema de referencia. El backend se encarga de la sesión, el contrato que consume Flutter, las reglas de acceso y los eventos.

## Arranque

En este PC, ejecuta `.\Iniciar-TaskFlow.ps1 -SoloBackend` desde la raíz de
`Proyecto-ACA` en PowerShell. El lanzador reutiliza MySQL y las herramientas
portátiles de la carpeta hermana `taskflow-backend/.local`. Para iniciar Flutter
también, ejecuta el lanzador sin `-SoloBackend`.

En otro equipo, entra en `backend` y sigue estos pasos.

1. Con PHP 8.4, `pdo_mysql` y Composer disponibles, ejecuta `composer install`.
2. Copia `.env.example` a `.env` y ajusta la conexión a una base MySQL 8.4 vacía.
   Si usas Docker, define `DB_PASSWORD` y ejecuta `docker compose up -d mysql`.
3. Ejecuta `php artisan key:generate` y `php artisan migrate`. Para cargar Andina y
   Costa, define `TASKFLOW_DEMO_PASSWORD` con al menos 12 caracteres y ejecuta
   `php artisan db:seed`.
4. Ejecuta `php artisan serve --host=127.0.0.1 --port=8010`.

Comprueba la API y la conexión a MySQL en `http://127.0.0.1:8010/api/salud`.

Las cuentas de demostración comparten la contraseña local `TASKFLOW_DEMO_PASSWORD` de `.env`.

| Cuenta | Acceso |
| --- | --- |
| `superadmin@taskflow.test` | Empresas, alta de administradores e historial global |
| `admin.andina@taskflow.test` | Administración de Andina |
| `colab.andina@taskflow.test` | Tareas asignadas de Andina |
| `admin.costa@taskflow.test` | Administración de Costa |
| `colab.costa@taskflow.test` | Tareas asignadas de Costa |

## Modelo y decisiones

```mermaid
erDiagram
    ORGANIZACIONES ||--o{ MEMBRESIAS_EMPRESA : autoriza
    USUARIOS ||--o| IDENTIDADES_USUARIO : inicia_sesion
    IDENTIDADES_USUARIO ||--o{ MEMBRESIAS_EMPRESA : pertenece
    ORGANIZACIONES ||--o{ TABLEROS : contiene
    TABLEROS ||--o{ ESTADOS : define
    TABLEROS ||--o{ TAREAS : agrupa
    ESTADOS ||--o{ TAREAS : clasifica
    TAREAS ||--o{ TAREAS_RESPONSABLES : asigna
    TAREAS ||--o{ COMENTARIOS : documenta
    TAREAS ||--o{ HISTORIAL_TAREAS : registra
    HISTORIAL_TAREAS ||--o{ SALIDA_MQTT : agenda
```

El diagrama y el SQL colocan a **tableros** como raíz de estados, sprints, tareas y documentos. `tareas` es el centro operativo. Sus tablas puente soportan varios responsables y sus tablas de eventos distinguen estado, fecha límite, suspensión y traslado. El plan maestro define un primer flujo de asignación con un responsable principal. La API reemplaza la asignación anterior en la misma transacción y conserva ambos valores en el historial.

El plan requiere membresías por empresa, autenticación y auditoría general. El SQL de referencia tiene una tabla `empresas` de catálogo y conserva el nombre de empresa como texto en ciertas entidades. Se agregó `organizaciones` como ámbito de acceso, `membresias_empresa` para el rol por organización y `identidades_usuario` para las cuentas autenticadas. El tablero enlaza a su organización. El permiso de acceso a cada tarea se deriva de ese enlace, la membresía activa y, para colaboradores, la asignación.

El SQL base registra eventos específicos, como cambios de estado. `historial_tareas` unifica el historial de la API y guarda actor, evento, fecha y cambios. El archivo `database/schema/modelo-base-datos.sql` conserva el SQL que entregó el equipo. La segunda migración incorpora estas extensiones y agrega la prioridad `URGENT` que pide el plan.

El modelo permite relacionar estados con tableros mediante llaves individuales. La API comprueba además que un cambio use un estado del mismo tablero. El mismo criterio aplica a la asignación de un usuario de la empresa activa. Los catálogos, sprints, documentos, mediciones de tiempo y adjuntos del modelo quedan disponibles para integraciones posteriores. Su alcance y las restricciones compuestas deben acordarse con quien mantiene la BD.

El backend centraliza el acceso por empresa en `CompanyAccess` y la visibilidad de tareas en `TaskAccess`. `TaskController` opera sobre las tareas y `TaskActivityController` consulta historial, notificaciones y reportes. `BoardWorkflow` define el flujo de estados y `TaskEvents` guarda los eventos con cada cambio.

Las consultas enlazan los valores de entrada mediante el constructor de Laravel. Las descripciones y comentarios viajan como texto en JSON. Flutter debe mostrarlos como texto y guardar los tokens en el mecanismo seguro de la plataforma. Un despliegue requiere HTTPS, credenciales de ejecución de MySQL con permisos limitados y un entorno separado de las cuentas demo.

## Contrato para Flutter

Las rutas están bajo `/api`. Usa `Accept: application/json`, `Content-Type: application/json` para cuerpos JSON y `Authorization: Bearer <token>` tras iniciar sesión. Envía `X-Empresa-Id` al seleccionar una organización. Si un usuario tiene una sola membresía activa, la API puede seleccionarla automáticamente. El encabezado se valida en el servidor.

| Método | Ruta | Campos o uso |
| --- | --- | --- |
| POST | `/login` | `email`, `password`. Devuelve token de ocho horas y perfil |
| GET / POST | `/me` / `/logout` | Perfil y empresas disponibles / revocación del token actual |
| GET / POST / PATCH | `/empresas`, `/empresas/{id}` | Listado / alta y edición global con `nombre`, `activo` |
| GET / POST / PATCH | `/usuarios`, `/usuarios/{id}` | Alta con `nombre`, `email`, `password`, `rol`. Edición de membresía con `activo` |
| GET / POST | `/tableros` | Tableros con estados. Alta con `nombre` y `descripcion` |
| GET / POST | `/tareas` | Filtros `tablero_id`, `estado_id`, `prioridad`. Alta con tablero, título, fechas y prioridad |
| GET / PATCH / DELETE | `/tareas/{id}` | Detalle, edición limitada y archivo lógico |
| PATCH | `/tareas/{id}/estado` | `estado_id` del mismo tablero |
| POST | `/tareas/{id}/asignaciones` | `usuario_id` con membresía activa |
| POST | `/tareas/{id}/comentarios` | `texto` |
| GET | `/tareas/{id}/historial`, `/historial` | Historial autorizado en orden descendente |
| GET | `/notificaciones`, `/reportes` | Avisos del usuario y totales por estado |

Las respuestas exitosas contienen `success` y `data`. Los listados paginados tienen su colección en `data.data`. Un error de validación devuelve HTTP 422 y `errors`. Los permisos de rol pueden devolver 403. Los recursos fuera de la empresa activa devuelven 404 en las rutas por ID. Los identificadores son cadenas hexadecimales de 24 caracteres. En las entradas, envía fechas ISO 8601 con zona horaria. La API almacena y devuelve las fechas de tarea en UTC. Prioridades válidas `LOW`, `MEDIUM`, `HIGH` y `URGENT`.

La transición de demostración es **Pendiente → En progreso → En revisión → Completada**. El colaborador puede avanzar sus tareas hasta revisión y el administrador aprueba el cierre. El archivo lógico conserva la tarea y su historial.

## Eventos y broker

Cada cambio persiste el evento y sus destinatarios en la misma transacción. El comando `php artisan taskflow:publicar-eventos` entrega después del commit con QoS 1. Debe tener las variables `MQTT_HOST`, `MQTT_PORT`, `MQTT_USERNAME`, `MQTT_PASSWORD` y `MQTT_TLS`. El cliente recibe el ID del evento, tipo, empresa, tarea y fecha en el tópico `taskflow/empresa/{empresa_id}/usuario/{usuario_id}`. Flutter debe deduplicar por ID y volver a consultar la API al reconectarse.

Cuando se configura MQTT, `php artisan taskflow:publicar-eventos --continuo`
procesa la cola cada cinco segundos desde el mismo proceso. El lanzador local lo
activa si está configurado Mosquitto. Consulta [la guía local de MQTT y pruebas](docs/mqtt-local.md).

## Pruebas

La prueba `tests/integracion.mjs` utiliza una segunda instancia de la API en el puerto 8011 y una base distinta, `sistema_tareas_pruebas`. Corre las migraciones y el seeder en esa base antes de ejecutar `node --env-file=.env tests/integracion.mjs` con `TASKFLOW_PRUEBAS=1`.
