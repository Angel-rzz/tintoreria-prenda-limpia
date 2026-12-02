
import getpass
import pymysql
from pymysql import MySQLError

# configuracion base del servidor
HOST = "localhost"
BASE_DATOS = "prenda_limpia"


# establece la conexion pidiendo credenciales y bloqueando usuarios administradores
def conectar():
    print("*** INICIO DE SESION - PRENDA LIMPIA ***")
    usuario = input("Usuario: ").strip()
    contrasena = getpass.getpass("Contrasena: ")

    if usuario.lower() in ("root", "admin", "administrator"):
        raise PermissionError("Acceso denegado: No se permite conectar como administrador.")

    return pymysql.connect(
        host=HOST, user=usuario, password=contrasena, database=BASE_DATOS, charset="utf8mb4"
    )


# imprime en consola los registros devueltos por una consulta o procedimiento
def mostrar(cursor):
    filas = cursor.fetchall()
    if not filas:
        print("\nSin registros.")
        return
    cols = [c[0] for c in cursor.description]
    print("\n" + " | ".join(cols))
    for fila in filas:
        print(" | ".join("" if d is None else str(d) for d in fila))


# solicita una cadena de texto y valida si es obligatoria u opcional
def pedir_texto(msg, opcional=False):
    while True:
        val = input(msg).strip()
        if val == "" and not opcional:
            print("Campo obligatorio.")
            continue
        return val if val != "" else None


# solicita un numero entero o decimal validando el tipo de dato
def pedir_num(msg, decimal=False):
    while True:
        try:
            return float(input(msg)) if decimal else int(input(msg))
        except ValueError:
            print("Ingrese un numero valido.")


# muestra el mensaje de error generado por la base de datos o los triggers
def err_bd(e):
    print(f"\n[Aviso] {e.args[1] if len(e.args) >= 2 else e}")


# apartado 1: gestion de clientes
def menu_clientes(conn):
    while True:
        print(
            "\n*** 1. GESTION DE CLIENTES ***\n"
            "1. Registrar nuevo cliente\n"
            "2. Consultar lista completa de clientes\n"
            "3. Buscar cliente por nombre o telefono\n"
            "4. Modificar datos de un cliente\n"
            "5. Retirar de uso o reactivar cliente\n"
            "6. Consultar historial de pedidos de un cliente\n"
            "0. Volver al menu principal"
        )
        op = input("Opcion: ").strip()
        try:
            with conn.cursor() as c:
                if op == "1":
                    c.execute("CALL sp_cliente_alta(%s, %s, @id)", (pedir_texto("Nombre: "), pedir_texto("Telefono: ")))
                    c.execute("SELECT @id")
                    conn.commit()
                    print(f"Cliente registrado con ID: {c.fetchone()[0]}")
                elif op == "2":
                    c.execute("SELECT * FROM vw_clientes")
                    mostrar(c)
                elif op == "3":
                    c.execute("CALL sp_cliente_buscar(%s)", (pedir_texto("Nombre o telefono: "),))
                    mostrar(c)
                elif op == "4":
                    c.execute("CALL sp_cliente_modificar(%s, %s, %s)", (
                        pedir_num("ID cliente: "), pedir_texto("Nuevo nombre: "), pedir_texto("Nuevo telefono: ")
                    ))
                    conn.commit()
                    print("Cliente actualizado.")
                elif op == "5":
                    c.execute("CALL sp_cliente_cambiar_estatus(%s, %s)", (
                        pedir_num("ID cliente: "), bool(pedir_num("1=Reactivar, 0=Retirar: "))
                    ))
                    conn.commit()
                    print("Estatus actualizado.")
                elif op == "6":
                    c.execute("SELECT * FROM vw_pedidos_resumen WHERE id_cliente = %s", (pedir_num("ID cliente: "),))
                    mostrar(c)
                elif op == "0":
                    break
        except MySQLError as e:
            conn.rollback()
            err_bd(e)


# apartado 2: catalogo de servicios
def menu_servicios(conn):
    while True:
        print(
            "\n*** 2. CATALOGO DE SERVICIOS ***\n"
            "1. Registrar nuevo servicio en catalogo\n"
            "2. Consultar catalogo de servicios\n"
            "3. Modificar nombre, descripcion o precio de servicio\n"
            "4. Activar o desactivar disponibilidad de servicio\n"
            "0. Volver al menu principal"
        )
        op = input("Opcion: ").strip()
        try:
            with conn.cursor() as c:
                if op == "1":
                    c.execute("CALL sp_servicio_alta(%s, %s, %s, @id)", (
                        pedir_texto("Nombre: "), pedir_texto("Descripcion: ", True), pedir_num("Precio: ", True)
                    ))
                    c.execute("SELECT @id")
                    conn.commit()
                    print(f"Servicio registrado con ID: {c.fetchone()[0]}")
                elif op == "2":
                    c.execute("SELECT * FROM vw_servicios")
                    mostrar(c)
                elif op == "3":
                    c.execute("CALL sp_servicio_modificar(%s, %s, %s, %s)", (
                        pedir_num("ID servicio: "), pedir_texto("Nombre: "),
                        pedir_texto("Descripcion: ", True), pedir_num("Precio: ", True)
                    ))
                    conn.commit()
                    print("Servicio actualizado.")
                elif op == "4":
                    c.execute("CALL sp_servicio_cambiar_disponibilidad(%s, %s)", (
                        pedir_num("ID servicio: "), bool(pedir_num("1=Activar, 0=Desactivar: "))
                    ))
                    conn.commit()
                    print("Disponibilidad actualizada.")
                elif op == "0":
                    break
        except MySQLError as e:
            conn.rollback()
            err_bd(e)


# funcion auxiliar para registrar prendas y asociar sus servicios a un pedido
def capturar_prendas(c, id_pedido):
    while True:
        c.execute("CALL sp_pedido_agregar_prenda(%s, %s, %s, %s, @idp)", (
            id_pedido, pedir_texto("Prenda: "), pedir_num("Cantidad: "), pedir_texto("Observaciones: ", True)
        ))
        c.execute("SELECT @idp")
        id_prenda = c.fetchone()[0]

        c.execute("SELECT id_servicio, nombre, precio_vigente FROM vw_servicios WHERE activo = TRUE")
        mostrar(c)
        while True:
            c.execute("CALL sp_prenda_agregar_servicio(%s, %s)", (id_prenda, pedir_num("ID servicio: ")))
            if input("Otro servicio para esta prenda? (s/n): ").lower() != "s":
                break
        if input("Otra prenda para este pedido? (s/n): ").lower() != "s":
            break


# apartado 3: pedidos de trabajo y prendas
def menu_pedidos(conn):
    while True:
        print(
            "\n*** 3. PEDIDOS DE TRABAJO Y PRENDAS ***\n"
            "1. Crear nuevo pedido con prendas y servicios\n"
            "2. Corregir pedido (agregar o quitar prendas en estado recibido)\n"
            "3. Consultar detalle completo de un pedido por folio\n"
            "4. Buscar pedidos por folio, cliente, fechas o estado\n"
            "5. Actualizar avance o cancelar pedido\n"
            "0. Volver al menu principal"
        )
        op = input("Opcion: ").strip()
        try:
            with conn.cursor() as c:
                if op == "1":
                    c.execute("SELECT id_cliente, nombre, telefono FROM vw_clientes WHERE activo = TRUE")
                    mostrar(c)
                    c.execute("CALL sp_pedido_crear(%s, %s, @id, @folio)", (
                        pedir_num("ID cliente: "), pedir_texto("Fecha entrega (AAAA-MM-DD): ")
                    ))
                    c.execute("SELECT @id, @folio")
                    id_pedido, folio = c.fetchone()
                    print(f"Folio generado: {folio}")
                    capturar_prendas(c, id_pedido)
                    c.execute("CALL sp_pedido_validar_integridad(%s)", (id_pedido,))
                    c.execute("SELECT fn_total_pedido(%s)", (id_pedido,))
                    print(f"Total del pedido: ${c.fetchone()[0]}")
                    if input("Confirmar pedido? (s/n): ").lower() == "s":
                        conn.commit()
                        print("Pedido guardado.")
                    else:
                        conn.rollback()
                        print("Pedido cancelado.")
                elif op == "2":
                    folio = pedir_texto("Folio del pedido (solo RECIBIDO): ")
                    c.execute("SELECT id_pedido, id_prenda, prenda, cantidad, servicio, subtotal FROM vw_detalle_pedidos WHERE folio = %s", (folio,))
                    mostrar(c)
                    acc = input("1=Agregar prenda, 2=Eliminar prenda: ").strip()
                    if acc == "1":
                        c.execute("SELECT id_pedido FROM vw_pedidos_resumen WHERE folio = %s", (folio,))
                        id_ped = c.fetchone()[0]
                        capturar_prendas(c, id_ped)
                        c.execute("CALL sp_pedido_validar_integridad(%s)", (id_ped,))
                    elif acc == "2":
                        c.execute("CALL sp_pedido_eliminar_prenda(%s)", (pedir_num("ID prenda a quitar: "),))
                    conn.commit()
                    print("Pedido corregido.")
                elif op == "3":
                    c.execute("SELECT * FROM vw_detalle_pedidos WHERE folio = %s", (pedir_texto("Folio: "),))
                    mostrar(c)
                elif op == "4":
                    c.execute("CALL sp_pedido_buscar(%s, %s, %s, %s, %s)", (
                        pedir_texto("Folio (Enter=todos): ", True),
                        pedir_texto("Cliente (Enter=todos): ", True),
                        pedir_texto("Fecha recepcion (AAAA-MM-DD): ", True),
                        pedir_texto("Fecha estimada (AAAA-MM-DD): ", True),
                        pedir_texto("Estado (recibido/en_proceso/listo/entregado/cancelado): ", True),
                    ))
                    mostrar(c)
                elif op == "5":
                    c.execute("SELECT id_pedido, folio, cliente, estado FROM vw_pedidos_operativos")
                    mostrar(c)
                    c.execute("CALL sp_pedido_actualizar_estado(%s, %s)", (
                        pedir_num("ID pedido: "), pedir_texto("Nuevo estado (en_proceso/listo/cancelado): ").lower()
                    ))
                    conn.commit()
                    print("Estado actualizado.")
                elif op == "0":
                    break
        except MySQLError as e:
            conn.rollback()
            err_bd(e)


# apartado 4: pagos y entregas
def menu_pagos_entregas(conn):
    while True:
        print(
            "\n*** 4. PAGOS Y ENTREGAS ***\n"
            "1. Registrar pago unico de un pedido\n"
            "2. Registrar entrega de pedido listo y pagado\n"
            "0. Volver al menu principal"
        )
        op = input("Opcion: ").strip()
        try:
            with conn.cursor() as c:
                if op == "1":
                    c.execute("SELECT id_pedido, folio, cliente, total FROM vw_pedidos_pendientes_cobro")
                    mostrar(c)
                    c.execute("CALL sp_pago_registrar(%s, %s, %s)", (
                        pedir_num("ID pedido: "), pedir_num("Importe: ", True),
                        pedir_texto("Metodo (efectivo/tarjeta/transferencia): ").lower()
                    ))
                    conn.commit()
                    print("Pago registrado y pedido marcado como PAGADO.")
                elif op == "2":
                    c.execute("SELECT id_pedido, folio, cliente, total, estatus_cobro FROM vw_pedidos_operativos WHERE estado = 'listo'")
                    mostrar(c)
                    c.execute("CALL sp_pedido_registrar_entrega(%s, %s)", (
                        pedir_num("ID pedido: "), pedir_texto("Nombre de quien recibe: ")
                    ))
                    conn.commit()
                    print("Entrega registrada.")
                elif op == "0":
                    break
        except MySQLError as e:
            conn.rollback()
            err_bd(e)


# apartado 5: consultas e informes del negocio
def menu_informes(conn):
    while True:
        print(
            "\n*** 5. CONSULTAS E INFORMES ***\n"
            "1. Consultar pedidos operativos (recibidos, en proceso y listos)\n"
            "2. Consultar pedidos listos para entregar\n"
            "3. Consultar pedidos atrasados\n"
            "4. Consultar pedidos pendientes de cobro\n"
            "5. Consultar ingresos por dia o intervalo de fechas\n"
            "6. Consultar prendas procesadas y servicios mas solicitados\n"
            "0. Volver al menu principal"
        )
        op = input("Opcion: ").strip()
        try:
            with conn.cursor() as c:
                if op == "1":
                    c.execute("SELECT * FROM vw_pedidos_operativos")
                    mostrar(c)
                elif op == "2":
                    c.execute("SELECT * FROM vw_pedidos_operativos WHERE estado = 'listo'")
                    mostrar(c)
                elif op == "3":
                    c.execute("SELECT * FROM vw_pedidos_operativos WHERE estatus_tiempo = 'ATRASADO'")
                    mostrar(c)
                elif op == "4":
                    c.execute("SELECT * FROM vw_pedidos_pendientes_cobro")
                    mostrar(c)
                elif op == "5":
                    fi, ff = pedir_texto("Inicio (AAAA-MM-DD): "), pedir_texto("Fin (AAAA-MM-DD): ")
                    c.execute("SELECT fn_ingresos_periodo(%s, %s)", (fi, ff))
                    print(f"\nTotal ingresos: ${c.fetchone()[0]}")
                    c.execute("SELECT * FROM vw_ingresos WHERE fecha BETWEEN %s AND %s", (fi, ff))
                    mostrar(c)
                elif op == "6":
                    fi, ff = pedir_texto("Inicio (AAAA-MM-DD): "), pedir_texto("Fin (AAAA-MM-DD): ")
                    c.execute("SELECT fn_prendas_procesadas_periodo(%s, %s)", (fi, ff))
                    print(f"\nPrendas procesadas: {c.fetchone()[0]}")
                    c.execute("CALL sp_reporte_servicios_solicitados(%s, %s)", (fi, ff))
                    mostrar(c)
                elif op == "0":
                    break
        except MySQLError as e:
            err_bd(e)


# menu principal del sistema
def main():
    try:
        conn = conectar()
    except Exception as e:
        print(f"Error de conexion: {e}")
        return

    try:
        while True:
            print(
                "\n***** TINTORERIA PRENDA LIMPIA *****\n"
                "1. Gestion de clientes\n"
                "2. Catalogo de servicios\n"
                "3. Pedidos de trabajo y prendas\n"
                "4. Pagos y entregas\n"
                "5. Consultas e informes\n"
                "0. Salir del sistema"
            )
            op = input("Opcion: ").strip()
            if op == "1":
                menu_clientes(conn)
            elif op == "2":
                menu_servicios(conn)
            elif op == "3":
                menu_pedidos(conn)
            elif op == "4":
                menu_pagos_entregas(conn)
            elif op == "5":
                menu_informes(conn)
            elif op == "0":
                break
    finally:
        if conn.open:
            conn.close()


# punto de entrada de la aplicacion
if __name__ == "__main__":
    main()