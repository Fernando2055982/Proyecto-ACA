-- =====================================================================
-- Sistema de Tareas — modelo relacional de referencia (MySQL 8.0.16+).
-- InnoDB, utf8mb4. No insertar datos reales en este esquema.
--
-- Notas:
--   * Los identificadores son CHAR(24) (24 caracteres hexadecimales); la
--     validación del formato queda en la aplicación.
--   * Las fechas son DATETIME(3); guardar siempre en UTC.
--   * actualizado_en se actualiza solo (ON UPDATE CURRENT_TIMESTAMP).
--   * actividades.clave_categoria es una columna generada para que la
--     combinación (nombre_normalizado, categoria) sea única aun con NULL.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS sistema_tareas
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE sistema_tareas;

SET FOREIGN_KEY_CHECKS = 0;

-- ---------------------------------------------------------------------
-- Usuarios
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
  id          CHAR(24)    NOT NULL,
  rol        ENUM('ADMIN','DEV','MANAGER','USER','CLIENT') NOT NULL DEFAULT 'USER',
  activo   BOOLEAN     NOT NULL DEFAULT FALSE,
  creado_en  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Tableros
-- ---------------------------------------------------------------------
CREATE TABLE tableros (
  id                    CHAR(24)     NOT NULL,
  nombre                  VARCHAR(255) NOT NULL,
  descripcion           TEXT,
  tipo_tablero            ENUM('personal','project') NOT NULL DEFAULT 'project',
  visibilidad            ENUM('internal','external') NOT NULL DEFAULT 'internal',
  propietario_id              CHAR(24)     NOT NULL,
  empresa_por_defecto  VARCHAR(255),
  paleta_color          VARCHAR(64),
  creado_en            DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en            DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_tableros_propietario_id (propietario_id),
  KEY idx_tableros_creado_en (creado_en DESC),
  CONSTRAINT fk_tableros_propietario_id FOREIGN KEY (propietario_id) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE miembros_tablero (
  tablero_id  CHAR(24) NOT NULL,
  usuario_id   CHAR(24) NOT NULL,
  rol      ENUM('viewer','editor','admin') NOT NULL DEFAULT 'viewer',
  PRIMARY KEY (tablero_id, usuario_id),
  KEY idx_miembros_tablero_usuario_id (usuario_id),
  CONSTRAINT fk_miembros_tablero_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id) ON DELETE CASCADE,
  CONSTRAINT fk_miembros_tablero_usuario_id  FOREIGN KEY (usuario_id)  REFERENCES usuarios(id)  ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE tableros_favoritos (
  tablero_id  CHAR(24) NOT NULL,
  usuario_id   CHAR(24) NOT NULL,
  PRIMARY KEY (tablero_id, usuario_id),
  KEY idx_tableros_favoritos_usuario_id (usuario_id),
  CONSTRAINT fk_tableros_favoritos_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id) ON DELETE CASCADE,
  CONSTRAINT fk_tableros_favoritos_usuario_id  FOREIGN KEY (usuario_id)  REFERENCES usuarios(id)  ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE campos_tablero (
  id             CHAR(24)     NOT NULL,
  tablero_id       CHAR(24)     NOT NULL,
  nombre           VARCHAR(255) NOT NULL,
  tipo_campo     ENUM('TEXT','NUMBER','DATE','SELECT','CHECKBOX','FILE') NOT NULL,
  opciones        JSON         NOT NULL DEFAULT (JSON_ARRAY()),
  obligatorio    BOOLEAN      NOT NULL DEFAULT FALSE,
  categoria_archivo  ENUM('ANY','IMAGES','PDF','DOCS','SPREADSHEETS') NULL,
  max_archivos      INT,
  orden  INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (id),
  KEY idx_campos_tablero_tablero_id_orden (tablero_id, orden),
  CONSTRAINT fk_campos_tablero_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Sprints y estados
-- ---------------------------------------------------------------------
CREATE TABLE sprints (
  id                CHAR(24)      NOT NULL,
  tablero_id          CHAR(24)      NOT NULL,
  nombre              VARCHAR(255)  NOT NULL,
  objetivo              TEXT,
  fecha_inicio        DATETIME(3)   NOT NULL,
  fecha_fin          DATETIME(3)   NOT NULL,
  activo         BOOLEAN       NOT NULL DEFAULT TRUE,
  puntaje_importancia  DECIMAL(5,2)  NOT NULL DEFAULT 100,
  creado_por        CHAR(24)      NOT NULL,
  creado_en        DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en        DATETIME(3)   NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_sprints_tablero_id_fecha_inicio (tablero_id, fecha_inicio),
  CONSTRAINT chk_sprints_puntaje_importancia CHECK (puntaje_importancia BETWEEN 0 AND 100),
  CONSTRAINT fk_sprints_tablero_id      FOREIGN KEY (tablero_id)   REFERENCES tableros(id),
  CONSTRAINT fk_sprints_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE estados (
  id                           CHAR(24)     NOT NULL,
  tablero_id                     CHAR(24)     NOT NULL,
  nombre                         VARCHAR(255) NOT NULL,
  color                        VARCHAR(16)  NOT NULL DEFAULT '#6B7280',
  orden                INT          NOT NULL DEFAULT 0,
  limite_wip                    INT,
  tipo                         ENUM('TODO','DOING','PAUSED','DONE','ARCHIVED','CUSTOM') NOT NULL DEFAULT 'CUSTOM',
  modo_seguimiento                ENUM('NO_TIME','AUTO_SESSION','MANUAL_TIME_ONLY','AUTO_PLUS_MANUAL') NOT NULL DEFAULT 'NO_TIME',
  mover_fin_de_dia      BOOLEAN      NOT NULL DEFAULT FALSE,
  estado_destino_fin_dia_id  CHAR(24),
  requiere_tiempo_manual    BOOLEAN      NOT NULL DEFAULT FALSE,
  formato_tiempo_manual            ENUM('NONE','MINUTES','HOURS_MINUTES') NOT NULL DEFAULT 'NONE',
  por_defecto                   BOOLEAN      NOT NULL DEFAULT FALSE,
  creado_por                   CHAR(24)     NOT NULL,
  creado_en                   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en                   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_estados_tablero_id_orden (tablero_id, orden),
  KEY idx_estados_tablero_id_por_defecto (tablero_id, por_defecto),
  CONSTRAINT fk_estados_tablero_id       FOREIGN KEY (tablero_id) REFERENCES tableros(id),
  CONSTRAINT fk_estados_estado_destino_fin_dia_id  FOREIGN KEY (estado_destino_fin_dia_id) REFERENCES estados(id),
  CONSTRAINT fk_estados_creado_por  FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Tareas
-- ---------------------------------------------------------------------
CREATE TABLE tareas (
  id                       CHAR(24)     NOT NULL,
  tablero_id                 CHAR(24)     NOT NULL,
  estado_id                CHAR(24)     NOT NULL,
  sprint_id                CHAR(24),
  tarea_padre_id           CHAR(24),
  creado_por               CHAR(24)     NOT NULL,
  titulo                    VARCHAR(500) NOT NULL,
  descripcion              TEXT,
  empresa                  VARCHAR(255) NOT NULL,
  fecha_inicio               DATETIME(3),
  fecha_limite                 DATETIME(3),
  prioridad                 ENUM('LOW','MEDIUM','HIGH') NOT NULL DEFAULT 'MEDIUM',
  nivel_peso             ENUM('LOW','MEDIUM','HIGH') NOT NULL DEFAULT 'MEDIUM',
  suspendida             BOOLEAN      NOT NULL DEFAULT FALSE,
  motivo_suspension        TEXT,
  suspendida_en             DATETIME(3),
  minutos_suspendida_total  INT          NOT NULL DEFAULT 0,
  campos_personalizados            JSON         NOT NULL DEFAULT (JSON_OBJECT()),
  creado_en               DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en               DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_tareas_tablero_id_creado_en (tablero_id, creado_en DESC),
  KEY idx_tareas_tablero_id_sprint_id (tablero_id, sprint_id),
  KEY idx_tareas_tablero_id_tarea_padre_id (tablero_id, tarea_padre_id),
  KEY idx_tareas_estado_id (estado_id),
  KEY idx_tareas_creado_por (creado_por),
  KEY idx_tareas_fecha_limite (fecha_limite),
  KEY idx_tareas_tablero_id_fecha_limite (tablero_id, fecha_limite),
  KEY idx_tareas_tablero_id_actualizado_en (tablero_id, actualizado_en DESC),
  CONSTRAINT chk_tareas_minutos_suspendida_total CHECK (minutos_suspendida_total >= 0),
  CONSTRAINT fk_tareas_tablero_id      FOREIGN KEY (tablero_id)       REFERENCES tableros(id),
  CONSTRAINT fk_tareas_estado_id     FOREIGN KEY (estado_id)      REFERENCES estados(id),
  CONSTRAINT fk_tareas_sprint_id     FOREIGN KEY (sprint_id)      REFERENCES sprints(id),
  CONSTRAINT fk_tareas_tarea_padre_id     FOREIGN KEY (tarea_padre_id) REFERENCES tareas(id),
  CONSTRAINT fk_tareas_creado_por FOREIGN KEY (creado_por)     REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE tareas_responsables (
  tarea_id  CHAR(24) NOT NULL,
  usuario_id  CHAR(24) NOT NULL,
  PRIMARY KEY (tarea_id, usuario_id),
  KEY idx_tareas_responsables_usuario_id (usuario_id),
  CONSTRAINT fk_tareas_responsables_tarea_id FOREIGN KEY (tarea_id) REFERENCES tareas(id) ON DELETE CASCADE,
  CONSTRAINT fk_tareas_responsables_usuario_id FOREIGN KEY (usuario_id) REFERENCES usuarios(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE tareas_etiquetas (
  tarea_id  CHAR(24)     NOT NULL,
  etiqueta      VARCHAR(100) NOT NULL,
  PRIMARY KEY (tarea_id, etiqueta),
  CONSTRAINT fk_tareas_etiquetas_tarea_id FOREIGN KEY (tarea_id) REFERENCES tareas(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE comentarios (
  id          CHAR(24)    NOT NULL,
  tarea_id     CHAR(24)    NOT NULL,
  usuario_id     CHAR(24)    NOT NULL,
  `texto`      TEXT        NOT NULL,
  creado_en  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_comentarios_tarea_id_creado_en (tarea_id, creado_en),
  CONSTRAINT fk_comentarios_tarea_id FOREIGN KEY (tarea_id) REFERENCES tareas(id) ON DELETE CASCADE,
  CONSTRAINT fk_comentarios_usuario_id FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE adjuntos (
  id            BIGINT       NOT NULL AUTO_INCREMENT,
  tarea_id       CHAR(24)     NOT NULL,
  tipo_contenido  VARCHAR(255) NOT NULL,
  tamano_bytes    BIGINT       NOT NULL,
  subido_en   DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  CONSTRAINT chk_adjuntos_tamano_bytes CHECK (tamano_bytes >= 0),
  CONSTRAINT fk_adjuntos_tarea_id FOREIGN KEY (tarea_id) REFERENCES tareas(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Catálogos
-- ---------------------------------------------------------------------
CREATE TABLE empresas (
  id               CHAR(24)     NOT NULL,
  nombre             VARCHAR(255) NOT NULL,
  nombre_normalizado  VARCHAR(255) NOT NULL,
  creado_por       CHAR(24)     NOT NULL,
  eliminado       BOOLEAN      NOT NULL DEFAULT FALSE,
  creado_en       DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en       DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_empresas_nombre_normalizado (nombre_normalizado),
  KEY idx_empresas_eliminado_nombre (eliminado, nombre),
  CONSTRAINT fk_empresas_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE valores_control (
  id               CHAR(24)     NOT NULL,
  nombre             VARCHAR(255) NOT NULL,
  nombre_normalizado  VARCHAR(255) NOT NULL,
  creado_por       CHAR(24)     NOT NULL,
  eliminado       BOOLEAN      NOT NULL DEFAULT FALSE,
  creado_en       DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en       DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_valores_control_nombre_normalizado (nombre_normalizado),
  KEY idx_valores_control_eliminado_nombre (eliminado, nombre),
  CONSTRAINT fk_valores_control_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Tiempo
-- ---------------------------------------------------------------------
CREATE TABLE sesiones_tiempo (
  id                CHAR(24)    NOT NULL,
  tarea_id           CHAR(24)    NOT NULL,
  tablero_id          CHAR(24)    NOT NULL,
  usuario_id           CHAR(24)    NOT NULL,
  estado_inicio_id   CHAR(24)    NOT NULL,
  estado_fin_id     CHAR(24),
  iniciado_en        DATETIME(3) NOT NULL,
  finalizado_en          DATETIME(3),
  minutos_brutos       INT         NOT NULL DEFAULT 0,
  minutos_habiles  INT         NOT NULL DEFAULT 0,
  origen            ENUM('STATUS_TRANSITION','TIMER','AUTO_CUTOFF','SYSTEM') NOT NULL DEFAULT 'STATUS_TRANSITION',
  cerrada         BOOLEAN     NOT NULL DEFAULT FALSE,
  creado_en        DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en        DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_sesiones_tiempo_tarea_id_usuario_id_cerrada (tarea_id, usuario_id, cerrada),
  KEY idx_sesiones_tiempo_tablero_id_iniciado_en (tablero_id, iniciado_en DESC),
  KEY idx_sesiones_tiempo_usuario_id_iniciado_en (usuario_id, iniciado_en DESC),
  CONSTRAINT fk_sesiones_tiempo_tarea_id         FOREIGN KEY (tarea_id)         REFERENCES tareas(id),
  CONSTRAINT fk_sesiones_tiempo_tablero_id        FOREIGN KEY (tablero_id)        REFERENCES tableros(id),
  CONSTRAINT fk_sesiones_tiempo_usuario_id         FOREIGN KEY (usuario_id)         REFERENCES usuarios(id),
  CONSTRAINT fk_sesiones_tiempo_estado_inicio_id FOREIGN KEY (estado_inicio_id) REFERENCES estados(id),
  CONSTRAINT fk_sesiones_tiempo_estado_fin_id   FOREIGN KEY (estado_fin_id)   REFERENCES estados(id)
) ENGINE=InnoDB;

CREATE TABLE ajustes_tiempo (
  id               CHAR(24)    NOT NULL,
  tarea_id          CHAR(24)    NOT NULL,
  tablero_id         CHAR(24)    NOT NULL,
  usuario_id          CHAR(24)    NOT NULL,
  minutos_delta    INT         NOT NULL,
  motivo           TEXT        NOT NULL,
  fecha_ajuste  DATE,
  creado_por       CHAR(24)    NOT NULL,
  creado_en       DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en       DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_ajustes_tiempo_tarea_id_creado_en (tarea_id, creado_en DESC),
  KEY idx_ajustes_tiempo_tablero_id_usuario_id_fecha_ajuste (tablero_id, usuario_id, fecha_ajuste),
  CONSTRAINT fk_ajustes_tiempo_tarea_id       FOREIGN KEY (tarea_id)    REFERENCES tareas(id),
  CONSTRAINT fk_ajustes_tiempo_tablero_id      FOREIGN KEY (tablero_id)   REFERENCES tableros(id),
  CONSTRAINT fk_ajustes_tiempo_usuario_id       FOREIGN KEY (usuario_id)    REFERENCES usuarios(id),
  CONSTRAINT fk_ajustes_tiempo_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Eventos (historial de la tarea)
-- ---------------------------------------------------------------------
CREATE TABLE eventos_estado (
  id              CHAR(24)    NOT NULL,
  tarea_id         CHAR(24)    NOT NULL,
  tablero_id        CHAR(24)    NOT NULL,
  usuario_id         CHAR(24)    NOT NULL,
  estado_origen_id  CHAR(24)    NOT NULL,
  estado_destino_id    CHAR(24)    NOT NULL,
  ocurrido_en     DATETIME(3) NOT NULL,
  creado_en      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_eventos_estado_tarea_id_ocurrido_en (tarea_id, ocurrido_en),
  KEY idx_eventos_estado_tablero_id_ocurrido_en (tablero_id, ocurrido_en),
  KEY idx_eventos_estado_usuario_id_ocurrido_en (usuario_id, ocurrido_en),
  CONSTRAINT fk_eventos_estado_tarea_id        FOREIGN KEY (tarea_id)        REFERENCES tareas(id),
  CONSTRAINT fk_eventos_estado_tablero_id       FOREIGN KEY (tablero_id)       REFERENCES tableros(id),
  CONSTRAINT fk_eventos_estado_usuario_id        FOREIGN KEY (usuario_id)        REFERENCES usuarios(id),
  CONSTRAINT fk_eventos_estado_estado_origen_id FOREIGN KEY (estado_origen_id) REFERENCES estados(id),
  CONSTRAINT fk_eventos_estado_estado_destino_id   FOREIGN KEY (estado_destino_id)   REFERENCES estados(id)
) ENGINE=InnoDB;

CREATE TABLE eventos_fecha_limite (
  id                 CHAR(24)    NOT NULL,
  tarea_id            CHAR(24)    NOT NULL,
  tablero_id           CHAR(24)    NOT NULL,
  usuario_id            CHAR(24)    NOT NULL,
  fecha_limite_anterior  DATETIME(3),
  fecha_limite_nueva       DATETIME(3),
  motivo             TEXT,
  ocurrido_en        DATETIME(3) NOT NULL,
  creado_en         DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en         DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_eventos_fecha_limite_tarea_id_ocurrido_en (tarea_id, ocurrido_en),
  KEY idx_eventos_fecha_limite_tablero_id_ocurrido_en (tablero_id, ocurrido_en),
  KEY idx_eventos_fecha_limite_usuario_id_ocurrido_en (usuario_id, ocurrido_en),
  CONSTRAINT fk_eventos_fecha_limite_tarea_id  FOREIGN KEY (tarea_id)  REFERENCES tareas(id),
  CONSTRAINT fk_eventos_fecha_limite_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id),
  CONSTRAINT fk_eventos_fecha_limite_usuario_id  FOREIGN KEY (usuario_id)  REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE eventos_suspension (
  id           CHAR(24)    NOT NULL,
  tarea_id      CHAR(24)    NOT NULL,
  tablero_id     CHAR(24)    NOT NULL,
  usuario_id      CHAR(24)    NOT NULL,
  accion       ENUM('suspended','resumed') NOT NULL,
  motivo       TEXT,
  ocurrido_en  DATETIME(3) NOT NULL,
  creado_en   DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en   DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_eventos_suspension_tarea_id_ocurrido_en (tarea_id, ocurrido_en),
  KEY idx_eventos_suspension_tablero_id_ocurrido_en (tablero_id, ocurrido_en),
  CONSTRAINT fk_eventos_suspension_tarea_id  FOREIGN KEY (tarea_id)  REFERENCES tareas(id),
  CONSTRAINT fk_eventos_suspension_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id),
  CONSTRAINT fk_eventos_suspension_usuario_id  FOREIGN KEY (usuario_id)  REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE eventos_traslado (
  id              CHAR(24)    NOT NULL,
  tarea_id         CHAR(24)    NOT NULL,
  tablero_origen_id   CHAR(24)    NOT NULL,
  tablero_destino_id     CHAR(24)    NOT NULL,
  estado_origen_id  CHAR(24)    NOT NULL,
  estado_destino_id    CHAR(24)    NOT NULL,
  usuario_id         CHAR(24)    NOT NULL,
  motivo          TEXT,
  ocurrido_en     DATETIME(3) NOT NULL,
  creado_en      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en      DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_eventos_traslado_tarea_id_ocurrido_en (tarea_id, ocurrido_en),
  KEY idx_eventos_traslado_tablero_origen_id_ocurrido_en (tablero_origen_id, ocurrido_en),
  KEY idx_eventos_traslado_tablero_destino_id_ocurrido_en (tablero_destino_id, ocurrido_en),
  CONSTRAINT fk_eventos_traslado_tarea_id        FOREIGN KEY (tarea_id)        REFERENCES tareas(id),
  CONSTRAINT fk_eventos_traslado_tablero_origen_id  FOREIGN KEY (tablero_origen_id)  REFERENCES tableros(id),
  CONSTRAINT fk_eventos_traslado_tablero_destino_id    FOREIGN KEY (tablero_destino_id)    REFERENCES tableros(id),
  CONSTRAINT fk_eventos_traslado_estado_origen_id FOREIGN KEY (estado_origen_id) REFERENCES estados(id),
  CONSTRAINT fk_eventos_traslado_estado_destino_id   FOREIGN KEY (estado_destino_id)   REFERENCES estados(id),
  CONSTRAINT fk_eventos_traslado_usuario_id        FOREIGN KEY (usuario_id)        REFERENCES usuarios(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Documentos del tablero
-- ---------------------------------------------------------------------
CREATE TABLE carpetas_documentos (
  id             CHAR(24)     NOT NULL,
  tablero_id       CHAR(24)     NOT NULL,
  padre_id      CHAR(24),
  nombre           JSON         NOT NULL,
  orden  INT          NOT NULL DEFAULT 0,
  clave_sistema     VARCHAR(100),
  creado_por     CHAR(24)     NOT NULL,
  actualizado_por     CHAR(24)     NOT NULL,
  creado_en     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_carpetas_documentos_tablero_id_padre_id_orden (tablero_id, padre_id, orden),
  UNIQUE KEY uq_carpetas_documentos_tablero_id_clave_sistema (tablero_id, clave_sistema),
  CONSTRAINT fk_carpetas_documentos_tablero_id      FOREIGN KEY (tablero_id)   REFERENCES tableros(id),
  CONSTRAINT fk_carpetas_documentos_padre_id     FOREIGN KEY (padre_id)  REFERENCES carpetas_documentos(id),
  CONSTRAINT fk_carpetas_documentos_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id),
  CONSTRAINT fk_carpetas_documentos_actualizado_por FOREIGN KEY (actualizado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE documentos (
  id             CHAR(24)     NOT NULL,
  tablero_id       CHAR(24)     NOT NULL,
  carpeta_id      CHAR(24),
  titulo          JSON         NOT NULL,
  contenido        JSON,
  orden  INT          NOT NULL DEFAULT 0,
  tipo           ENUM('doc','sticky') NOT NULL DEFAULT 'doc',
  color          VARCHAR(32),
  empresa        VARCHAR(255),
  area           VARCHAR(255),
  categoria       VARCHAR(255),
  icono           VARCHAR(64),
  completado        BOOLEAN      NOT NULL DEFAULT FALSE,
  completado_en        DATETIME(3),
  completado_por        CHAR(24),
  creado_por     CHAR(24)     NOT NULL,
  actualizado_por     CHAR(24)     NOT NULL,
  creado_en     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en     DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_documentos_tablero_id_actualizado_en (tablero_id, actualizado_en DESC),
  KEY idx_documentos_tablero_id_carpeta_id_actualizado_en (tablero_id, carpeta_id, actualizado_en DESC),
  KEY idx_documentos_tablero_id_tipo_completado_creado_en (tablero_id, tipo, completado, creado_en DESC),
  CONSTRAINT fk_documentos_tablero_id      FOREIGN KEY (tablero_id)   REFERENCES tableros(id),
  CONSTRAINT fk_documentos_carpeta_id     FOREIGN KEY (carpeta_id)  REFERENCES carpetas_documentos(id),
  CONSTRAINT fk_documentos_completado_por    FOREIGN KEY (completado_por)    REFERENCES usuarios(id),
  CONSTRAINT fk_documentos_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id),
  CONSTRAINT fk_documentos_actualizado_por FOREIGN KEY (actualizado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Notificaciones
-- ---------------------------------------------------------------------
CREATE TABLE notificaciones (
  id                 CHAR(24)    NOT NULL,
  usuario_id            CHAR(24)    NOT NULL,
  tablero_id           CHAR(24),
  tarea_id            CHAR(24),
  tipo_notificacion  ENUM('TAREA_AVISO_PAUSA_AUTO','TAREA_PAUSADA_AUTO','TAREA_ASIGNADA','TAREA_MOVIDA') NOT NULL,
  leida            BOOLEAN     NOT NULL DEFAULT FALSE,
  creado_en         DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en         DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_notificaciones_usuario_id_leida_creado_en (usuario_id, leida, creado_en DESC),
  CONSTRAINT fk_notificaciones_usuario_id  FOREIGN KEY (usuario_id)  REFERENCES usuarios(id),
  CONSTRAINT fk_notificaciones_tablero_id FOREIGN KEY (tablero_id) REFERENCES tableros(id),
  CONSTRAINT fk_notificaciones_tarea_id  FOREIGN KEY (tarea_id)  REFERENCES tareas(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Reportes de horas
-- ---------------------------------------------------------------------
CREATE TABLE actividades (
  id                   CHAR(24)     NOT NULL,
  nombre                 VARCHAR(255) NOT NULL,
  categoria             VARCHAR(255),
  nombre_normalizado      VARCHAR(255) NOT NULL,
  categoria_normalizada  VARCHAR(255),
  -- Permite que (nombre_normalizado, categoria) sea única aunque la categoría sea NULL.
  clave_categoria         VARCHAR(255) GENERATED ALWAYS AS (COALESCE(categoria_normalizada, '')) STORED,
  creado_por           CHAR(24)     NOT NULL,
  eliminado           BOOLEAN      NOT NULL DEFAULT FALSE,
  creado_en           DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en           DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_actividades_nombre_normalizado_clave_categoria (nombre_normalizado, clave_categoria),
  KEY idx_actividades_eliminado (eliminado),
  CONSTRAINT fk_actividades_creado_por FOREIGN KEY (creado_por) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE reportes (
  id           CHAR(24)    NOT NULL,
  usuario_id      CHAR(24)    NOT NULL,
  fecha_reporte  DATE        NOT NULL,
  creado_en   DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en   DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  UNIQUE KEY uq_reportes_usuario_id_fecha_reporte (usuario_id, fecha_reporte),
  KEY idx_reportes_fecha_reporte (fecha_reporte),
  CONSTRAINT fk_reportes_usuario_id FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
) ENGINE=InnoDB;

CREATE TABLE reportes_detalle (
  id           CHAR(24)      NOT NULL,
  reporte_id    CHAR(24)      NOT NULL,
  empresa      VARCHAR(255)  NOT NULL,
  proyecto_id   CHAR(24)      NOT NULL,
  actividad_id  CHAR(24)      NOT NULL,
  descripcion  TEXT,
  horas        DECIMAL(8,2)  NOT NULL,
  PRIMARY KEY (id),
  KEY idx_reportes_detalle_reporte_id (reporte_id),
  KEY idx_reportes_detalle_proyecto_id (proyecto_id),
  CONSTRAINT chk_reportes_detalle_horas CHECK (horas >= 0),
  CONSTRAINT fk_reportes_detalle_reporte_id   FOREIGN KEY (reporte_id)   REFERENCES reportes(id) ON DELETE CASCADE,
  CONSTRAINT fk_reportes_detalle_proyecto_id  FOREIGN KEY (proyecto_id)  REFERENCES tableros(id),
  CONSTRAINT fk_reportes_detalle_actividad_id FOREIGN KEY (actividad_id) REFERENCES actividades(id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Tablas independientes
-- ---------------------------------------------------------------------
CREATE TABLE ideas_publicas (
  id          CHAR(24)     NOT NULL,
  titulo       JSON         NOT NULL,
  contenido     JSON         NOT NULL,
  color       VARCHAR(32)  NOT NULL DEFAULT 'yellow',
  empresa     VARCHAR(255),
  area        VARCHAR(255),
  categoria    VARCHAR(255),
  icono        VARCHAR(64),
  estado      ENUM('new','reviewed','archived') NOT NULL DEFAULT 'new',
  creado_en  DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en  DATETIME(3)  NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  KEY idx_ideas_publicas_estado_creado_en (estado, creado_en DESC)
) ENGINE=InnoDB;

CREATE TABLE cortes_portafolio (
  id            CHAR(24)    NOT NULL,
  ultima_actualizacion  DATETIME(3) NOT NULL,
  PRIMARY KEY (id)
) ENGINE=InnoDB;

SET FOREIGN_KEY_CHECKS = 1;
