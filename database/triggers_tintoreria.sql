USE prenda_limpia;
DELIMITER $$

-- Validar pago antes de insertar (no inexistente, no cancelado, no duplicado, importe exacto)
CREATE TRIGGER trg_antes_insertar_pago
BEFORE INSERT ON pagos
FOR EACH ROW
BEGIN
    DECLARE v_estado VARCHAR(20);
    DECLARE v_total DECIMAL(10,2);
    DECLARE v_pagado BOOLEAN;

    SELECT estado, total, pagado INTO v_estado, v_total, v_pagado
    FROM pedidos WHERE id_pedido = NEW.id_pedido;

    IF v_estado IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El pedido especificado no existe.';
    END IF;
    IF v_estado = 'cancelado' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: No se puede registrar el pago de un pedido cancelado.';
    END IF;
    IF v_pagado = TRUE THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: Este pedido ya tiene un pago registrado.';
    END IF;
    IF NEW.importe <> v_total THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Error: El importe del pago debe ser exactamente igual al total acordado del pedido.';
    END IF;
END $$

-- Al registrarse el pago, marcar el pedido como pagado
CREATE TRIGGER trg_despues_insertar_pago
AFTER INSERT ON pagos
FOR EACH ROW
BEGIN
    UPDATE pedidos 
    SET pagado = TRUE 
    WHERE id_pedido = NEW.id_pedido;
END $$

-- Recalcular el total del pedido automáticamente al agregar/modificar/borrar servicios de una prenda
CREATE TRIGGER trg_despues_insertar_detalle
AFTER INSERT ON detalle_prenda_servicio
FOR EACH ROW
BEGIN
    DECLARE v_id_pedido INT;
    SELECT id_pedido INTO v_id_pedido FROM prendas WHERE id_prenda = NEW.id_prenda;
    UPDATE pedidos SET total = fn_total_pedido(v_id_pedido) WHERE id_pedido = v_id_pedido;
END $$

CREATE TRIGGER trg_despues_eliminar_detalle
AFTER DELETE ON detalle_prenda_servicio
FOR EACH ROW
BEGIN
    DECLARE v_id_pedido INT;
    SELECT id_pedido INTO v_id_pedido FROM prendas WHERE id_prenda = OLD.id_prenda;
    UPDATE pedidos SET total = fn_total_pedido(v_id_pedido) WHERE id_pedido = v_id_pedido;
END $$

DELIMITER ;