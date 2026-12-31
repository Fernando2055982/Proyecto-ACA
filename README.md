# TaskFlow

Gestor de tareas por empresa con un cliente web en Flutter, una API en Laravel y una base MySQL.

## Configuración desde cero

Necesitas PHP 8.4 con `pdo_mysql`, Composer, MySQL 8.4 y Flutter 3.29 o compatible
con Dart 3.7.2. Puedes usar Docker Compose para levantar MySQL.
Abre PowerShell en la carpeta `Proyecto-ACA` para comenzar.

1. Instala las dependencias del backend y crea su archivo local de configuración.

   ```powershell
   cd backend
   Copy-Item .env.example .env
   composer install
   ```

2. Abre `backend/.env` y define `DB_PASSWORD` y una contraseña de prueba de al
   menos 12 caracteres en `TASKFLOW_DEMO_PASSWORD`.

   - **Con Docker:** ejecuta `docker compose up -d --wait mysql` desde
     `backend`. Docker creará la base y el usuario definidos en `.env`.
   - **Con MySQL instalado:** crea una base vacía y un usuario con permisos sobre
     ella. Ajusta `DB_HOST`, `DB_PORT`, `DB_DATABASE` y `DB_USERNAME` en `.env`
     para que coincidan con tu instalación.

3. Desde `backend`, inicializa la base con los datos de demostración y deja
   la API corriendo.

   ```powershell
   php artisan key:generate
   php artisan migrate --seed
   php artisan serve --host=127.0.0.1 --port=8010
   ```

   Comprueba que [la API responde](http://127.0.0.1:8010/api/salud).

4. En otra terminal, desde la raíz de `Proyecto-ACA`, inicia la web.

   ```powershell
   cd frontend/Taskflow
   flutter pub get
   flutter run -d web-server --web-hostname localhost --web-port 8080 --dart-define=API_BASE_URL=http://127.0.0.1:8010/api
   ```

   Abre [TaskFlow Web](http://localhost:8080) e inicia sesión con una cuenta demo.

## Cuentas de demostración

Todas usan la contraseña `TASKFLOW_DEMO_PASSWORD` de tu `backend/.env`.

| Cuenta | Para probar |
| --- | --- |
| `admin.andina@taskflow.test` | Administrar el Kanban de Equipo Andina |
| `colab.andina@taskflow.test` | Consultar y trabajar en tareas asignadas |
| `admin.costa@taskflow.test` | Ver los datos de otra empresa |
| `superadmin@taskflow.test` | Consultar las empresas desde el menú |

Mosquitto es opcional y se usa para avisos en tiempo real. Consulta la
[guía de MQTT](backend/docs/mqtt-local.md) o la [documentación de la API](backend/README.md).
