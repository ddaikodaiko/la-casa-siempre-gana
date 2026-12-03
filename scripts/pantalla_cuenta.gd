extends Control
## La cuenta: entrar con correo y contraseña o con Google / Discord / GitHub (Supabase Auth,
## ver scripts/online.gd) para que las puntuaciones sobrevivan a reinstalar y se recuperen en otro
## dispositivo. La abre la pantalla del reto (scripts/pantalla_reto.gd) y se pinta encima.
## Teclado y mando: arriba/abajo mueven, Intro acepta (en un campo, escribe), Esc vuelve.
## Táctil y ratón: todo se toca. Sin clase propia: se carga con preload desde la pantalla del reto.

signal cerrada

const X := 190.0
const ANCHO := 260.0
const ALTO := 18.0
const PASO := 22.0
const MAX_PROVEEDORES := 5
const COLOR_CREMA := Color8(247, 236, 210)
const COLOR_ORO := Color8(247, 198, 74)
const COLOR_GRIS := Color8(168, 154, 142)
const COLOR_VERDE := Color8(108, 207, 148)
const COLOR_ROJO := Color8(214, 61, 79)
const COLOR_BOTON := Color8(42, 31, 61)
const COLOR_BOTON_FUERTE := Color8(122, 90, 160)

## La pone la pantalla del reto al abrir.
var online: Online

var _items: Array = []  # {"id", "caja", "texto", "fila", "col", "campo"}
var _sel := 0
var _modo := ""  # "formulario", "sesion" o "espera": cuando cambia, la selección vuelve arriba
var _mensaje := ""
var _mensaje_malo := false
var _ocupado := false
var _conectado := false
var _campo_correo: LineEdit
var _campo_clave: LineEdit


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = Vector2.ZERO
	size = Vector2(640, 360)
	visible = false
	_campo_correo = _crear_campo(false)
	_campo_clave = _crear_campo(true)
	_campo_correo.text_submitted.connect(func(_t: String) -> void: _ir_a("clave", true))
	_campo_clave.text_submitted.connect(func(_t: String) -> void: _activar("entrar"))
	_campo_correo.focus_entered.connect(func() -> void: _ir_a("correo", false))
	_campo_clave.focus_entered.connect(func() -> void: _ir_a("clave", false))


func _crear_campo(secreto: bool) -> LineEdit:
	var campo := LineEdit.new()
	campo.size = Vector2(ANCHO, ALTO)
	campo.visible = false
	campo.secret = secreto
	campo.max_length = Online.CLAVE_MAX if secreto else 120
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT if secreto else LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	var caja := StyleBoxFlat.new()
	caja.bg_color = COLOR_BOTON
	caja.border_color = COLOR_GRIS
	caja.set_border_width_all(1)
	caja.content_margin_top = 0
	caja.content_margin_bottom = 0
	campo.add_theme_stylebox_override("normal", caja)
	var activa := caja.duplicate() as StyleBoxFlat
	activa.border_color = COLOR_ORO
	campo.add_theme_stylebox_override("focus", activa)
	campo.add_theme_color_override("font_color", COLOR_CREMA)
	campo.add_theme_font_size_override("font_size", 10)
	add_child(campo)
	return campo


func abrir(o: Online) -> void:
	online = o
	_conectar()
	_campo_correo.placeholder_text = Idioma.t("CORREO")
	_campo_clave.placeholder_text = Idioma.t("CONTRASEÑA")
	_campo_clave.text = ""
	_ocupado = false
	_mensaje = ""
	_mensaje_malo = false
	if online.auth_error_pendiente != "":
		_poner_mensaje(online.auth_error_pendiente, false)
		online.auth_error_pendiente = ""
	_sel = 0
	_modo = ""
	visible = true
	_reconstruir()


func _conectar() -> void:
	if _conectado or online == null:
		return
	_conectado = true
	online.auth_resultado.connect(_al_resultado)
	online.sesion_cambiada.connect(_reconstruir)
	online.auth_esperando.connect(func(_url: String) -> void: _reconstruir())


func _cerrar() -> void:
	Sonido.tocar("clic")
	if online != null and online.esperando_navegador():
		online.cancelar_oauth()
	_campo_clave.text = ""
	_campo_correo.release_focus()
	_campo_clave.release_focus()
	visible = false
	cerrada.emit()


# ---------------------------------------------------------------- estructura
func _item(id: String, texto: String, y: float, fila: int, col := 0, columnas := 1, campo := false) -> Dictionary:
	var ancho := (ANCHO - 4.0) / columnas if columnas > 1 else ANCHO
	return {"id": id, "texto": texto, "fila": fila, "col": col, "campo": campo,
			"caja": Rect2(X + col * (ancho + 4.0), y, ancho, ALTO)}


## Lo que se ve y se puede tocar ahora, según haya sesión, se esté esperando al navegador o no.
func _reconstruir() -> void:
	_items = []
	var con_campos := false
	var modo := "sesion" if online != null and online.tiene_sesion() else "formulario"
	if online != null and online.esperando_navegador():
		modo = "espera"
	if modo != _modo:
		_modo = modo
		_sel = 0  # otra disposición: se empieza por arriba
	if online != null and online.esperando_navegador():
		_items.append(_item("copiar", Idioma.t("COPIAR ENLACE"), 150, 0))
		_items.append(_item("cancelar", Idioma.t("CANCELAR"), 172, 1))
	elif online != null and online.tiene_sesion():
		_items.append(_item("salir", Idioma.t("CERRAR SESIÓN"), 170, 0))
		_items.append(_item("volver", Idioma.t("VOLVER"), 194, 1))
	else:
		var y := 76.0
		var fila := 0
		if online != null and online.login_correo:
			con_campos = true
			_items.append(_item("correo", "", y, fila, 0, 1, true))
			_items.append(_item("clave", "", y + PASO, fila + 1, 0, 1, true))
			_items.append(_item("entrar", Idioma.t("INICIAR SESIÓN"), y + 2.0 * PASO, fila + 2, 0, 2))
			_items.append(_item("crear", Idioma.t("CREAR CUENTA"), y + 2.0 * PASO, fila + 2, 1, 2))
			y += 3.0 * PASO + 6.0
			fila += 3
		if online != null:
			for proveedor in online.proveedores.slice(0, MAX_PROVEEDORES):
				_items.append(_item("p:" + proveedor, Idioma.t("CONTINUAR CON %s") % nombre_proveedor(proveedor), y,
						fila))
				y += PASO
				fila += 1
		_items.append(_item("volver", Idioma.t("VOLVER"), 322, fila))
	_campo_correo.visible = con_campos
	_campo_clave.visible = con_campos
	for it in _items:
		if it.id == "correo":
			_campo_correo.position = it.caja.position
		elif it.id == "clave":
			_campo_clave.position = it.caja.position
	_sel = clampi(_sel, 0, maxi(_items.size() - 1, 0))
	queue_redraw()


static func nombre_proveedor(proveedor: String) -> String:
	return proveedor.to_upper().replace("_", " ")


func _indice(id: String) -> int:
	for i in _items.size():
		if _items[i].id == id:
			return i
	return -1


func _ir_a(id: String, enfocar: bool) -> void:
	var i := _indice(id)
	if i < 0:
		return
	_sel = i
	if enfocar:
		_enfocar(id)
	queue_redraw()


func _enfocar(id: String) -> void:
	match id:
		"correo": _campo_correo.grab_focus()
		"clave": _campo_clave.grab_focus()


# ---------------------------------------------------------------- acciones
func _activar(id: String) -> void:
	if _ocupado or online == null:
		return
	match id:
		"correo", "clave":
			_enfocar(id)
		"entrar", "crear":
			var correo := _campo_correo.text
			var error := Online.revisar_credenciales(correo, _campo_clave.text)
			if error != "":
				_poner_mensaje(error, false)
				return
			Sonido.tocar("clic")
			_ocupado = true
			_mensaje = ""
			_campo_correo.release_focus()
			_campo_clave.release_focus()
			if id == "entrar":
				online.entrar_con_correo(correo, _campo_clave.text)
			else:
				online.crear_cuenta_con_correo(correo, _campo_clave.text)
			queue_redraw()
		"salir":
			Sonido.tocar("clic")
			online.cerrar_sesion()
			_poner_mensaje("cerrada", true)
			_reconstruir()
		"copiar":
			Sonido.tocar("clic")
			DisplayServer.clipboard_set(online.url_oauth)
			_mensaje = Idioma.t("ENLACE COPIADO.")
			_mensaje_malo = false
			queue_redraw()
		"cancelar":
			Sonido.tocar("clic")
			online.cancelar_oauth()
			_reconstruir()
		"volver":
			_cerrar()
		_:
			if id.begins_with("p:"):
				Sonido.tocar("clic")
				_mensaje = ""
				online.entrar_con_proveedor(id.substr(2))
				# En la web la página se va a otro sitio; en escritorio se queda esperando (se reconstruye sola).
				_ocupado = OS.has_feature("web")
				queue_redraw()


func _al_resultado(ok: bool, codigo: String) -> void:
	_ocupado = false
	_campo_clave.text = ""
	_poner_mensaje(codigo, ok)
	_reconstruir()


func _poner_mensaje(codigo: String, bien: bool) -> void:
	_mensaje = texto_resultado(codigo)
	_mensaje_malo = not bien


## El aviso de cada resultado del login (o "" si no hay nada que decir).
static func texto_resultado(codigo: String) -> String:
	match codigo:
		"": return ""
		"vinculada": return Idioma.t("CUENTA VINCULADA: TUS PUNTUACIONES ESTÁN A SALVO.")
		"recuperada": return Idioma.t("CUENTA RECUPERADA: TUS PUNTUACIONES SE HAN JUNTADO.")
		"cerrada": return Idioma.t("SESIÓN CERRADA.")
		"confirmar_correo": return Idioma.t("CONFIRMA TU CORREO: TE HEMOS ENVIADO UN ENLACE.")
		"sin_confirmar": return Idioma.t("CONFIRMA TU CORREO ANTES DE ENTRAR.")
		"correo_invalido": return Idioma.t("CORREO NO VÁLIDO.")
		"clave_corta": return Idioma.t("LA CONTRASEÑA DEBE TENER AL MENOS 8 CARACTERES.")
		"clave_larga": return Idioma.t("LA CONTRASEÑA ES DEMASIADO LARGA.")
		"clave_debil": return Idioma.t("CONTRASEÑA DEMASIADO DÉBIL.")
		"credenciales": return Idioma.t("CORREO O CONTRASEÑA INCORRECTOS.")
		"ya_existe": return Idioma.t("ESE CORREO YA TIENE CUENTA.")
		"limite": return Idioma.t("DEMASIADOS INTENTOS. ESPERA UN POCO.")
		"registro_cerrado": return Idioma.t("EL REGISTRO ESTÁ CERRADO.")
		"proveedor": return Idioma.t("NO SE HA PODIDO INICIAR SESIÓN CON ESE PROVEEDOR.")
		"puerto": return Idioma.t("NO SE HA PODIDO ABRIR UN PUERTO LOCAL PARA EL NAVEGADOR.")
		"tiempo": return Idioma.t("SE HA AGOTADO EL TIEMPO. VUELVE A INTENTARLO.")
		"sin_conexion": return Idioma.t("SIN CONEXIÓN. INTÉNTALO MÁS TARDE.")
	return Idioma.t("ALGO HA FALLADO. INTÉNTALO MÁS TARDE.")


# ---------------------------------------------------------------- entrada
func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		tocar(evento.position)


## Un toque o clic (también lo usan las pruebas).
func tocar(p: Vector2) -> void:
	for i in _items.size():
		if _items[i].caja.has_point(p):
			_sel = i
			_activar(_items[i].id)
			queue_redraw()
			return


func _input(evento: InputEvent) -> void:
	# Con un campo de texto abierto, flechas arriba/abajo, Tab y Esc salen de él (antes de que se los quede el campo).
	if not visible or not (evento is InputEventKey) or not evento.pressed:
		return
	if not (_campo_correo.has_focus() or _campo_clave.has_focus()):
		return
	match evento.keycode:
		KEY_ESCAPE:
			_campo_correo.release_focus()
			_campo_clave.release_focus()
		KEY_UP:
			_mover(-1, 0)
		KEY_DOWN, KEY_TAB:
			_mover(1, 0)
		_:
			return
	get_viewport().set_input_as_handled()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	var codigo := Mando.tecla(evento, true)
	if codigo == KEY_NONE:
		return
	tecla(codigo, evento is InputEventKey and evento.echo)
	# Mientras la cuenta está abierta, nada de lo que hay debajo (la pantalla del reto) debe enterarse.
	get_viewport().set_input_as_handled()


## Lo que hace cada tecla. Devuelve false si no hace nada.
func tecla(codigo: int, repetida := false) -> bool:
	if _items.is_empty():
		return false
	if codigo in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not repetida:
		_activar(_items[_sel].id)
	elif codigo == KEY_ESCAPE and not repetida:
		if online != null and online.esperando_navegador():
			_activar("cancelar")
		else:
			_cerrar()
	elif codigo == KEY_UP:
		_mover(-1, 0)
	elif codigo == KEY_DOWN:
		_mover(1, 0)
	elif codigo == KEY_LEFT:
		_mover(0, -1)
	elif codigo == KEY_RIGHT:
		_mover(0, 1)
	else:
		return false
	return true


## Salta de fila (arriba/abajo, dando la vuelta) o de columna dentro de la fila (izquierda/derecha).
func _mover(filas: int, columnas: int) -> void:
	if _items.is_empty():
		return
	var actual: Dictionary = _items[_sel]
	var maxima := 0
	for it in _items:
		maxima = maxi(maxima, int(it.fila))
	var fila := int(actual.fila)
	var col := int(actual.col)
	if filas != 0:
		fila = wrapi(fila + filas, 0, maxima + 1)
	else:
		col += columnas
	var elegido := -1
	for i in _items.size():
		if int(_items[i].fila) == fila and int(_items[i].col) == col:
			elegido = i
	if elegido < 0:
		for i in _items.size():
			if int(_items[i].fila) == fila:
				elegido = i
				break
	if elegido >= 0:
		_sel = elegido
		# Al pasar de un campo a otro con el teclado se sigue escribiendo.
		var id: String = _items[elegido].id
		var escribiendo := _campo_correo.has_focus() or _campo_clave.has_focus()
		if escribiendo and _items[elegido].campo:
			_enfocar(id)
		elif escribiendo:
			_campo_correo.release_focus()
			_campo_clave.release_focus()
	queue_redraw()


# ---------------------------------------------------------------- dibujo
func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color8(20, 16, 30))
	_texto(32, Idioma.t("CUENTA"), COLOR_ORO, true)
	if online == null:
		return
	var esperando := online.esperando_navegador()
	if esperando:
		_texto(100, Idioma.t("ESPERANDO AL NAVEGADOR..."), COLOR_CREMA, true)
		_texto(122, Idioma.t("TERMINA EL INICIO DE SESIÓN EN EL NAVEGADOR Y VUELVE AQUÍ."), COLOR_GRIS)
	elif online.tiene_sesion():
		_texto(84, Idioma.t("SESIÓN INICIADA"), COLOR_VERDE, true)
		_texto(106, _seguro(online.auth_correo.to_upper()), COLOR_CREMA)
		var prov := (Idioma.t("CORREO") if online.auth_proveedor in ["", "email"]
				else nombre_proveedor(online.auth_proveedor))
		_texto(120, Idioma.t("PROVEEDOR: %s") % _seguro(prov), COLOR_GRIS)
		if online.nombre != "":
			_texto(134, Idioma.t("NOMBRE: %s") % online.nombre, COLOR_GRIS)
		_texto(228, Idioma.t("TUS PUNTUACIONES ESTÁN VINCULADAS A ESTA CUENTA."), COLOR_GRIS)
	else:
		_texto(52, Idioma.t("INICIA SESIÓN PARA CONSERVAR TUS PUNTUACIONES Y JUGAR EN OTROS DISPOSITIVOS."), COLOR_GRIS)
		_texto(284, Idioma.t("AL ENTRAR, LAS PUNTUACIONES DE ESTE DISPOSITIVO SE VINCULAN A TU CUENTA."), COLOR_GRIS)
		if online.login_correo:
			_texto(298, Idioma.t("TU CONTRASEÑA NO SE GUARDA EN EL JUEGO."), COLOR_GRIS)
	var aviso := Idioma.t("CONECTANDO...") if _ocupado else _mensaje
	if aviso != "":
		_texto(262 if not esperando else 214, aviso, COLOR_ROJO if _mensaje_malo and not _ocupado else COLOR_CREMA)
	for i in _items.size():
		var it: Dictionary = _items[i]
		if not it.campo:
			var fuerte: bool = it.id in ["entrar", "crear", "salir"]
			_boton(it.caja, it.texto, fuerte)
		if i == _sel:
			draw_rect(Rect2(it.caja.position - Vector2(2, 2), it.caja.size + Vector2(4, 4)), COLOR_ORO, false, 1.0)


func _boton(caja: Rect2, texto: String, fuerte: bool) -> void:
	draw_rect(caja, COLOR_BOTON_FUERTE if fuerte else COLOR_BOTON)
	draw_string(Juego.fuente, Vector2(caja.position.x, caja.position.y + caja.size.y * 0.5 + 4.0), texto,
			HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, 8, COLOR_CREMA)


func _texto(y: float, texto: String, color: Color, grande := false) -> void:
	draw_string(Juego.fuente_grande if grande else Juego.fuente, Vector2(0, y), texto, HORIZONTAL_ALIGNMENT_CENTER, 640,
			16 if grande else 8, color)


## La fuente del juego es pixel y no tiene de todo (@, minúsculas...): lo que no tenga, un "?".
func _seguro(texto: String) -> String:
	var salida := ""
	for i in texto.length():
		var c := texto.substr(i, 1)
		salida += c if Juego.fuente.has_char(c.unicode_at(0)) else "?"
	return salida
