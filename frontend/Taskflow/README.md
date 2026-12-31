# TaskFlow Frontend

Para levantar el frontend, configurar la API y usar las cuentas de demostración,
consulta el [README general](../../README.md).

El cliente usa la sesión de Laravel, el encabezado `X-Empresa-Id`, el formato
paginado de la API, los estados devueltos en cada tablero y la consulta
`/tareas?tablero_id=...`. El tablero permite crear, editar, comentar, mover y
archivar según el rol. Empresas, usuarios y notificaciones muestran datos de la API.

Para repetir las pruebas, abre una terminal PowerShell en `backend` con PHP
disponible y usa el esquema aislado `sistema_tareas_pruebas`. En este PC,
puedes usar el PHP portátil de `../../taskflow-backend/.local/php/php.exe`.
Si preparas la base por primera vez, crea el esquema, aplica las migraciones
y carga los datos de demostración.

```powershell
$env:APP_ENV = 'testing'
$env:DB_DATABASE = 'sistema_tareas_pruebas'
$env:CACHE_STORE = 'array'
php artisan serve --host=127.0.0.1 --port=8011
```

Desde `frontend/Taskflow`, ejecuta la prueba de pantalla y la prueba real
contra MySQL.

```powershell
flutter test --no-pub --dart-define=TASKFLOW_LIVE_TEST=true --dart-define=API_BASE_URL=http://127.0.0.1:8011/api
```

La prueba real exige que el endpoint de salud confirme el entorno de pruebas
antes de modificar datos.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
