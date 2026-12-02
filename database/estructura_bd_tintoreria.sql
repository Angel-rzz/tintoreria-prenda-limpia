CREATE DATABASE IF NOT EXISTS prenda_limpia;
USE prenda_limpia;

CREATE TABLE clientes (
    id_cliente INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    telefono VARCHAR(20) NOT NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE servicios (
    id_servicio INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL UNIQUE,
    descripcion VARCHAR(255),
    precio_vigente DECIMAL(10, 2) NOT NULL CHECK (precio_vigente >= 0),
    activo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE pedidos (
    id_pedido INT AUTO_INCREMENT PRIMARY KEY,
    folio VARCHAR(20) NOT NULL UNIQUE,
    id_cliente INT NOT NULL,
    fecha_recepcion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_estimada_entrega DATE NOT NULL,
    estado ENUM('recibido', 'en_proceso', 'listo', 'entregado', 'cancelado') NOT NULL DEFAULT 'recibido',
    pagado BOOLEAN NOT NULL DEFAULT FALSE,
    total DECIMAL(10, 2) NOT NULL DEFAULT 0.00 CHECK (total >= 0),
    fecha_entrega_real DATETIME NULL,
    persona_recibe VARCHAR(100) NULL,
    FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente) ON DELETE RESTRICT
);

CREATE TABLE prendas (
    id_prenda INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido INT NOT NULL,
    descripcion VARCHAR(120) NOT NULL,
    cantidad INT NOT NULL DEFAULT 1 CHECK (cantidad >= 1),
    observaciones VARCHAR(255),
    FOREIGN KEY (id_pedido) REFERENCES pedidos(id_pedido) ON DELETE CASCADE
);

CREATE TABLE detalle_prenda_servicio (
    id_detalle INT AUTO_INCREMENT PRIMARY KEY,
    id_prenda INT NOT NULL,
    id_servicio INT NOT NULL,
    precio_acordado DECIMAL(10, 2) NOT NULL CHECK (precio_acordado >= 0),
    subtotal DECIMAL(10, 2) NOT NULL CHECK (subtotal >= 0),
    FOREIGN KEY (id_prenda) REFERENCES prendas(id_prenda) ON DELETE CASCADE,
    FOREIGN KEY (id_servicio) REFERENCES servicios(id_servicio) ON DELETE RESTRICT,
    UNIQUE KEY uq_prenda_servicio (id_prenda, id_servicio)
);

CREATE TABLE pagos (
    id_pago INT AUTO_INCREMENT PRIMARY KEY,
    id_pedido INT NOT NULL UNIQUE,
    fecha_pago DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    importe DECIMAL(10, 2) NOT NULL CHECK (importe >= 0),
    metodo_pago ENUM('efectivo', 'tarjeta', 'transferencia') NOT NULL,
    FOREIGN KEY (id_pedido) REFERENCES pedidos(id_pedido) ON DELETE RESTRICT
);

