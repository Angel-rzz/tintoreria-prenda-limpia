USE prenda_limpia;
DELIMITER $$

-- Obtener el total calculado de un pedido específico
CREATE FUNCTION fn_total_pedido(p_id_pedido INT) 
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    DECLARE v_total DECIMAL(10,2);
    SELECT COALESCE(SUM(dps.subtotal), 0.00) INTO v_total
    FROM detalle_prenda_servicio dps
    INNER JOIN prendas pr ON dps.id_prenda = pr.id_prenda
    WHERE pr.id_pedido = p_id_pedido;
    RETURN v_total;
END $$

-- Obtener total de ingresos en un rango de fechas (para un solo día, pasar misma fecha inicio y fin)
CREATE FUNCTION fn_ingresos_periodo(p_fecha_inicio DATE, p_fecha_fin DATE) 
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
    DECLARE v_ingresos DECIMAL(10,2);
    SELECT COALESCE(SUM(importe), 0.00) INTO v_ingresos
    FROM pagos
    WHERE DATE(fecha_pago) BETWEEN p_fecha_inicio AND p_fecha_fin;
    RETURN v_ingresos;
END $$

-- Obtener total de prendas procesadas en un periodo (excluye pedidos cancelados)
CREATE FUNCTION fn_prendas_procesadas_periodo(p_fecha_inicio DATE, p_fecha_fin DATE) 
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE v_prendas INT;
    SELECT COALESCE(SUM(pr.cantidad), 0) INTO v_prendas
    FROM prendas pr
    INNER JOIN pedidos p ON pr.id_pedido = p.id_pedido
    WHERE DATE(p.fecha_recepcion) BETWEEN p_fecha_inicio AND p_fecha_fin
      AND p.estado <> 'cancelado';
    RETURN v_prendas;
END $$

DELIMITER ;