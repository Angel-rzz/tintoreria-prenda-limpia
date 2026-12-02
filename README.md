# Tintorería Prenda Limpia: Sistema de recepción y seguimiento de pedidos

- **Alumno:** Angel Uriel Ramirez Martinez
- **Materia:** Bases de datos
- **Universidad:** AMERIKE

Proyecto académico de base de datos en MySQL con un programa de consola en Python. Permite registrar clientes, servicios, pedidos con sus prendas, pagos y entregas, y consultar los informes del negocio.

## 1. Requisitos

- MySQL 8.x o MariaDB, con una cuenta administradora para preparar la base.
- Python 3.9 o superior.
- Librería pymysql (instalación: pip install pymysql).

## 2. Estructura del repositorio

- crud_tintoreria.py: programa de consola.
- database/
  - estructura_bd_tintoreria.sql
  - vistas_tintoreria.sql
  - funciones_tintoreria.sql
  - triggers_tintoreria.sql
  - procedimientos_tintoreria.sql
  - datos_ejemplo.sql
  - usuario_tintoreria.sql
- docs/
  - diagrama_er.png: diagrama entidad-relación.
- README.md: documentación y matriz de pruebas.

## 3. Preparación de la base de datos

Los archivos se ejecutan en el siguiente orden con la cuenta administradora (por ejemplo, root). Esa cuenta solo sirve para preparar la base; el programa nunca la utiliza.

| Orden | Archivo | Qué hace |
|---|---|---|
| 1 | estructura_bd_tintoreria.sql | Crea la base prenda_limpia y sus tablas con llaves y restricciones. |
| 2 | vistas_tintoreria.sql | Crea las vistas de consulta. |
| 3 | funciones_tintoreria.sql | Crea las funciones almacenadas. |
| 4 | triggers_tintoreria.sql | Crea los triggers, que usan la función del total de pedido. |
| 5 | procedimientos_tintoreria.sql | Crea los procedimientos almacenados. |
| 6 | datos_ejemplo.sql | Carga los datos ficticios de demostración. |
| 7 | usuario_tintoreria.sql | Crea el usuario de la aplicación y le asigna permisos. |


**Nota:** los datos de ejemplo se cargan después de los triggers para que el indicador pagado de los pedidos con pago se active automáticamente y los totales se calculen con la función correspondiente.

## 4. Ejecución del programa

Desde la carpeta del proyecto se inicia con: python crud_tintoreria.py

El programa solicita usuario y contraseña (la contraseña no se muestra al escribirla), se conecta a localhost en la base prenda_limpia y rechaza los usuarios root, admin y administrator.

## 5. Credenciales de prueba

| Dato | Valor |
|---|---|
| Servidor | localhost |
| Base de datos | prenda_limpia |
| Usuario de aplicación | user_pl |
| Contraseña | Se entrega al docente por un medio privado, fuera del repositorio. |

La aplicación no guarda credenciales en archivos: se capturan al iniciar sesión, por lo que no hay contraseñas en el código ni en el historial de Git.

- **Acciones permitidas:** SELECT, INSERT, UPDATE, DELETE y EXECUTE únicamente sobre prenda_limpia.
- **Acciones no permitidas:** crear o eliminar bases y tablas, otorgar permisos, administrar el servidor y acceder a otras bases de datos.

## 6. Uso del programa

Al iniciar sesión aparece el menú principal:

- 1. Gestión de clientes
- 2. Catálogo de servicios
- 3. Pedidos de trabajo y prendas
- 4. Pagos y entregas
- 5. Consultas e informes
- 0. Salir del sistema

**Clientes:** alta, consulta, búsqueda por nombre o teléfono, modificación, retiro o reactivación e historial de pedidos.

**Servicios:** alta, consulta, modificación de nombre, descripción y precio, y activación o desactivación.

**Pedidos:** se elige el cliente y la fecha estimada de entrega, se capturan las prendas y a cada una se le asignan sus servicios. El sistema muestra el folio y el total, y pide confirmación antes de guardar. También permite corregir pedidos recibidos, consultar el detalle por folio, buscar por varios criterios, avanzar el estado (en_proceso y listo) y cancelar.

**Pagos y entregas:** registro del pago único (efectivo, tarjeta o transferencia) y de la entrega indicando quién recoge el pedido.

**Informes:** pedidos operativos, listos, atrasados, pendientes de cobro, ingresos por día o periodo, prendas procesadas y servicios más solicitados.

**Flujo completo de demostración:** elegir cliente, crear pedido con prendas y servicios, pasarlo a en_proceso y a listo, registrar el pago, registrar la entrega y consultar los ingresos.

## 7. Modelo entidad-relación

El diagrama se entrega como archivo independiente en docs/diagrama_er.png. La base se compone de seis tablas:

- **clientes:** datos de contacto y estado de actividad. Un cliente puede tener muchos pedidos (1 a N).
- **pedidos:** folio único, fechas, estado, indicador de pago, total y datos de entrega. Cada pedido pertenece a un solo cliente y contiene una o varias prendas (1 a N).
- **prendas:** descripción, cantidad y observaciones de cada pieza recibida dentro de un pedido.
- **servicios:** catálogo con precio vigente y disponibilidad.
- **detalle_prenda_servicio:** tabla intermedia entre prendas y servicios. Resuelve la relación de muchos a muchos y guarda el precio acordado y el subtotal.
- **pagos:** un pago por pedido (1 a 1) con fecha, importe y método.

**Decisiones de diseño**

- El precio acordado se guarda en detalle_prenda_servicio, de modo que un cambio en el catálogo no altera pedidos anteriores.
- Los datos del cliente solo existen en clientes; los pedidos los referencian por llave foránea y no repiten nombre ni teléfono.
- La restricción UNIQUE sobre pagos.id_pedido garantiza un solo pago por pedido desde la propia estructura.
- Las llaves foráneas hacia clientes, servicios y pagos usan ON DELETE RESTRICT para proteger el historial. Solo prendas y detalle usan CASCADE, porque no tienen sentido sin su pedido.

## 8. Supuestos y consideraciones

### 8.1 Funcionamiento del negocio

- Un cliente puede tener varios pedidos y cada pedido pertenece a un solo cliente.
- Un pedido incluye una o varias prendas, y cada prenda uno o varios servicios del catálogo.
- Cada pedido se paga en una sola operación; no se manejan abonos ni pagos parciales.
- Un pedido solo puede entregarse si está en estado listo y ya está pagado.
- El flujo de estados es recibido, en_proceso, listo y entregado. Un pedido puede cancelarse y, una vez cancelado, ya no cambia de estado. La entrega no se realiza desde el cambio de estado sino desde la opción de registrar entrega, para exigir el nombre de quien recoge.

### 8.2 Decisiones de diseño de la base de datos

- **Campo pagado en pedidos:** el requerimiento pide distinguir los pedidos pagados de los pendientes de cobro, pero no indica cómo representarlo. Se agregó un indicador booleano separado del estado para no mezclar el avance del trabajo con el cobro. El trigger de pagos lo actualiza.
- **Campo activo en clientes y servicios:** el retiro o la desactivación es lógico, de modo que nunca se borran registros con historial y los retirados dejan de poder usarse en pedidos nuevos.
- **Totales almacenados:** subtotal (en el detalle) y total (en el pedido) se guardan en lugar de calcularse en cada consulta. Los triggers y la función fn_total_pedido los mantienen sincronizados.
- **Precio por pieza:** el precio del catálogo se toma como precio por pieza, por lo que el subtotal es el precio acordado multiplicado por la cantidad de la prenda.
- **Sin servicios repetidos en una prenda:** una restricción UNIQUE sobre prenda y servicio evita agregar el mismo servicio dos veces a la misma prenda.
- **Datos de entrega dentro de pedidos:** como el pedido se entrega completo y una sola vez, fecha_entrega_real y persona_recibe son columnas del propio pedido, sin tabla aparte.
- **Folio:** tiene el formato PL-AAAA-NNNN (por ejemplo, PL-2026-0001) y se guarda en un VARCHAR(20) único.
- **Fechas con hora:** la recepción y el pago se guardan como DATETIME para ordenar los movimientos de un mismo día. La fecha estimada de entrega es solo DATE.
- **Sin empleados:** no se lleva control de qué empleado realizó cada operación ni cuentas internas de usuario.

### 8.3 Reglas aplicadas en procedimientos y programa

- Solo se pueden agregar o quitar prendas y servicios mientras el pedido está en estado recibido. Antes de pasar a en_proceso se valida que tenga al menos una prenda y que cada prenda tenga al menos un servicio.
- Solo se pueden asignar servicios activos y solo se pueden crear pedidos para clientes activos.
- No se puede retirar a un cliente que tenga pedidos en curso o listos para entregar.
- La fecha estimada de entrega no puede ser anterior a la fecha actual.
- Un pedido se considera atrasado cuando su fecha estimada ya pasó y todavía no está entregado ni cancelado.
- Los pedidos cancelados no se cuentan en el informe de prendas procesadas ni en el de servicios más solicitados.

### 8.4 Programa en Python

- Interfaz de consola con menús numerados, conectada a un servidor MySQL local.
- Las fechas se capturan con el formato AAAA-MM-DD.
- Las operaciones de escritura se confirman con commit(); ante cualquier error se ejecuta rollback() y se muestra el mensaje de la base de datos.
- Los campos de texto son obligatorios, salvo los marcados como opcionales (descripción del servicio y observaciones de la prenda).

### 8.5 Fuera del alcance

No se contemplan sucursales, reembolsos, pagos parciales, descuentos ni impuestos, inventario de materiales, facturación electrónica, integración con terminales bancarias, notificaciones al cliente ni interfaz web o móvil.

## 9. Objetos de base de datos obligatorios

### 9.1 Usuario de aplicación (usuario_tintoreria.sql)

Se crea el usuario user_pl@localhost con los permisos SELECT, INSERT, UPDATE, DELETE y EXECUTE solo sobre prenda_limpia. No tiene permisos de administración ni acceso a otras bases. La base y el usuario los crea la cuenta administradora; el programa opera únicamente con user_pl y además bloquea por nombre las cuentas root, admin y administrator.

### 9.2 Vistas (vistas_tintoreria.sql)

| Vista | Contenido | Uso en el programa |
|---|---|---|
| vw_clientes | Clientes con estatus legible (Activo o Retirado). | Lista y selección de clientes. |
| vw_servicios | Catálogo con disponibilidad. | Consulta del catálogo y selección de servicios. |
| vw_pedidos_resumen | Pedido con cliente, estado, total, estatus de cobro, atraso, entrega y pago. | Historial por cliente y búsqueda de pedidos. |
| vw_detalle_pedidos | Pedido con prendas, servicios, precios acordados, subtotales y pago. | Detalle por folio y corrección de pedidos. |
| vw_pedidos_operativos | Pedidos recibidos, en proceso y listos. | Seguimiento, entregas e informes de listos y atrasados. |
| vw_pedidos_pendientes_cobro | Pedidos sin pago, excluyendo cancelados. | Registro de pagos e informe de pendientes de cobro. |
| vw_ingresos | Pagos con fecha, folio, cliente y método. | Informe de ingresos por periodo. |

### 9.3 Procedimientos almacenados (procedimientos_tintoreria.sql)

| Procedimiento | Función |
|---|---|
| sp_cliente_alta, sp_cliente_modificar, sp_cliente_cambiar_estatus, sp_cliente_buscar | Alta, edición, retiro o reactivación y búsqueda de clientes. |
| sp_servicio_alta, sp_servicio_modificar, sp_servicio_cambiar_disponibilidad | Gestión del catálogo; rechazan precios negativos y nombres repetidos. |
| sp_pedido_crear | Crea el pedido, genera el folio y valida cliente activo y fecha. |
| sp_pedido_agregar_prenda, sp_pedido_eliminar_prenda | Alta y baja de prendas mientras el pedido está en recibido. |
| sp_prenda_agregar_servicio | Asocia un servicio activo y conserva el precio vigente como precio acordado. |
| sp_pedido_validar_integridad | Verifica que el pedido tenga prendas y que cada prenda tenga servicios. |
| sp_pedido_actualizar_estado | Controla las transiciones permitidas y la cancelación. |
| sp_pedido_buscar | Búsqueda por folio, cliente, fechas o estado. |
| sp_pago_registrar | Registra el pago único; las demás reglas las aplica el trigger. |
| sp_pedido_registrar_entrega | Registra la entrega solo si el pedido está listo y pagado. |
| sp_reporte_servicios_solicitados | Informe de servicios más solicitados en un periodo. |

Los procedimientos validan los datos y lanzan errores con SIGNAL SQLSTATE '45000' y un mensaje comprensible. El programa captura ese error y lo muestra.

### 9.4 Funciones almacenadas (funciones_tintoreria.sql)

| Función | Devuelve | Dónde se usa |
|---|---|---|
| fn_total_pedido(id_pedido) | Suma de los subtotales del pedido. | Triggers del detalle, eliminación de prendas y resumen al crear un pedido. |
| fn_ingresos_periodo(inicio, fin) | Total de pagos del periodo (0 si no hay pagos). | Informe de ingresos. |
| fn_prendas_procesadas_periodo(inicio, fin) | Número de prendas recibidas en el periodo, sin cancelados. | Informe de prendas procesadas. |

### 9.5 Triggers (triggers_tintoreria.sql)

| Trigger | Evento | Qué hace | Cómo se probó |
|---|---|---|---|
| trg_antes_insertar_pago | BEFORE INSERT en pagos | Rechaza el pago si el pedido no existe, está cancelado, ya está pagado o el importe no coincide con el total. | Pago de 300 contra un total de 120 (P13). |
| trg_despues_insertar_pago | AFTER INSERT en pagos | Marca pedidos.pagado como verdadero. | Pago del pedido PL-2026-0007, que pasó a Pagado (P12). |
| trg_despues_insertar_detalle | AFTER INSERT en detalle_prenda_servicio | Recalcula el total del pedido. | Total de 400 al crear PL-2026-0006 (P06 y P16). |
| trg_despues_eliminar_detalle | AFTER DELETE en detalle_prenda_servicio | Recalcula el total del pedido. | Al quitar una prenda el total bajó de 400 a 160 (P16). |


### 9.6 Calidad y seguridad del acceso

- Todas las consultas del programa usan parámetros (%s) con pymysql; no se concatena texto del usuario en el SQL.
- El pedido completo (encabezado, prendas y servicios) se guarda en una sola transacción: se confirma con commit() solo si el usuario acepta y cualquier error o cancelación ejecuta rollback().
- No se almacenan identificaciones oficiales, datos bancarios ni fotografías.

## 10. Matriz de pruebas

Las pruebas se ejecutaron desde el programa de consola con el usuario user_pl.

| ID | Escenario y pasos | Resultado esperado | Resultado obtenido / evidencia | Estado |
|---|---|---|---|---|
| P01 | Iniciar el programa con la configuración de base de datos entregada. | El programa conecta usando el usuario de aplicación y muestra el menú inicial. | Con el usuario user_pl el programa se conectó a prenda_limpia y mostró el menú principal TINTORERIA PRENDA LIMPIA. | Aprobada |
| P02 | Revisar los permisos del usuario de aplicación e intentar conectarse a otra base o ejecutar una acción administrativa. | El acceso al proyecto funciona; el acceso ajeno o la acción administrativa es denegado. No se usa root desde el programa. | El programa opera con user_pl, que en usuario_tintoreria.sql solo recibe SELECT, INSERT, UPDATE, DELETE y EXECUTE sobre prenda_limpia. Al no tener privilegios globales ni sobre otras bases, MySQL deniega con esa cuenta CREATE DATABASE, GRANT y el acceso a otros esquemas. La función conectar() del programa rechaza root, admin y administrator antes de abrir la conexión. | Aprobada |
| P03 | Registrar un cliente con nombre y teléfono válidos y consultarlo. | El cliente se guarda una sola vez y puede localizarse con sus datos. | Se registraron los clientes Luis (ID 7) y paco (ID 8); cada uno aparece una sola vez en la lista de clientes. | Aprobada |
| P04 | Intentar registrar un cliente sin un dato obligatorio. | La operación se rechaza con un mensaje comprensible y no se guarda un registro incompleto. | Al dejar vacío el nombre el programa respondió "Campo obligatorio." y volvió a solicitarlo sin enviar nada a la base. Además sp_cliente_alta rechaza nombre o teléfono vacíos con el mensaje "Error: El nombre y el teléfono del cliente son obligatorios." | Aprobada |
| P05 | Registrar un servicio con precio válido y después intentar registrar un precio negativo. | El precio válido se guarda; el precio negativo es rechazado. | El servicio Secado con precio 100 se guardó con ID 6. Con un precio negativo, sp_servicio_alta lanza "Error: El precio del servicio no puede ser negativo." y la columna precio_vigente tiene además la restricción CHECK (precio_vigente >= 0), por lo que no se guarda el registro. | Aprobada |
| P06 | Crear un pedido para un cliente con dos prendas y asociar uno o más servicios a cada una. | El folio identifica el pedido y cada prenda conserva su descripción, servicios y precios acordados. | Pedido PL-2026-0006 para Carlos Mendoza Ruiz: Saco (Planchado 35 y Tratamiento de manchas 45, por 2 piezas) y Pantalón (Lavado normal 60, por 4 piezas). Total de 400.00. | Aprobada |
| P07 | Intentar crear un pedido sin prendas, una prenda sin servicio o asignar un servicio desactivado. | La operación se rechaza con un mensaje claro y no quedan registros incompletos. | sp_pedido_validar_integridad se ejecuta antes de confirmar y rechaza el pedido sin prendas ("El pedido debe incluir al menos una prenda.") y la prenda sin servicio ("Todas las prendas del pedido deben tener al menos un servicio asignado."). sp_prenda_agregar_servicio rechaza servicios desactivados; el servicio 5 (Teñido textil) no aparece entre los servicios ofrecidos al capturar un pedido. Como la transacción no se confirma ante un error, no quedan registros incompletos. | Aprobada |
| P08 | Cambiar el precio de un servicio después de registrarlo en un pedido existente. | El catálogo muestra el nuevo precio y el pedido anterior conserva los importes originales. | El precio de Secado cambió de 100 a 10 en el catálogo y los pedidos existentes conservaron sus importes (PL-2026-0001 a 0005 siguen en 120, 140, 120, 120 y 120). El precio se conserva porque sp_prenda_agregar_servicio copia precio_vigente a detalle_prenda_servicio.precio_acordado, y los totales se calculan con esos subtotales, no con el catálogo. | Aprobada |
| P09 | Consultar desde el programa el detalle del pedido mediante la vista correspondiente. | Se muestran cliente, folio, prendas, servicios, precios, total, estado y datos de pago correctamente. | La consulta por folio sobre vw_detalle_pedidos mostró PL-2026-0006 con cliente, teléfono, fechas, estado, prendas, servicios, precios acordados, subtotales (70, 90 y 240) y total del pedido. | Aprobada |
| P10 | Actualizar el pedido de recibido a en proceso y luego a listo para entregar. | Las transiciones válidas funcionan y el pedido aparece en las consultas de seguimiento correspondientes. | PL-2026-0006 y PL-2026-0007 pasaron de recibido a en_proceso y luego a listo, y en cada paso aparecieron con su estado actualizado en la lista de seguimiento. | Aprobada |
| P11 | Intentar saltar una etapa, avanzar un pedido cancelado o modificar sus prendas después de iniciar el proceso. | La operación no permitida se rechaza y el estado y detalle permanecen consistentes. | Pasar PL-2026-0006 de recibido a listo fue rechazado con "Solo un pedido EN PROCESO puede pasar a LISTO PARA ENTREGAR." Cambiar el estado de los pedidos entregados 1 y 3 fue rechazado con "Un pedido ya entregado no puede modificar su estado." sp_pedido_actualizar_estado rechaza cualquier cambio de un pedido cancelado, y sp_pedido_agregar_prenda y sp_pedido_eliminar_prenda solo operan con el pedido en recibido. | Aprobada |
| P12 | Registrar el pago exacto de un pedido no cancelado. | El pago se guarda una sola vez y el trigger marca el pedido como pagado. | Pago de 285.00 con tarjeta para PL-2026-0007; el programa informó el pago, el pedido aparece como Pagado en la lista de entregas y el ingreso se registró en vw_ingresos. | Aprobada |
| P13 | Intentar pagar un pedido inexistente o cancelado, registrar un importe distinto o registrar un segundo pago. | Cada caso inválido es rechazado; no aparecen pagos duplicados ni un pedido falsamente pagado. | Un importe de 300 contra un total de 120 fue rechazado con "El importe del pago debe ser exactamente igual al total acordado del pedido." Dos intentos de segundo pago para el pedido 5 fueron rechazados por la restricción única de pagos.id_pedido (Duplicate entry '5' for key 'pagos.id_pedido'). Para pedidos inexistentes o cancelados, trg_antes_insertar_pago lanza "El pedido especificado no existe." y "No se puede registrar el pago de un pedido cancelado."; PL-2026-0006, cancelado, no aparece en la lista de pedidos por cobrar. | Aprobada |
| P14 | Intentar entregar un pedido que no está listo o no tiene pago. | La entrega se impide y el programa informa qué requisito falta. | La entrega del pedido PL-2026-0005 fue rechazada con "El pedido tiene saldo pendiente. Registre el pago antes de entregar." Para un pedido que no está listo, sp_pedido_registrar_entrega lanza "El pedido debe estar en estado LISTO PARA ENTREGAR antes de entregarse." y la lista de entregas solo muestra pedidos en estado listo. | Aprobada |
| P15 | Registrar la entrega de un pedido listo y pagado, indicando quién lo recoge. | Se guarda la fecha y el nombre de quien recoge; el pedido queda entregado y su historial se conserva. | PL-2026-0007 se entregó a "Luis"; dejó de aparecer entre los pedidos listos y su registro, con fecha de entrega y persona que recibe, permanece en la base. | Aprobada |
| P16 | Comparar el total de un pedido y los ingresos de un día con cálculos manuales a partir de los datos de prueba. | Las funciones almacenadas devuelven exactamente los totales esperados, incluso si no hay pagos en el periodo. | Total del pedido PL-2026-0006: 70 + 90 + 240 = 400, y 160 tras quitar el pantalón. Ingresos del 22 al 23 de noviembre: 120 + 140 = 260.00. Ingresos de 2026: 120 + 140 + 120 + 120 + 120 + 285 = 905.00. Para un periodo sin pagos, fn_ingresos_periodo usa COALESCE y devuelve 0.00. | Aprobada |
| P17 | Consultar desde el menú pedidos atrasados, en proceso, listos para entregar, pendientes de cobro e ingresos del periodo. | Los resultados coinciden con los estados y fechas de los datos de prueba y se consultan mediante las vistas definidas. | Operativos, listos y atrasados se consultan en vw_pedidos_operativos (PL-2026-0005 aparece como listo y ATRASADO) y los ingresos en vw_ingresos. vw_pedidos_pendientes_cobro filtra pagado = FALSE y estado distinto de cancelado; con los datos cargados después de los triggers (sección 3) los pedidos con pago quedan como pagados, y un pedido sin pago, como PL-2026-0007 antes de cobrarse, aparece en la lista. | Aprobada |
| P18 | Consultar el número de prendas y los servicios más solicitados durante un periodo. | El informe muestra cantidades correctas y no cuenta pedidos cancelados como trabajos completados. | Del 22 al 23 de noviembre: 3 prendas procesadas. De todo 2026: 12 prendas, con Planchado (2 veces, 7 piezas), Lavado normal (2 veces, 5 piezas) y Lavado en seco (3 veces, 3 piezas). El pedido cancelado PL-2026-0006 no se cuenta. | Aprobada |
| P19 | Retirar de uso a un cliente o desactivar un servicio que tenga pedidos históricos y consultar dichos pedidos. | Se conserva el historial sin permitir nuevas operaciones que utilicen el registro retirado. | Los clientes 5 y 9 están retirados y el servicio 5 está desactivado; ninguno aparece al crear un pedido nuevo. El retiro es lógico (campo activo) y las llaves foráneas usan ON DELETE RESTRICT, por lo que los pedidos y pagos históricos siguen consultándose en vw_pedidos_resumen. sp_pedido_crear rechaza clientes retirados y sp_prenda_agregar_servicio rechaza servicios desactivados. | Aprobada |
| P20 | Forzar o simular un error durante el registro de un pedido con varias prendas o durante el pago. | No quedan datos parciales o inconsistentes y el programa informa que la operación falló. | El pedido completo (encabezado, prendas y servicios) se ejecuta en una sola transacción que se confirma solo al responder "s" en "Confirmar pedido?"; con "n" o ante un error de MySQL el programa ejecuta rollback() y muestra el aviso. En el pago, si el INSERT falla (como en los rechazos de P13), el trigger posterior no se ejecuta y el pedido no queda marcado como pagado. | Aprobada |
| P21 | Introducir texto con comillas o caracteres inesperados en un campo de búsqueda o captura. | El dato se maneja de forma segura: no altera la consulta ni permite ejecutar instrucciones SQL no solicitadas. | La búsqueda de cliente con el texto '' respondió "Sin registros." sin errores ni cambios en la consulta, porque el valor viaja como parámetro (%s) de pymysql. | Aprobada |
| P22 | Salir del programa y volver a iniciarlo; consultar pedidos, pagos y entregas registrados. | Los datos persisten y pueden consultarse nuevamente. | Al iniciar nuevas sesiones, los clientes, pedidos, pagos y entregas registrados en sesiones anteriores (clientes 7 a 9, pedidos PL-2026-0006 y 0007, pago de 285.00 y entrega a Luis) se consultan sin cambios, porque cada operación se confirma con commit() en MySQL. | Aprobada |

