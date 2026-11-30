extends SceneTree
## La tabla mundial contra tests/servidor_falso.py en localhost (no hay Supabase en las pruebas),
## y el modo "sin configurar": nada visible y ni una petición.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_online.gd

const CUENTA_PRUEBA := "user://cuenta_prueba.cfg"
const CLAVE := "clave-falsa"
const SECRETO := "secreto-falso"

var _fallos := 0
var J: Node
var _pid := -1
var _puerto := 0
var _avisos: Array = []  # lo que van emitiendo las señales del Online


func _initialize() -> void:
	_correr.call_deferred()


func _ok(c: bool, que: String) -> void:
	print("ok  " if c else "MAL ", que)
	if not c:
		_fallos += 1


func _correr() -> void:
	J = root.get_node("Juego")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	await comprobar_sin_configurar()
	if await _arrancar_servidor():
		await comprobar_cuenta_y_envio()
		await comprobar_pantalla()
		comprobar_utilidades_login()
		await comprobar_login()
		await comprobar_oauth()
		await comprobar_pantalla_cuenta()
	else:
		_ok(false, "arranca el servidor falso (¿hay python3?)")
	if _pid > 0:
		OS.kill(_pid)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)


func _nuevo_online(url := "", clave := "", secreto := ""):
	var o = load("res://scripts/online.gd").new()
	o.rutas_config = ["user://no_existe_online.cfg"]
	o.ruta_cuenta = CUENTA_PRUEBA
	root.add_child(o)
	if url != "":
		o.configurar(url, clave, secreto)
	o.tabla_lista.connect(func(d): _avisos.append(["tabla", d]))
	o.tabla_fallida.connect(func(t, m): _avisos.append(["fallo", t, m]))
	o.nombre_resultado.connect(func(ok, e): _avisos.append(["nombre", ok, e]))
	o.envio_terminado.connect(func(ok, e): _avisos.append(["envio", ok, e]))
	o.auth_resultado.connect(func(ok, e): _avisos.append(["auth", ok, e]))
	o.sesion_cambiada.connect(func(): _avisos.append(["sesion"]))
	return o


## Espera (como mucho 5 s de reloj) a que llegue un aviso de ese tipo y lo devuelve.
func _esperar(tipo: String) -> Array:
	var limite := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < limite:
		for i in _avisos.size():
			if _avisos[i][0] == tipo:
				return _avisos.pop_at(i)
		await _fotograma()
	return []


## Un fotograma y un respiro de reloj: con --fixed-fps los fotogramas pasan sin esperar a la red.
func _fotograma() -> void:
	OS.delay_msec(5)
	await process_frame


## Espera hasta que se cumpla la condición (como mucho 5 s de reloj).
func _hasta(condicion: Callable) -> void:
	var limite := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < limite and not condicion.call():
		await _fotograma()


func _hasta_n(fotogramas: int) -> void:
	for _i in fotogramas:
		await _fotograma()


func comprobar_sin_configurar() -> void:
	var o = _nuevo_online()
	await process_frame
	_ok(not o.activo, "sin online.cfg queda apagado")
	o.elegir_nombre("ALGUIEN")
	o.enviar_reto({"fecha": "2026-01-01", "modo": "diario", "puntos": 1, "piso": 1, "pisos": 0, "gano": false,
			"tiempo": 60, "bajas": 0, "monedas": 1, "golpes": 0})
	o.pedir_tabla("2026-01-01")
	o.pedir_historico()
	await process_frame
	_ok(o.peticiones_hechas == 0 and o.pendientes() == 0, "apagado no hace ninguna petición ni guarda cola")
	_ok(not FileAccess.file_exists(CUENTA_PRUEBA), "ni crea cuenta")
	o.configurar("", CLAVE)
	_ok(not o.activo, "sin URL sigue apagado")
	o.configurar("http://127.0.0.1:1", "")
	_ok(not o.activo, "sin clave sigue apagado")
	_ok(_avisos.size() == 1 and _avisos[0] == ["nombre", false, "apagado"], "apagado, elegir nombre contesta sin red")
	_avisos.clear()
	o.queue_free()

	# El juego entero, tal cual, sin online.cfg: ni pestaña ni peticiones aunque juegues el reto.
	var hay_cfg := FileAccess.file_exists("user://online.cfg") or FileAccess.file_exists("res://online.cfg")
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	if hay_cfg:
		print("aviso: hay un online.cfg de verdad; se salta la parte del juego sin configurar")
	else:
		var empezado: String = Progreso.reto_empezado
		m._reto.abrir()
		await process_frame
		_ok(not m._reto.hay_mundial(), "el juego sin configurar no enseña la pestaña MUNDIAL")
		m._reto.tocar(PantallaRetoCajas.MUNDIAL)
		_ok(m._reto._pestana == 0, "tocar donde iría la pestaña no hace nada")
		m._reto.visible = false
		m.empezar_reto()
		m._acabar(false)
		m._pantalla.visible = false
		_ok(m._online.peticiones_hechas == 0 and m._online.pendientes() == 0, "terminar un reto sin configurar no envía nada")
		Progreso.reto_empezado = empezado
		Progreso.guardar()
		load("res://scripts/guardado.gd").borrar()
	m._ir_al_menu()
	m.queue_free()
	await process_frame


func _arrancar_servidor() -> bool:
	var python := "python3"
	var ruta := ProjectSettings.globalize_path("res://tests/servidor_falso.py")
	for intento in 3:
		_puerto = 20000 + randi() % 20000
		_pid = OS.create_process(python, [ruta, "--puerto", str(_puerto), "--clave", CLAVE, "--secreto", SECRETO])
		if _pid <= 0:
			return false
		for _i in 50:
			var http := HTTPRequest.new()
			http.process_mode = Node.PROCESS_MODE_ALWAYS  # el menú deja el árbol en pausa
			root.add_child(http)
			http.request("http://127.0.0.1:%d/__estado" % _puerto)
			var r: Array = await http.request_completed
			http.queue_free()
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
				return true
			OS.delay_msec(100)  # con --fixed-fps los fotogramas no esperan: se espera de verdad
		OS.kill(_pid)
	return false


func _url() -> String:
	return "http://127.0.0.1:%d" % _puerto


func _resumen(puntos_extra := 0, mano := 1234.4) -> Dictionary:
	J.mejor_combo = mano
	J.fecha_reto = J.fecha_hoy()
	J.piso = 3
	J.tiempo_partida = 500.0
	J.enemigos_eliminados = 200 + puntos_extra
	J.oro_total = 80
	J.golpes = 3
	return J.resumen_reto(false)


func comprobar_cuenta_y_envio() -> void:
	# Sin red (puerto cerrado): la tabla falla con aviso y el envío se queda en cola.
	var o = _nuevo_online("http://127.0.0.1:1", CLAVE, SECRETO)
	await process_frame
	_ok(o.activo and o.dispositivo.length() == 32, "configurado: activo y con id de dispositivo al azar")
	o.pedir_tabla(J.fecha_hoy())
	var f := await _esperar("fallo")
	_ok(f.size() == 3 and f[2] == "sin_conexion", "sin conexión, la tabla avisa y no se cuelga")
	o.enviar_reto(_resumen())
	await _hasta(func(): return not o._enviando)
	_ok(o.pendientes() == 1, "sin conexión, la puntuación queda pendiente")
	o.queue_free()

	# Vuelve la red: al arrancar se recupera la cuenta y la cola, pero sin nombre no sale en la tabla.
	var a = _nuevo_online(_url(), CLAVE, SECRETO)
	_ok(a.pendientes() == 1, "la cola sobrevive a cerrar el juego")
	a._procesar_cola()
	var e := await _esperar("envio")
	_ok(e.size() == 3 and e[1] and a.pendientes() == 0 and a.token != "", "con red, se registra y envía lo pendiente")
	_ok(Online.revisar_nombre("ab") == "nombre_corto" and Online.revisar_nombre("hola_mundo") == "nombre_invalido"
			and Online.revisar_nombre("pUt4-m4dre") == "nombre_feo" and Online.revisar_nombre("tahúr uno") == "",
			"el filtro de nombres del cliente")
	a.elegir_nombre("p0llas")
	var n := await _esperar("nombre")
	_ok(n.size() == 3 and not n[1] and n[2] == "nombre_feo", "un insulto se rechaza sin ir al servidor")
	a.elegir_nombre("tahúr uno")
	n = await _esperar("nombre")
	_ok(n.size() == 3 and n[1] and a.nombre == "TAHUR-UNO", "pone nombre (limpio: mayúsculas, sin tildes)")
	a.enviar_reto(_resumen(50))
	e = await _esperar("envio")
	_ok(e.size() == 3 and e[1] and a.pendientes() == 0, "un segundo envío del mismo día se acepta como repetido y sale de la cola")

	# Otro jugador, mismo nombre: ocupado. Otro nombre y más puntos.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	var b = _nuevo_online(_url(), CLAVE, SECRETO)
	_ok(b.dispositivo != a.dispositivo and b.token == "", "otro dispositivo, otra cuenta")
	b.elegir_nombre("TAHUR-UNO")
	n = await _esperar("nombre")
	_ok(n.size() == 3 and not n[1] and n[2] == "nombre_ocupado", "nombre único")
	b.elegir_nombre("CRUPIER")
	n = await _esperar("nombre")
	_ok(n.size() == 3 and n[1], "otro nombre libre")
	var resumen_b: Dictionary = _resumen(500, 4000.2)
	_ok(resumen_b.mejor_mano == 4000 and _resumen().mejor_mano == 1234, "el resumen del reto lleva la mejor mano (mejor_combo redondeado)")
	b.enviar_reto(resumen_b)
	e = await _esperar("envio")
	_ok(e.size() == 3 and e[1], "envío del segundo jugador")

	# La tabla: orden, posición y tu fila.
	a.pedir_tabla(J.fecha_hoy())
	var t := await _esperar("tabla")
	var d: Dictionary = t[1] if t.size() == 2 else {}
	var nombres: Array = d.get("top", []).map(func(x): return x.nombre)
	_ok(nombres == ["CRUPIER", "TAHUR-UNO"], "top del día ordenado por puntos (%s)" % [nombres])
	_ok(d.get("yo") is Dictionary and int(d.yo.pos) == 2 and d.top[1].yo and not d.top[0].yo, "tu posición y tu fila marcada")
	_ok(int(d.top[0].piso) == 3 and int(d.top[0].tiempo) == 500, "con piso y tiempo")
	a.pedir_historico()
	t = await _esperar("tabla")
	_ok(t.size() == 2 and t[1].tipo == "historico" and t[1].top.size() == 2, "histórico")
	# Ranking por mejor mano: el envío la lleva (y va en la firma, o el servidor la rechazaría).
	a.pedir_manos(J.fecha_hoy())
	t = await _esperar("tabla")
	d = t[1] if t.size() == 2 else {}
	_ok(d.get("tipo", "") == "mano_dia" and d.get("top", []).map(func(x): return x.nombre) == ["CRUPIER", "TAHUR-UNO"]
			and d.top.map(func(x): return int(x.mano)) == [4000, 1234], "ranking de mejores manos del día (con la mano firmada)")
	_ok(d.get("yo") is Dictionary and int(d.yo.pos) == 2 and d.top[1].yo, "tu fila en el ranking de manos")
	a.pedir_manos_historico()
	t = await _esperar("tabla")
	_ok(t.size() == 2 and t[1].tipo == "mano_historico" and t[1].top.size() == 2 and int(t[1].top[0].mano) == 4000, "histórico de manos")

	# Firma: con otro secreto el servidor lo rechaza (y no se queda atascado en la cola).
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	var c = _nuevo_online(_url(), CLAVE, "otro-secreto")
	c.enviar_reto(_resumen())
	e = await _esperar("envio")
	_ok(e.size() == 3 and not e[1] and e[2] == "firma" and c.pendientes() == 0, "firma mala: rechazada y fuera de la cola")
	# Puntos trucados: el servidor recalcula la fórmula.
	var trampa := _resumen()
	trampa.puntos = 99999
	c.configurar(_url(), CLAVE, SECRETO)
	c.enviar_reto(trampa)
	e = await _esperar("envio")
	_ok(e.size() == 3 and not e[1] and e[2] == "puntos", "puntos que no cuadran: rechazados")
	# Clave anónima mala: el servidor da 401 y se trata como fallo, sin colgarse.
	var mala = _nuevo_online(_url(), "clave-mala", SECRETO)
	mala.pedir_tabla(J.fecha_hoy())
	f = await _esperar("fallo")
	_ok(f.size() == 3 and f[2] == "servidor", "clave mala: error de servidor, no cuelga")
	for o2 in [a, b, c, mala]:
		o2.queue_free()
	await process_frame


func comprobar_pantalla() -> void:
	# La pantalla del reto con el online del juego apuntando al servidor falso.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	var o = m._online
	o.ruta_cuenta = CUENTA_PRUEBA
	o.nombre = ""
	o.token = ""
	o.configurar(_url(), CLAVE, SECRETO)
	var r = m._reto
	r._nombre_preguntado = false
	r.abrir()
	await process_frame
	_ok(r.hay_mundial() and r._eligiendo_nombre and r._campo.visible, "la primera vez pide nombre")
	r._campo.text = "ab"
	r.tocar(r.CAJA_ACEPTAR.get_center())
	_ok(r._eligiendo_nombre and r._error_nombre == "nombre_corto", "avisa si el nombre no vale")
	r._campo.text = "jugadora-3"
	r.tocar(r.CAJA_ACEPTAR.get_center())
	await _hasta(func(): return not r._eligiendo_nombre)
	_ok(not r._eligiendo_nombre and o.nombre == "JUGADORA-3", "con un nombre bueno se cierra")
	o.enviar_reto(_resumen(1000))
	await _hasta(func(): return o.pendientes() == 0)
	r.tecla(KEY_RIGHT)
	_ok(r._pestana == 1, "flecha: pestaña MUNDIAL")
	await _hasta(func(): return r._estado == "" and r._filas.size() == 3)
	_ok(r._filas.size() == 3 and r._filas[0].nombre == "JUGADORA-3" and r.fila_propia_visible(), "la tabla sale con tu fila resaltada")
	r.tocar(r.CAJA_MODO.get_center())
	_ok(r._historico, "tocar: cambia a histórico")
	r.tecla(KEY_H)
	_ok(not r._historico, "H: vuelve a hoy")
	r.tocar(r.CAJA_PESTANA_HOY.get_center())
	_ok(r._pestana == 0, "tocar: pestaña HOY")
	r.tecla(KEY_ESCAPE)
	_ok(not r.visible, "Esc vuelve al menú")
	m.queue_free()
	await process_frame


## Puntos de la pantalla del reto, para tocar sin nombrar la clase (que usa Juego).
class PantallaRetoCajas:
	const MUNDIAL := Vector2(369, 52)


# ---------------------------------------------------------------- login
func comprobar_utilidades_login() -> void:
	_ok(Online.revisar_credenciales("sin-arroba", "12345678") == "correo_invalido", "correo sin arroba: no vale")
	_ok(Online.revisar_credenciales("a@b.co", "1234567") == "clave_corta", "contraseña de menos de 8: no vale")
	_ok(Online.revisar_credenciales("a@b.co", "x".repeat(80)) == "clave_larga", "contraseña de más de 72 bytes: no vale")
	_ok(Online.revisar_credenciales(" a@b.co ", "12345678") == "", "correo y contraseña buenos")
	_ok(Online.parsear_proveedores("google, Discord,github,,mal prov,google,X") == ["google", "discord", "github"],
			"los proveedores salen de la lista (minúsculas, sin repetir, sin nombres raros)")
	_ok(Online.parsear_proveedores("").is_empty(), "lista vacía: sin proveedores")
	_ok(Online.error_auth({"error_code": "invalid_credentials"}) == "credenciales"
			and Online.error_auth({"msg": "User already registered"}) == "ya_existe"
			and Online.error_auth({"error_code": "weak_password"}) == "clave_debil"
			and Online.error_auth({"error_code": "over_request_rate_limit"}) == "limite"
			and Online.error_auth({"error_code": "x"}) == "servidor", "errores de GoTrue traducidos a los nuestros")
	var f := Online.parsear_fragmento("#access_token=abc.def&refresh_token=r%2F1&expires_in=3600&error_description=No+se+pudo")
	_ok(f.access_token == "abc.def" and f.refresh_token == "r/1" and f.expires_in == "3600" and f.error_description == "No se pudo",
			"el fragmento de la URL del regreso OAuth (web) se lee")
	_ok(Online.parsear_peticion_oauth("GET /auth?code=XYZ&x=1 HTTP/1.1").get("code", "") == "XYZ"
			and Online.parsear_peticion_oauth("GET /favicon.ico HTTP/1.1").is_empty()
			and Online.parsear_peticion_oauth("GET /auth?error=access_denied HTTP/1.1").has("error"),
			"la vuelta del navegador (escritorio) se lee; lo demás se ignora")


func _cuenta_bytes() -> String:
	return FileAccess.get_file_as_string(CUENTA_PRUEBA)


func comprobar_login() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	_avisos.clear()
	# Dispositivo A: juega anónimo, con nombre, y luego crea una cuenta de correo: nada se pierde.
	var a = _nuevo_online(_url(), CLAVE, SECRETO)
	await process_frame
	a.elegir_nombre("LOGIN-A")
	await _esperar("nombre")
	a.enviar_reto(_resumen(10, 777.0))
	await _esperar("envio")
	var token_anonimo: String = a.token
	var jugador_a: String = a.jugador_id
	a.crear_cuenta_con_correo("a@prueba.test", "contraseña-secreta")
	var r := await _esperar("auth")
	_ok(r.size() == 3 and r[1] and r[2] == "vinculada" and a.tiene_sesion(), "crear cuenta de correo: sesión y vinculada (%s)" % [r])
	_ok(a.token == token_anonimo and a.jugador_id == jugador_a and a.nombre == "LOGIN-A", "la cuenta anónima pasa a ser la del login (mismo token y nombre)")
	_ok(a.auth_correo == "a@prueba.test" and a.auth_proveedor == "email", "se sabe quién ha entrado")
	var guardado := _cuenta_bytes()
	_ok(guardado.contains("refresh_token") and not guardado.contains("contraseña-secreta") and not guardado.contains("password"),
			"en disco solo el refresh token: la contraseña no se guarda")
	a.entrar_con_correo("a@prueba.test", "otra-clave-larga")
	r = await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "credenciales", "contraseña mala: credenciales")
	a.crear_cuenta_con_correo("a@prueba.test", "contraseña-secreta")
	r = await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "ya_existe", "crear una cuenta que ya existe: avisa")
	a.entrar_con_correo("a@prueba.test", "123")
	r = await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "clave_corta", "contraseña corta: ni se pregunta al servidor")

	# Dispositivo B (otro ordenador): juega y puntúa distinto, y entra con la misma cuenta: se juntan.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	var b = _nuevo_online(_url(), CLAVE, SECRETO)
	await process_frame
	b.elegir_nombre("DISP-DOS")
	await _esperar("nombre")
	b.enviar_reto(_resumen(300, 9000.0))
	await _esperar("envio")
	var token_b: String = b.token
	b.entrar_con_correo("a@prueba.test", "contraseña-secreta")
	r = await _esperar("auth")
	_ok(r.size() == 3 and r[1] and r[2] == "recuperada", "otro dispositivo, mismo login: cuenta recuperada y fundida (%s)" % [r])
	_ok(b.token != token_b and b.token != "" and b.jugador_id == jugador_a and b.nombre == "LOGIN-A", "recibe el token de la cuenta y su nombre")
	b.pedir_manos(J.fecha_hoy())
	var t := await _esperar("tabla")
	var nombres: Array = t[1].top.map(func(x): return x.nombre) if t.size() == 2 else []
	var fila_a: Dictionary = {}
	for x in (t[1].top if t.size() == 2 else []):
		if x.nombre == "LOGIN-A":
			fila_a = x
	_ok(nombres.has("LOGIN-A") and not nombres.has("DISP-DOS") and int(fila_a.get("mano", 0)) == 9000,
			"la cuenta tiene la mejor mano de las dos y la anónima fundida ya no sale (%s)" % [nombres])
	_ok(int(fila_a.get("puntos", 0)) == J.calcular_puntos(2, false, 500, 500, 80, 3), "y la mejor puntuación del día")

	# Reabrir el juego: la sesión sale del refresh token, y si se pierde el token del dispositivo se recupera sin crear otra cuenta.
	var cuenta_b: String = b.jugador_id
	b.queue_free()
	await process_frame
	var c = _nuevo_online(_url(), CLAVE, SECRETO)
	await process_frame
	_ok(c.tiene_sesion() and c.auth_correo == "a@prueba.test", "al reabrir, la sesión sigue ahí")
	var listo := [false, false]
	c._con_acceso(func(ok: bool) -> void:
		listo[0] = true
		listo[1] = ok)
	await _hasta(func(): return listo[0])
	_ok(listo[1] and c.access_token != "", "el refresh token da un access token nuevo")
	c.token = ""
	c.enviar_reto(_resumen(300, 100.0))
	var e := await _esperar("envio")
	_ok(e.size() == 3 and e[1] and c.token != "" and c.jugador_id == cuenta_b, "sin token de dispositivo, recupera la cuenta con el login (no crea otra)")

	# Cerrar sesión: este dispositivo vuelve a ser uno nuevo y anónimo.
	var dispositivo_antes: String = c.dispositivo
	c.cerrar_sesion()
	_ok(not c.tiene_sesion() and c.token == "" and c.nombre == "" and c.dispositivo != dispositivo_antes
			and not _cuenta_bytes().contains("refresh_token"), "cerrar sesión: sin sesión, sin cuenta y sin refresh token en disco")

	# Un proyecto que exige confirmar el correo: se crea el usuario pero aún no hay sesión.
	await _peticion_get("/__confirmar?on=1")
	c.crear_cuenta_con_correo("nuevo@prueba.test", "otra-contraseña-1")
	r = await _esperar("auth")
	_ok(r.size() == 3 and r[1] and r[2] == "confirmar_correo" and not c.tiene_sesion(), "con confirmación de correo: avisa y no entra")
	await _peticion_get("/__confirmar?on=0")
	# Sin esa opción no hay login de correo.
	c.configurar_login("google", false)
	c.entrar_con_correo("a@prueba.test", "contraseña-secreta")
	r = await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "apagado", "login de correo desactivado en la configuración: no se hace")
	for o in [a, c]:
		o.queue_free()
	await process_frame


func _peticion_get(ruta: String) -> void:
	var http := HTTPRequest.new()
	http.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(http)
	http.request(_url() + ruta)
	await http.request_completed
	http.queue_free()


## Hace de navegador: abre el enlace y sigue las redirecciones (el "proveedor" falso redirige a la vuelta local).
func _navegar(destino: String) -> void:
	var http := HTTPRequest.new()
	http.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(http)
	http.request(destino)
	await http.request_completed
	http.queue_free()


func comprobar_oauth() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	_avisos.clear()
	var o = _nuevo_online(_url(), CLAVE, SECRETO)
	await process_frame
	o.abrir_url = func(destino: String) -> void: _navegar(destino)
	o.entrar_con_proveedor("facebook")
	var r := await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "apagado", "un proveedor que no está en la lista no se usa")
	# Escritorio: PKCE con servidor local; el "navegador" sigue la redirección hasta él.
	o.elegir_nombre("OAUTH-UNO")
	await _esperar("nombre")
	var token_anonimo: String = o.token
	o.entrar_con_proveedor("github")
	_ok(o.esperando_navegador() and o.url_oauth.contains("provider=github") and o.url_oauth.contains("code_challenge=")
			and o.url_oauth.contains("127.0.0.1"), "escritorio: abre el navegador con PKCE y vuelta a 127.0.0.1")
	r = await _esperar("auth")
	_ok(r.size() == 3 and r[1] and r[2] == "vinculada" and o.tiene_sesion() and o.auth_proveedor == "github"
			and o.auth_correo == "github@prueba.test", "escritorio: vuelve con el código, lo canjea y entra (%s)" % [r])
	_ok(not o.esperando_navegador() and o.token == token_anonimo and o.nombre == "OAUTH-UNO", "y la cuenta anónima queda vinculada")
	# Cancelar mientras se espera, y el tiempo agotado.
	o.cerrar_sesion()
	o.abrir_url = func(_u: String) -> void: pass
	o.entrar_con_proveedor("google")
	_ok(o.esperando_navegador(), "esperando al navegador")
	o.cancelar_oauth()
	_ok(not o.esperando_navegador(), "cancelar deja de esperar (y libera el puerto)")
	o.entrar_con_proveedor("discord")
	o._oauth_restante = 0.01
	r = await _esperar("auth")
	_ok(r.size() == 3 and not r[1] and r[2] == "tiempo" and not o.esperando_navegador(), "si no vuelves a tiempo, avisa")
	o.queue_free()
	await process_frame


func comprobar_pantalla_cuenta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CUENTA_PRUEBA))
	_avisos.clear()
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	var o = m._online
	o.ruta_cuenta = CUENTA_PRUEBA
	o.nombre = ""
	o.token = ""
	o.refresh_token = ""
	o.configurar(_url(), CLAVE, SECRETO)
	o.configurar_login("google,discord,github", true)
	o.abrir_url = func(destino: String) -> void: _navegar(destino)
	var r = m._reto
	r.abrir()
	await process_frame
	r._cerrar_nombre()
	_ok(r.hay_cuenta(), "con online y algún login configurado hay pantalla de cuenta")
	r.tocar(r.CAJA_CUENTA.get_center())
	_ok(r._cuenta.visible, "tocar CUENTA la abre")
	_ok(r._cuenta._items.size() == 8, "correo, contraseña, entrar, crear, tres proveedores y volver (%d)" % r._cuenta._items.size())
	var cuenta = r._cuenta
	# Teclado / mando: abajo recorre las filas, y entrar/crear están en la misma fila.
	cuenta._sel = 0
	cuenta.tecla(KEY_DOWN)
	cuenta.tecla(KEY_DOWN)
	_ok(cuenta._items[cuenta._sel].id == "entrar", "abajo, abajo: ENTRAR")
	cuenta.tecla(KEY_RIGHT)
	_ok(cuenta._items[cuenta._sel].id == "crear", "derecha: CREAR CUENTA")
	cuenta.tecla(KEY_DOWN)
	_ok(cuenta._items[cuenta._sel].id == "p:google", "abajo: primer proveedor")
	cuenta.tecla(KEY_UP)
	cuenta.tecla(KEY_UP)
	_ok(cuenta._items[cuenta._sel].id == "clave", "arriba, arriba: la contraseña")
	# Credenciales malas: avisa sin ir al servidor.
	cuenta._campo_correo.text = "no-es-un-correo"
	cuenta._campo_clave.text = "12345678"
	var peticiones: int = o.peticiones_hechas
	cuenta.tocar(cuenta._items[cuenta._indice("entrar")].caja.get_center())
	_ok(cuenta._mensaje != "" and o.peticiones_hechas == peticiones, "un correo malo se avisa en la pantalla sin pedir nada")
	# Crear cuenta tocando.
	cuenta._campo_correo.text = "pantalla@prueba.test"
	cuenta._campo_clave.text = "una-clave-larga"
	cuenta.tocar(cuenta._items[cuenta._indice("crear")].caja.get_center())
	await _hasta(func(): return o.tiene_sesion())
	await _hasta(func(): return not cuenta._ocupado)
	_ok(o.tiene_sesion() and cuenta._mensaje != "" and not cuenta._mensaje_malo, "crear cuenta desde la pantalla: entra y lo dice")
	_ok(cuenta._items.size() == 2 and cuenta._items[0].id == "salir", "con sesión: CERRAR SESIÓN y VOLVER")
	_ok(cuenta._campo_clave.text == "", "la contraseña se borra de la pantalla")
	cuenta.tecla(KEY_ENTER)
	_ok(not o.tiene_sesion() and cuenta._items.size() == 8, "Intro en CERRAR SESIÓN: sale y vuelve el formulario")
	# Proveedor tocando.
	cuenta.tocar(cuenta._items[cuenta._indice("p:discord")].caja.get_center())
	await _hasta(func(): return o.tiene_sesion())
	_ok(o.tiene_sesion() and o.auth_proveedor == "discord", "entrar con un proveedor desde la pantalla")
	cuenta.tecla(KEY_ESCAPE)
	_ok(not cuenta.visible and r.visible, "Esc cierra la cuenta y deja el reto abierto")
	# Las teclas del reto no llegan al reto con la cuenta abierta; U y Y la abren.
	r._pestana = 1
	r.tecla(KEY_U)
	_ok(cuenta.visible, "U abre la cuenta")
	cuenta.tecla(KEY_ESCAPE)
	r.tecla(KEY_Y)
	_ok(cuenta.visible, "Y (mando) abre la cuenta en MUNDIAL")
	cuenta.tecla(KEY_ESCAPE)
	# Con la vinculación en vuelo nada sale con el token viejo: se espera y luego va.
	await _hasta(func(): return not o._vinculando)
	o._vinculando = true
	var antes: int = o.peticiones_hechas
	o.elegir_nombre("PANTALLA-X")  # sin nombre no se sale en las tablas
	o.enviar_reto(_resumen(5, 55555.0))
	await _hasta_n(10)
	_ok(o.peticiones_hechas == antes and o.pendientes() == 1, "mientras se vincula, ni el nombre ni la puntuación salen")
	o._al_vincular(false, {}, func(_bien: bool): pass)
	await _hasta(func(): return o.nombre == "PANTALLA-X" and o.pendientes() == 0)
	_ok(o.nombre == "PANTALLA-X" and o.pendientes() == 0, "al acabar (aunque falle), van los dos")
	var mio: String = o.token
	o._al_enviar(true, {"ok": false, "error": "token"}, "uno-viejo")
	_ok(mio != "" and o.token == mio, "un rechazo del token viejo no tira el nuevo")
	_avisos.clear()
	# Ranking por mejor mano en la pantalla: M o X alternan, tocar el botón también.
	r._pestana = 1
	r.tecla(KEY_M)
	_ok(r._vista_mano and r._tipo_actual() == "mano_dia", "M: ranking por mejor mano")
	await _hasta(func(): return r._estado == "" and not r._filas.is_empty())
	_ok(not r._filas.is_empty() and int(r._filas[0].mano) == 55555, "la tabla de manos llega con la mano en cada fila")
	r.tecla(KEY_H)
	_ok(r._tipo_actual() == "mano_historico", "H con la vista de manos: histórico de manos")
	r.tocar(r.CAJA_VISTA.get_center())
	_ok(not r._vista_mano and r._tipo_actual() == "historico", "tocar el botón vuelve a los puntos")
	m.queue_free()
	await process_frame
