-- =========================================================
-- PROYECTO: ACTIVE RECALL
-- EMPRESA: NEXURA SOFTWARE
-- MOTOR: MySQL 8.0.16 O SUPERIOR
-- =========================================================

CREATE DATABASE IF NOT EXISTS active_recall
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE active_recall;


-- =========================================================
-- 1. USUARIO
-- Almacena las cuentas de los estudiantes.
-- =========================================================

CREATE TABLE usuario (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL,
    apellido VARCHAR(60) NOT NULL,
    email VARCHAR(120) NOT NULL UNIQUE,
    contrasena_hash VARCHAR(255) NOT NULL,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;


-- =========================================================
-- 2. MATERIA
-- Cada materia pertenece a un usuario.
-- =========================================================

CREATE TABLE materia (
    id_materia INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT,
    color VARCHAR(20),
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_materia_usuario (id_usuario)
) ENGINE=InnoDB;


-- =========================================================
-- 3. TAREA
-- Almacena las actividades de cada materia.
-- =========================================================

CREATE TABLE tarea (
    id_tarea INT AUTO_INCREMENT PRIMARY KEY,
    id_materia INT NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT,

    prioridad ENUM('Baja', 'Media', 'Alta')
        NOT NULL DEFAULT 'Media',

    estado ENUM('Pendiente', 'En proceso', 'Completada')
        NOT NULL DEFAULT 'Pendiente',

    fecha_limite DATE,
    fecha_completada DATETIME NULL,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (id_materia)
        REFERENCES materia(id_materia)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_tarea_materia (id_materia),
    INDEX idx_tarea_estado (estado),
    INDEX idx_tarea_fecha (fecha_limite),
    INDEX idx_tarea_materia_estado (id_materia, estado)
) ENGINE=InnoDB;


-- =========================================================
-- 4. EVENTO_ACADEMICO
-- Registra exámenes y fechas de entrega.
-- =========================================================

CREATE TABLE evento_academico (
    id_evento INT AUTO_INCREMENT PRIMARY KEY,
    id_materia INT NOT NULL,

    tipo ENUM('Examen', 'Entrega') NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descripcion TEXT,
    fecha_hora DATETIME NOT NULL,

    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (id_materia)
        REFERENCES materia(id_materia)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_evento_materia (id_materia),
    INDEX idx_evento_fecha (fecha_hora)
) ENGINE=InnoDB;


-- =========================================================
-- 5. RECORDATORIO
-- Permite configurar uno o varios avisos para una actividad.
-- Cada registro corresponde a una tarea o a un evento.
-- =========================================================

CREATE TABLE recordatorio (
    id_recordatorio INT AUTO_INCREMENT PRIMARY KEY,
    id_tarea INT NULL,
    id_evento INT NULL,
    anticipacion INT NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_recordatorio_actividad
    CHECK (
        (id_tarea IS NOT NULL AND id_evento IS NULL)
        OR
        (id_tarea IS NULL AND id_evento IS NOT NULL)
    ),

    CONSTRAINT chk_recordatorio_anticipacion
    CHECK (anticipacion >= 0),

    FOREIGN KEY (id_tarea)
        REFERENCES tarea(id_tarea)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (id_evento)
        REFERENCES evento_academico(id_evento)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_recordatorio_tarea (id_tarea),
    INDEX idx_recordatorio_evento (id_evento),
    INDEX idx_recordatorio_activo (activo)
) ENGINE=InnoDB;


-- =========================================================
-- 6. MATERIAL
-- Almacena apuntes, enlaces y recursos de cada materia.
-- =========================================================

CREATE TABLE material (
    id_material INT AUTO_INCREMENT PRIMARY KEY,
    id_materia INT NOT NULL,
    titulo VARCHAR(150) NOT NULL,

    tipo ENUM('Nota', 'Enlace', 'Documento', 'Archivo', 'Otro')
        NOT NULL DEFAULT 'Otro',

    contenido TEXT,
    url VARCHAR(2048),
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_actualizacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    FOREIGN KEY (id_materia)
        REFERENCES materia(id_materia)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_material_materia (id_materia)
) ENGINE=InnoDB;


-- =========================================================
-- 7. ARCHIVO_MATERIAL
-- Almacena los datos de los archivos adjuntos.
-- Los archivos se guardan en un almacenamiento externo;
-- esta tabla conserva sus referencias y metadatos.
-- =========================================================

CREATE TABLE archivo_material (
    id_archivo INT AUTO_INCREMENT PRIMARY KEY,
    id_material INT NOT NULL,
    nombre_original VARCHAR(255) NOT NULL,
    ruta_almacenamiento VARCHAR(500) NOT NULL,
    tipo_mime VARCHAR(120),
    tamano_bytes BIGINT UNSIGNED,
    fecha_carga TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_archivo_tamano
    CHECK (tamano_bytes IS NULL OR tamano_bytes >= 0),

    FOREIGN KEY (id_material)
        REFERENCES material(id_material)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_archivo_material (id_material)
) ENGINE=InnoDB;


-- =========================================================
-- 8. PREFERENCIA
-- Almacena las configuraciones personales.
-- Cada usuario tiene una única configuración.
-- =========================================================

CREATE TABLE preferencia (
    id_preferencia INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL UNIQUE,
    avisos_habilitados BOOLEAN NOT NULL DEFAULT TRUE,
    notificaciones_email BOOLEAN NOT NULL DEFAULT TRUE,
    notificaciones_push BOOLEAN NOT NULL DEFAULT TRUE,
    anticipacion_predeterminada INT NOT NULL DEFAULT 60,

    vista_calendario ENUM('Dia', 'Semana', 'Mes')
        NOT NULL DEFAULT 'Semana',

    FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    CONSTRAINT chk_preferencia_anticipacion
    CHECK (anticipacion_predeterminada >= 0)
) ENGINE=InnoDB;


-- =========================================================
-- 9. RECUPERACION_CONTRASENA
-- Gestiona las solicitudes de recuperación de contraseña.
-- Se almacena el hash del token, no el token original.
-- =========================================================

CREATE TABLE recuperacion_contrasena (
    id_recuperacion INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,
    token_hash VARCHAR(255) NOT NULL UNIQUE,
    fecha_solicitud TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    fecha_vencimiento DATETIME NOT NULL,
    fecha_utilizacion DATETIME NULL,

    FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_recuperacion_usuario (id_usuario),
    INDEX idx_recuperacion_vencimiento (fecha_vencimiento)
) ENGINE=InnoDB;


-- =========================================================
-- 10. DISPOSITIVO_USUARIO
-- Registra los dispositivos vinculados a una cuenta.
-- Se utiliza para administrar notificaciones push.
-- =========================================================

CREATE TABLE dispositivo_usuario (
    id_dispositivo INT AUTO_INCREMENT PRIMARY KEY,
    id_usuario INT NOT NULL,

    plataforma ENUM('Android', 'iOS', 'Web', 'Otro')
        NOT NULL DEFAULT 'Otro',

    token_notificacion VARCHAR(500) NOT NULL UNIQUE,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_registro TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ultimo_uso DATETIME NULL,

    FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    INDEX idx_dispositivo_usuario (id_usuario),
    INDEX idx_dispositivo_activo (activo)
) ENGINE=InnoDB;


-- =========================================================
-- 11. NOTIFICACION
-- Registra los avisos pendientes, enviados o fallidos.
-- =========================================================

CREATE TABLE notificacion (
    id_notificacion INT AUTO_INCREMENT PRIMARY KEY,
    id_recordatorio INT NOT NULL,
    id_usuario INT NOT NULL,
    id_dispositivo INT NULL,

    titulo VARCHAR(150) NOT NULL,
    mensaje TEXT NOT NULL,

    canal ENUM('Email', 'Push', 'Interna')
        NOT NULL DEFAULT 'Interna',

    estado ENUM('Pendiente', 'Enviada', 'Fallida', 'Cancelada')
        NOT NULL DEFAULT 'Pendiente',

    fecha_programada DATETIME NOT NULL,
    fecha_envio DATETIME NULL,
    detalle_error TEXT,
    fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (id_recordatorio)
        REFERENCES recordatorio(id_recordatorio)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (id_usuario)
        REFERENCES usuario(id_usuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE,

    FOREIGN KEY (id_dispositivo)
        REFERENCES dispositivo_usuario(id_dispositivo)
        ON DELETE SET NULL
        ON UPDATE CASCADE,

    INDEX idx_notificacion_usuario (id_usuario),
    INDEX idx_notificacion_estado (estado),
    INDEX idx_notificacion_programada (fecha_programada),
    INDEX idx_notificacion_recordatorio (id_recordatorio)
) ENGINE=InnoDB;


-- =========================================================
-- FIN DE LA BASE DE DATOS ACTIVE RECALL
-- =========================================================
