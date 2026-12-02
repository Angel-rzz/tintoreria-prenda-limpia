USE prenda_limpia;

-- Vista general de pedidos 
CREATE VIEW vw_pedidos_resumen AS
SELECT 
    p.id_pedido,
    p.folio,
    p.id_cliente,
    c.nombre AS cliente,
    c.telefono,
    p.fecha_recepcion,
    p.fecha_estimada_entrega,
    p.estado,
    p.total,
    IF(p.pagado = TRUE, 'Pagado', 'Pendiente de cobro') AS estatus_cobro,
    p.pagado,
    IF(p.fecha_estimada_entrega < CURDATE() AND p.estado NOT IN ('entregado', 'cancelado'), 'ATRASADO', 'A TIEMPO') AS estatus_tiempo,
    p.fecha_entrega_real,
    p.persona_recibe,
    pg.fecha_pago,
    pg.metodo_pago
FROM pedidos p
INNER JOIN clientes c ON p.id_cliente = c.id_cliente
LEFT JOIN pagos pg ON p.id_pedido = pg.id_pedido;

-- Vista del detalle completo de pedidos (cliente, prendas, servicios, importes, estado y pago)
CREATE VIEW vw_detalle_pedidos AS
SELECT 
    p.id_pedido,
    p.folio,
    c.nombre AS cliente,
    c.telefono,
    p.fecha_recepcion,
    p.fecha_estimada_entrega,
    p.estado,
    IF(p.pagado = TRUE, 'Pagado', 'Pendiente de cobro') AS estatus_cobro,
    pr.id_prenda,
    pr.descripcion AS prenda,
    pr.cantidad,
    pr.observaciones,
    s.nombre AS servicio,
    dps.precio_acordado,
    dps.subtotal,
    p.total AS total_pedido,
    pg.fecha_pago,
    pg.metodo_pago
FROM pedidos p
INNER JOIN clientes c ON p.id_cliente = c.id_cliente
INNER JOIN prendas pr ON p.id_pedido = pr.id_pedido
INNER JOIN detalle_prenda_servicio dps ON pr.id_prenda = dps.id_prenda
INNER JOIN servicios s ON dps.id_servicio = s.id_servicio
LEFT JOIN pagos pg ON p.id_pedido = pg.id_pedido;

-- Vista de pedidos operativos pendientes (en proceso, recibidos, listos y atrasados)
CREATE VIEW vw_pedidos_operativos AS
SELECT * FROM vw_pedidos_resumen
WHERE estado IN ('recibido', 'en_proceso', 'listo');

-- Vista de pedidos pendientes de cobro (excluye cancelados)
CREATE VIEW vw_pedidos_pendientes_cobro AS
SELECT * FROM vw_pedidos_resumen
WHERE pagado = FALSE AND estado <> 'cancelado';

-- Vista de ingresos detallados (para reportes por día o rango de fechas)
CREATE VIEW vw_ingresos AS
SELECT 
    pg.id_pago,
    DATE(pg.fecha_pago) AS fecha,
    pg.fecha_pago,
    p.folio,
    c.nombre AS cliente,
    pg.metodo_pago,
    pg.importe
FROM pagos pg
INNER JOIN pedidos p ON pg.id_pedido = p.id_pedido
INNER JOIN clientes c ON p.id_cliente = c.id_cliente;

-- Vista de catálogo de clientes y servicios 
CREATE VIEW vw_clientes AS
SELECT id_cliente, nombre, telefono, activo, IF(activo = TRUE, 'Activo', 'Retirado') AS estatus
FROM clientes;

CREATE VIEW vw_servicios AS
SELECT id_servicio, nombre, descripcion, precio_vigente, activo, IF(activo = TRUE, 'Disponible', 'Desactivado') AS disponibilidad
FROM servicios;