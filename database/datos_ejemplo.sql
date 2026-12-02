INSERT INTO clientes (nombre, telefono, activo) VALUES
('Ana María López', '3312345678', TRUE),
('Carlos Mendoza Ruiz', '3398765432', TRUE),
('Sofía Ramírez Torres', '3355443322', TRUE),
('Jorge Hernández Gómez', '3311223344', TRUE),
('Elena Castro Díaz', '3366778899', FALSE);

INSERT INTO servicios (nombre, descripcion, precio_vigente, activo) VALUES
('Lavado en seco', 'Limpieza especializada en seco para prendas delicadas', 120.00, TRUE),
('Lavado normal', 'Lavado con agua y detergente biodegradable', 60.00, TRUE),
('Planchado', 'Planchado a vapor y entrega en gancho', 35.00, TRUE),
('Tratamiento de manchas', 'Aplicación de desmanchador especializado previo al lavado', 45.00, TRUE),
('Teñido textil', 'Restauración de color en prendas de algodón', 180.00, FALSE);

INSERT INTO pedidos (folio, id_cliente, fecha_recepcion, fecha_estimada_entrega, estado, total, fecha_entrega_real, persona_recibe) VALUES
('PL-2026-0001', 1, '2026-11-20 09:30:00', '2026-11-22', 'entregado', 120.00, '2026-11-22 17:15:00', 'Ana María López'),
('PL-2026-0002', 2, '2026-11-21 11:00:00', '2026-11-23', 'entregado', 140.00, '2026-11-23 14:20:00', 'Luis Mendoza'),
('PL-2026-0003', 3, '2026-11-22 16:45:00', '2026-11-24', 'entregado', 120.00, '2026-11-24 12:10:00', 'Sofía Ramírez Torres'),
('PL-2026-0004', 4, '2026-11-23 10:15:00', '2026-11-25', 'entregado', 120.00, '2026-11-24 18:00:00', 'Jorge Hernández Gómez'),
('PL-2026-0005', 1, '2026-11-24 08:50:00', '2026-11-26', 'listo', 120.00, NULL, NULL);

INSERT INTO prendas (id_pedido, descripcion, cantidad, observaciones) VALUES
(1, 'Saco azul marino de lana', 1, 'Mancha de café en la solapa izquierda'),
(2, 'Camisas blancas de vestir', 4, 'Sin botones faltantes'),
(3, 'Vestido negro largo de fiesta', 1, 'Tela delicada con pedrería'),
(4, 'Pantalones grises de vestir', 2, 'Desgaste ligero en bastilla'),
(5, 'Abrigo beige de invierno', 1, 'Sin observaciones');

INSERT INTO detalle_prenda_servicio (id_prenda, id_servicio, precio_acordado, subtotal) VALUES
(1, 1, 120.00, 120.00),
(2, 3, 35.00, 140.00),
(3, 1, 120.00, 120.00),
(4, 2, 60.00, 120.00),
(5, 1, 120.00, 120.00);

INSERT INTO pagos (id_pedido, fecha_pago, importe, metodo_pago) VALUES
(1, '2026-11-22 17:14:00', 120.00, 'efectivo'),
(2, '2026-11-23 14:19:00', 140.00, 'tarjeta'),
(3, '2026-11-24 12:09:00', 120.00, 'transferencia'),
(4, '2026-11-24 17:59:00', 120.00, 'efectivo'),
(5, '2026-11-24 18:30:00', 120.00, 'tarjeta');