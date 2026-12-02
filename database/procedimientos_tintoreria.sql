USE prenda_limpia;

#####################Procedimientos para clientes##################################
DELIMITER $$

CREATE PROCEDURE sp_cliente_alta(
    IN p_nombre VARCHAR(100),
    IN p_telefono VARCHAR(20),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(IFNULL(p_nombre, '')) = '' OR TRIM(IFNULL(p_telefono, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El nombre y el teléfono del cliente son obligatorios.';
    END IF;
    INSERT INTO clientes (nombre, telefono, activo) VALUES (TRIM(p_nombre), TRIM(p_telefono), TRUE);
    SET p_id_generado = LAST_INSERT_ID();
END $$

CREATE PROCEDURE sp_cliente_modificar(
    IN p_id_cliente INT,
    IN p_nombre VARCHAR(100),
    IN p_telefono VARCHAR(20)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clientes WHERE id_cliente = p_id_cliente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El cliente no existe.';
    END IF;
    IF TRIM(IFNULL(p_nombre, '')) = '' OR TRIM(IFNULL(p_telefono, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El nombre y el teléfono no pueden quedar vacíos.';
    END IF;
    UPDATE clientes SET nombre = TRIM(p_nombre), telefono = TRIM(p_telefono) WHERE id_cliente = p_id_cliente;
END $$

CREATE PROCEDURE sp_cliente_cambiar_estatus(
    IN p_id_cliente INT,
    IN p_activo BOOLEAN
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM clientes WHERE id_cliente = p_id_cliente) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El cliente no existe.';
    END IF;
    IF p_activo = FALSE AND EXISTS (
        SELECT 1 FROM pedidos WHERE id_cliente = p_id_cliente AND estado IN ('recibido', 'en_proceso', 'listo')
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: No se puede retirar al cliente porque tiene pedidos en curso o listos por entregar.';
    END IF;
    UPDATE clientes SET activo = p_activo WHERE id_cliente = p_id_cliente;
END $$

CREATE PROCEDURE sp_cliente_buscar(
    IN p_criterio VARCHAR(100)
)
BEGIN
    SELECT id_cliente, nombre, telefono, estatus
    FROM vw_clientes
    WHERE nombre LIKE CONCAT('%', p_criterio, '%') 
       OR telefono LIKE CONCAT('%', p_criterio, '%');
END $$

DELIMITER ;


#####################Procedimientos servicios##################################
DELIMITER $$

CREATE PROCEDURE sp_servicio_alta(
    IN p_nombre VARCHAR(80),
    IN p_descripcion VARCHAR(255),
    IN p_precio DECIMAL(10,2),
    OUT p_id_generado INT
)
BEGIN
    IF TRIM(IFNULL(p_nombre, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El nombre del servicio es obligatorio.';
    END IF;
    IF p_precio IS NULL OR p_precio < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El precio del servicio no puede ser negativo.';
    END IF;
    IF EXISTS (SELECT 1 FROM servicios WHERE nombre = TRIM(p_nombre)) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Ya existe un servicio registrado con ese nombre.';
    END IF;
    INSERT INTO servicios (nombre, descripcion, precio_vigente, activo) 
    VALUES (TRIM(p_nombre), TRIM(p_descripcion), p_precio, TRUE);
    SET p_id_generado = LAST_INSERT_ID();
END $$

CREATE PROCEDURE sp_servicio_modificar(
    IN p_id_servicio INT,
    IN p_nombre VARCHAR(80),
    IN p_descripcion VARCHAR(255),
    IN p_precio DECIMAL(10,2)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM servicios WHERE id_servicio = p_id_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El servicio no existe.';
    END IF;
    IF p_precio IS NULL OR p_precio < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El precio no puede ser negativo.';
    END IF;
    UPDATE servicios 
    SET nombre = TRIM(p_nombre), descripcion = TRIM(p_descripcion), precio_vigente = p_precio
    WHERE id_servicio = p_id_servicio;
END $$

CREATE PROCEDURE sp_servicio_cambiar_disponibilidad(
    IN p_id_servicio INT,
    IN p_activo BOOLEAN
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM servicios WHERE id_servicio = p_id_servicio) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El servicio no existe.';
    END IF;
    UPDATE servicios SET activo = p_activo WHERE id_servicio = p_id_servicio;
END $$

DELIMITER ;


#####################Procedimientos para prendas, pedidos y estados##################################
DELIMITER $$

-- Crear encabezado de pedido y generar folio único automáticamente
CREATE PROCEDURE sp_pedido_crear(
    IN p_id_cliente INT,
    IN p_fecha_estimada_entrega DATE,
    OUT p_id_pedido INT,
    OUT p_folio VARCHAR(20)
)
BEGIN
    DECLARE v_activo BOOLEAN;
    DECLARE v_siguiente INT;

    SELECT activo INTO v_activo FROM clientes WHERE id_cliente = p_id_cliente;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El cliente seleccionado no existe.';
    END IF;
    IF v_activo = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El cliente está retirado. Reactívelo antes de crear un pedido.';
    END IF;
    IF p_fecha_estimada_entrega < CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La fecha estimada de entrega no puede ser anterior a hoy.';
    END IF;

    SELECT COALESCE(MAX(id_pedido), 0) + 1 INTO v_siguiente FROM pedidos;
    SET p_folio = CONCAT('PL-', YEAR(CURDATE()), '-', LPAD(v_siguiente, 4, '0'));

    INSERT INTO pedidos (folio, id_cliente, fecha_recepcion, fecha_estimada_entrega, estado, total, pagado)
    VALUES (p_folio, p_id_cliente, NOW(), p_fecha_estimada_entrega, 'recibido', 0.00, FALSE);

    SET p_id_pedido = LAST_INSERT_ID();
END $$

-- Agregar prenda a un pedido (solo si sigue en estado recibido)
CREATE PROCEDURE sp_pedido_agregar_prenda(
    IN p_id_pedido INT,
    IN p_descripcion VARCHAR(120),
    IN p_cantidad INT,
    IN p_observaciones VARCHAR(255),
    OUT p_id_prenda INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);
    SELECT estado INTO v_estado FROM pedidos WHERE id_pedido = p_id_pedido;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido no existe.';
    END IF;
    IF v_estado <> 'recibido' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Solo se pueden agregar prendas mientras el pedido está en estado RECIBIDO.';
    END IF;
    IF TRIM(IFNULL(p_descripcion, '')) = '' OR p_cantidad < 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Descripción obligatoria y cantidad mínima de 1 pieza.';
    END IF;

    INSERT INTO prendas (id_pedido, descripcion, cantidad, observaciones)
    VALUES (p_id_pedido, TRIM(p_descripcion), p_cantidad, TRIM(p_observaciones));
    SET p_id_prenda = LAST_INSERT_ID();
END $$

-- Asociar servicio a una prenda congelando el precio vigente
CREATE PROCEDURE sp_prenda_agregar_servicio(
    IN p_id_prenda INT,
    IN p_id_servicio INT
)
BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_cantidad INT;
    DECLARE v_precio DECIMAL(10,2);
    DECLARE v_activo BOOLEAN;

    SELECT p.estado, pr.cantidad INTO v_estado, v_cantidad
    FROM prendas pr INNER JOIN pedidos p ON pr.id_pedido = p.id_pedido
    WHERE pr.id_prenda = p_id_prenda;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La prenda no existe.';
    END IF;
    IF v_estado <> 'recibido' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: No se pueden modificar servicios una vez que el pedido inició proceso.';
    END IF;

    SELECT precio_vigente, activo INTO v_precio, v_activo FROM servicios WHERE id_servicio = p_id_servicio;
    IF v_activo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El servicio no existe.';
    END IF;
    IF v_activo = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El servicio está desactivado y no puede asignarse a pedidos nuevos.';
    END IF;

    INSERT INTO detalle_prenda_servicio (id_prenda, id_servicio, precio_acordado, subtotal)
    VALUES (p_id_prenda, p_id_servicio, v_precio, v_precio * v_cantidad);
END $$

-- cada pedido debe tener >=1 prenda y cada prenda >=1 servicio al confirmar
CREATE PROCEDURE sp_pedido_validar_integridad(IN p_id_pedido INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM prendas WHERE id_pedido = p_id_pedido) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido debe incluir al menos una prenda.';
    END IF;
    IF EXISTS (
        SELECT 1 FROM prendas pr 
        LEFT JOIN detalle_prenda_servicio dps ON pr.id_prenda = dps.id_prenda
        WHERE pr.id_pedido = p_id_pedido AND dps.id_detalle IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Todas las prendas del pedido deben tener al menos un servicio asignado.';
    END IF;
END $$

-- Eliminar prenda mientras el pedido siga en estado recibido
CREATE PROCEDURE sp_pedido_eliminar_prenda(IN p_id_prenda INT)
BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_id_pedido INT;

    SELECT p.estado, p.id_pedido INTO v_estado, v_id_pedido
    FROM prendas pr INNER JOIN pedidos p ON pr.id_pedido = p.id_pedido
    WHERE pr.id_prenda = p_id_prenda;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: La prenda no existe.';
    END IF;
    IF v_estado <> 'recibido' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: No se puede eliminar prendas una vez iniciado el proceso.';
    END IF;

    DELETE FROM prendas WHERE id_prenda = p_id_prenda;
    UPDATE pedidos SET total = fn_total_pedido(v_id_pedido) WHERE id_pedido = v_id_pedido;
END $$

-- Actualizar estado siguiendo el flujo recibido -> en_proceso -> listo o cancelado
CREATE PROCEDURE sp_pedido_actualizar_estado(
    IN p_id_pedido INT,
    IN p_nuevo_estado VARCHAR(20)
)
BEGIN
    DECLARE v_estado_actual VARCHAR(20);
    SELECT estado INTO v_estado_actual FROM pedidos WHERE id_pedido = p_id_pedido;

    IF v_estado_actual IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido no existe.';
    END IF;
    IF v_estado_actual = 'cancelado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Un pedido cancelado no puede cambiar a otro estado.';
    END IF;
    IF v_estado_actual = 'entregado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Un pedido ya entregado no puede modificar su estado.';
    END IF;
    IF p_nuevo_estado = 'entregado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Para marcar como entregado utilice la opción de Registrar Entrega.';
    END IF;

    -- Validar transición secuencial
    IF p_nuevo_estado = 'en_proceso' AND v_estado_actual <> 'recibido' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Solo un pedido RECIBIDO puede pasar a EN PROCESO.';
    END IF;
    IF p_nuevo_estado = 'listo' AND v_estado_actual <> 'en_proceso' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Solo un pedido EN PROCESO puede pasar a LISTO PARA ENTREGAR.';
    END IF;

    IF p_nuevo_estado IN ('en_proceso', 'listo') THEN
        CALL sp_pedido_validar_integridad(p_id_pedido);
    END IF;

    UPDATE pedidos SET estado = p_nuevo_estado WHERE id_pedido = p_id_pedido;
END $$

-- Buscar pedidos por folio, cliente, fechas o estado
CREATE PROCEDURE sp_pedido_buscar(
    IN p_folio VARCHAR(20),
    IN p_cliente VARCHAR(100),
    IN p_fecha_recepcion DATE,
    IN p_fecha_estimada DATE,
    IN p_estado VARCHAR(20)
)
BEGIN
    SELECT * FROM vw_pedidos_resumen
    WHERE (p_folio IS NULL OR folio LIKE CONCAT('%', p_folio, '%'))
      AND (p_cliente IS NULL OR cliente LIKE CONCAT('%', p_cliente, '%'))
      AND (p_fecha_recepcion IS NULL OR DATE(fecha_recepcion) = p_fecha_recepcion)
      AND (p_fecha_estimada IS NULL OR fecha_estimada_entrega = p_fecha_estimada)
      AND (p_estado IS NULL OR estado = p_estado)
    ORDER BY fecha_recepcion DESC;
END $$

DELIMITER ;


#####################Procedimientos para pagos, entregas e informes##################################
DELIMITER $$

-- Registrar el pago único de un pedido
CREATE PROCEDURE sp_pago_registrar(
    IN p_id_pedido INT,
    IN p_importe DECIMAL(10,2),
    IN p_metodo_pago VARCHAR(20)
)
BEGIN
    IF p_metodo_pago NOT IN ('efectivo', 'tarjeta', 'transferencia') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Método de pago inválido (use efectivo, tarjeta o transferencia).';
    END IF;
    INSERT INTO pagos (id_pedido, fecha_pago, importe, metodo_pago)
    VALUES (p_id_pedido, NOW(), p_importe, p_metodo_pago);
END $$

-- Registrar la entrega del pedido (solo si está listo y pagado)
CREATE PROCEDURE sp_pedido_registrar_entrega(
    IN p_id_pedido INT,
    IN p_persona_recibe VARCHAR(100)
)
BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_pagado BOOLEAN;

    SELECT estado, pagado INTO v_estado, v_pagado FROM pedidos WHERE id_pedido = p_id_pedido;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido no existe.';
    END IF;
    IF v_estado <> 'listo' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido debe estar en estado LISTO PARA ENTREGAR antes de entregarse.';
    END IF;
    IF v_pagado = FALSE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido tiene saldo pendiente. Registre el pago antes de entregar.';
    END IF;
    IF TRIM(IFNULL(p_persona_recibe, '')) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Debe registrar el nombre de la persona que recoge el pedido.';
    END IF;

    UPDATE pedidos 
    SET estado = 'entregado',
        fecha_entrega_real = NOW(),
        persona_recibe = TRIM(p_persona_recibe)
    WHERE id_pedido = p_id_pedido;
END $$

-- Informe de Servicios más solicitados en un periodo
CREATE PROCEDURE sp_reporte_servicios_solicitados(
    IN p_fecha_inicio DATE,
    IN p_fecha_fin DATE
)
BEGIN
    SELECT 
        s.nombre AS servicio,
        COUNT(dps.id_detalle) AS veces_solicitado,
        SUM(pr.cantidad) AS total_piezas,
        SUM(dps.subtotal) AS monto_generado
    FROM detalle_prenda_servicio dps
    INNER JOIN servicios s ON dps.id_servicio = s.id_servicio
    INNER JOIN prendas pr ON dps.id_prenda = pr.id_prenda
    INNER JOIN pedidos p ON pr.id_pedido = p.id_pedido
    WHERE DATE(p.fecha_recepcion) BETWEEN p_fecha_inicio AND p_fecha_fin
      AND p.estado <> 'cancelado'
    GROUP BY s.id_servicio, s.nombre
    ORDER BY total_piezas DESC, veces_solicitado DESC;
END $$

DELIMITER ;