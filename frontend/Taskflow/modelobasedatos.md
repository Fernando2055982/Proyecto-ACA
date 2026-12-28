# Modelo de datos — Sistema de Tareas

## Alcance y uso

Este documento describe el modelo relacional de la base de datos `sistema_tareas` en MySQL 8.0.16 o superior (InnoDB, `utf8mb4`). El archivo `modelo-base-datos.sql` contiene el DDL completo y es un modelo de referencia: no es una migración productiva y no debe usarse para cargar datos reales.

El modelo tiene 28 tablas y 67 llaves foráneas. Los identificadores son `CHAR(24)` con 24 caracteres hexadecimales; la aplicación valida su formato. Las listas y el contenido dinámico (opciones de campos, campos personalizados, títulos y contenido de documentos) se guardan como `JSON`. Las fechas son `DATETIME(3)` y se guardan en UTC.

## Datos excluidos

El modelo no incluye credenciales, campos de autenticación o recuperación de cuenta, datos personales identificables ni registros de auditoría. En `usuarios` solo se conservan el rol y el estado activo, que bastan para explicar las relaciones. En `adjuntos` se guardan solo metadatos técnicos (tipo y tamaño), sin nombres de archivo ni ubicaciones de almacenamiento.

Los archivos no contienen registros, secretos, variables de entorno ni datos de clientes.

## Entidades

| Tabla | Propósito | Relaciones principales |
| --- | --- | --- |
| `usuarios` | Usuario con rol y estado activo | Propietario de tableros; miembro, creador o responsable de tareas y registros |
| `tableros` | Tablero de trabajo o proyecto | Pertenece a un usuario; agrupa miembros, campos, estados, sprints, tareas y documentos |
| `miembros_tablero` | Rol de un usuario en un tablero | Relaciona `tableros` con `usuarios` |
| `tableros_favoritos` | Tableros marcados como favoritos por cada usuario | Relaciona `tableros` con `usuarios` |
| `campos_tablero` | Definición de campos personalizados por tablero | Pertenece a `tableros`; opciones guardadas como JSON |
| `estados` | Estados configurables de las tareas | Pertenece a `tableros`; puede apuntar a otro estado como destino automático al final del día |
| `sprints` | Iteraciones de un tablero | Pertenece a `tableros` y tiene creador |
| `tareas` | Tarea con planificación, estado y campos personalizados | Pertenece a tablero y estado; puede apuntar a un sprint y a una tarea padre |
| `tareas_responsables` | Usuarios asignados a cada tarea | Relaciona `tareas` con `usuarios` |
| `tareas_etiquetas` | Etiquetas de cada tarea | Relaciona `tareas` con etiquetas de texto |
| `comentarios` | Comentarios de una tarea | Pertenece a `tareas` y referencia a su autor |
| `adjuntos` | Metadatos técnicos de archivos adjuntos | Pertenece a `tareas` |
| `empresas` | Catálogo de empresas usadas en las tareas | Tiene usuario creador |
| `valores_control` | Catálogo de valores de control | Tiene usuario creador |
| `sesiones_tiempo` | Sesiones de tiempo por tarea, estado y usuario | Referencia tarea, tablero, usuario y estados de inicio y fin |
| `ajustes_tiempo` | Ajustes manuales de tiempo | Referencia tarea, tablero, usuario y creador |
| `eventos_estado` | Historial de cambios de estado | Referencia tarea, tablero, usuario y estados de origen y destino |
| `eventos_fecha_limite` | Historial de cambios de fecha límite | Referencia tarea, tablero y usuario |
| `eventos_suspension` | Historial de suspensiones y reanudaciones | Referencia tarea, tablero y usuario |
| `eventos_traslado` | Historial de traslados de tareas entre tableros | Referencia tarea, tableros y estados de origen y destino, y usuario |
| `carpetas_documentos` | Carpetas jerárquicas de documentos | Pertenece a un tablero; puede tener carpeta padre; usuarios de creación y edición |
| `documentos` | Documentos y notas adhesivas del tablero | Pertenece a un tablero y, opcionalmente, a una carpeta; usuarios de creación, edición y cierre |
| `notificaciones` | Notificaciones de usuario | Referencia usuario y, opcionalmente, tablero y tarea |
| `actividades` | Catálogo de actividades para los reportes de horas | Tiene usuario creador |
| `reportes` | Reporte de horas por usuario y fecha | Contiene el detalle de horas |
| `reportes_detalle` | Línea de un reporte de horas | Pertenece a `reportes`; referencia tablero (proyecto) y actividad |
| `ideas_publicas` | Ideas públicas con estado | Sin referencias obligatorias |
| `cortes_portafolio` | Fecha de la última actualización del portafolio | Sin referencias |

## Relaciones principales

El diagrama completo, con todas las columnas, está en `sistema_tareas_er.mmd`. Este es el resumen:

```mermaid
erDiagram
    USUARIOS ||--o{ TABLEROS : posee
    USUARIOS ||--o{ MIEMBROS_TABLERO : participa
    TABLEROS ||--o{ MIEMBROS_TABLERO : tiene
    TABLEROS ||--o{ ESTADOS : define
    TABLEROS ||--o{ SPRINTS : planifica
    TABLEROS ||--o{ TAREAS : contiene
    ESTADOS ||--o{ TAREAS : clasifica
    SPRINTS |o--o{ TAREAS : agrupa
    TAREAS |o--o{ TAREAS : subtarea_de
    TAREAS ||--o{ TAREAS_RESPONSABLES : asignada
    USUARIOS ||--o{ TAREAS_RESPONSABLES : recibe
    TAREAS ||--o{ SESIONES_TIEMPO : registra
    TAREAS ||--o{ EVENTOS_ESTADO : historial
    TABLEROS ||--o{ DOCUMENTOS : documenta
    TABLEROS ||--o{ CARPETAS_DOCUMENTOS : organiza
    CARPETAS_DOCUMENTOS |o--o{ DOCUMENTOS : contiene
    USUARIOS ||--o{ REPORTES : envia
    REPORTES ||--o{ REPORTES_DETALLE : contiene
    ACTIVIDADES ||--o{ REPORTES_DETALLE : clasifica
    TABLEROS ||--o{ REPORTES_DETALLE : proyecto
```

`||--o{` es una llave foránea obligatoria y `|o--o{` es una opcional.

## Campos clave y reglas

- Todas las tablas principales tienen `id` como llave primaria y marcas `creado_en` y `actualizado_en`. `actualizado_en` se actualiza sola con `ON UPDATE CURRENT_TIMESTAMP`.
- `tareas` incluye `prioridad` y `nivel_peso` (`LOW`, `MEDIUM`, `HIGH`), fechas de inicio y límite, estado de suspensión, tarea padre opcional, sprint opcional y `campos_personalizados` en JSON. `minutos_suspendida_total` no puede ser negativo.
- `estados` define el `tipo` (`TODO`, `DOING`, `PAUSED`, `DONE`, `ARCHIVED`, `CUSTOM`) y reglas opcionales de seguimiento de tiempo: `modo_seguimiento`, `mover_fin_de_dia` y `estado_destino_fin_dia_id`.
- `sesiones_tiempo` distingue `minutos_brutos` y `minutos_habiles`, el `origen` de la sesión (`STATUS_TRANSITION`, `TIMER`, `AUTO_CUTOFF`, `SYSTEM`) y si está `cerrada`.
- Las tablas de eventos guardan `ocurrido_en` para ordenar el historial y tienen índices por tarea, tablero y usuario sobre esa fecha.
- `notificaciones.tipo_notificacion` admite `TAREA_AVISO_PAUSA_AUTO`, `TAREA_PAUSADA_AUTO`, `TAREA_ASIGNADA` y `TAREA_MOVIDA`.
- `reportes` es único por usuario y fecha. `reportes_detalle.horas` no puede ser negativo.
- `empresas` y `valores_control` son únicos por `nombre_normalizado`. `actividades` es única por nombre y categoría normalizados; para eso usa la columna generada `clave_categoria`, que convierte una categoría vacía en texto vacío.
- `carpetas_documentos` permite una sola carpeta por tablero con cada `clave_sistema`.
- Las relaciones de muchos a muchos se resuelven con tablas puente con llave primaria compuesta: `miembros_tablero`, `tableros_favoritos`, `tareas_responsables` y `tareas_etiquetas`.
- Al borrar un tablero se borran en cascada sus miembros, favoritos y campos personalizados. Al borrar una tarea se borran sus responsables, etiquetas, comentarios y adjuntos. Al borrar un reporte se borra su detalle.

## Archivos

- `modelo-base-datos.sql`: DDL de MySQL con tablas, llaves, índices y restricciones.
- `sistema_tareas_er.mmd`: diagrama entidad-relación completo en Mermaid.
