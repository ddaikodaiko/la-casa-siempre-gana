class_name Menu
extends Control
## Menú principal, opciones y pausa. Funciona con ratón, teclado y mando.

signal jugar
signal continuar
signal ir_a_portada
signal ver_coleccion
signal ver_logros
signal ver_reto
signal reanudar
signal ver_online

enum Vista { PRINCIPAL, OPCIONES, PAUSA, CONTROLES, CAMBIOS, TECLAS }

const ANCHO_BOTON := 260.0
const ALTO_BOTON := 18.0
const SEPARACION := 22.0
const SEPARACION_JUNTA := 20.0
const COLOR_CREMA := Color8(247, 236, 210)
const COLOR_ORO := Color8(247, 198, 74)
const COLOR_FONDO := Color8(20, 16, 30)
const COLOR_GRIS := Color8(168, 154, 142)
## La pantalla de controles: dónde empieza y cuánto mide cada columna (acción, teclado, mando).
const COLUMNAS := [[40.0, 220.0], [270.0, 190.0], [470.0, 140.0]]
const NOMBRES_ACCION := {
	"arriba": "ARRIBA", "abajo": "ABAJO", "izquierda": "IZQUIERDA", "derecha": "DERECHA",
	"voltereta": "RODAR", "ordago": "ÓRDAGO", "interactuar": "INTERACTUAR", "cartas": "ORDENAR CARTAS",
}

var solo_titulo := false  # para el final del tráiler
var con_online := false  # hay relé configurado: se ofrece el cooperativo online

var _vista := Vista.PRINCIPAL
var _desde_pausa := false
var _items: Array = []
var _indice := 0
var _caen: Array = []
var _cartas_fondo: Array = []
var _esperando := ""  # en CAMBIAR TECLAS: la acción que espera su tecla o botón nuevo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(640, 360)
	for id in CartasDB.CARTAS:
		_cartas_fondo.append(CartasDB.textura(id))
	for i in 16:
		_caen.append(_nueva_carta(randf_range(-60.0, 360.0)))


func abrir_principal() -> void:
	_desde_pausa = false
	_ir_a(Vista.PRINCIPAL)
	visible = true


func abrir_pausa() -> void:
	_desde_pausa = true
	_ir_a(Vista.PAUSA)
	visible = true


func cerrar() -> void:
	visible = false


func _ir_a(vista: Vista) -> void:
	_vista = vista
	_indice = 0
	_esperando = ""
	var web := OS.has_feature("web")
	match vista:
		Vista.PRINCIPAL:
			# En el navegador un juego no puede cerrar la pestaña: el botón no haría nada.
			_items = ["jugar", "reto", "coleccion", "logros", "opciones"]
			if con_online:
				_items.insert(1, "online")
			if Guardado.hay_partida():
				_items.push_front("reanudar")
			if not web:
				_items.append("salir")
		Vista.PAUSA:
			_items = ["continuar", "opciones", "portada"]
		Vista.OPCIONES:
			_items = ["idioma", "musica", "efectos", "sacudida", "subtitulos", "numeros", "desglose", "vibracion",
				"controles", "cambios", "volver"]
			if not web:
				_items.insert(3, "pantalla")
		Vista.CONTROLES:
			_items = ["teclas", "volver"]
		Vista.CAMBIOS:
			_items = ["volver"]
		Vista.TECLAS:
			_items = Teclas.ACCIONES.map(func(a): return "tecla:" + a)
			_items.append_array(["fabrica", "volver"])
	queue_redraw()


func _nueva_carta(y: float) -> Dictionary:
	return {
		"pos": Vector2(randf_range(10.0, 630.0), y),
		"vel": randf_range(14.0, 34.0),
		"giro": randf_range(-0.8, 0.8),
		"ang": randf() * TAU,
		"tex": _cartas_fondo[randi() % _cartas_fondo.size()],
	}


func _process(delta: float) -> void:
	if not visible:
		return
	for i in _caen.size():
		var c: Dictionary = _caen[i]
		c.pos.y += c.vel * delta
		c.ang += c.giro * delta
		if c.pos.y > 400.0:
			_caen[i] = _nueva_carta(-40.0)
	queue_redraw()


func _inicio_botones() -> float:
	match _vista:
		Vista.PRINCIPAL: return 122.0
		Vista.CONTROLES: return 292.0
		Vista.CAMBIOS: return 318.0
	return 104.0


func _caja(i: int) -> Rect2:
	# Con muchas opciones (Opciones fuera de la web) se juntan un poco para que quepan todas.
	var paso := SEPARACION if _items.size() <= 10 else SEPARACION_JUNTA
	return Rect2(320.0 - ANCHO_BOTON * 0.5, _inicio_botones() + i * paso, ANCHO_BOTON, ALTO_BOTON)


func _boton_en(p: Vector2) -> int:
	for i in _items.size():
		if _caja(i).has_point(p):
			return i
	return -1


func _gui_input(evento: InputEvent) -> void:
	if _esperando != "":
		if evento is InputEventMouseButton and evento.pressed:  # un clic fuera la deja como estaba
			_esperando = ""
			accept_event()
			queue_redraw()
		return
	if evento is InputEventMouseMotion:
		var i := _boton_en(evento.position)
		if i != -1 and i != _indice:
			_indice = i
			Sonido.tocar("mover")
	elif evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		var i := _boton_en(evento.position)
		if i != -1:
			_indice = i
			_activar(_items[i], 1)


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if _esperando != "":
		_recibir_tecla(evento)
		return
	# Start en la pausa (o en las opciones abiertas desde ella) vuelve a la partida.
	if Mando.accion(evento) == "pausa" and _vista != Vista.PRINCIPAL:
		if _desde_pausa:
			Sonido.tocar("clic")
			cerrar()
			continuar.emit()
		else:
			_atras()
		get_viewport().set_input_as_handled()
		return
	match Mando.tecla(evento):
		KEY_UP, KEY_W:
			_indice = wrapi(_indice - 1, 0, _items.size())
			Sonido.tocar("mover")
		KEY_DOWN, KEY_S:
			_indice = wrapi(_indice + 1, 0, _items.size())
			Sonido.tocar("mover")
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activar(_items[_indice], 1)
		KEY_LEFT, KEY_A:
			_cambiar_con_flechas(-1)
		KEY_RIGHT, KEY_D:
			_cambiar_con_flechas(1)
		KEY_ESCAPE:
			_atras()
		_:
			return
	get_viewport().set_input_as_handled()


## CAMBIAR TECLAS, esperando: la tecla (o el botón) que llegue es la nueva de la acción. Esc o
## Start la dejan como estaba; lo que no vale para esa acción (un botón para moverse) no cuenta.
func _recibir_tecla(evento: InputEvent) -> void:
	var hecho := false
	var cancelar := false
	if evento is InputEventKey and evento.pressed and not evento.echo:
		var k: Key = evento.physical_keycode if evento.physical_keycode != KEY_NONE else evento.keycode
		cancelar = k == KEY_ESCAPE
		hecho = not cancelar and Teclas.asignar(_esperando, k)
	elif evento is InputEventJoypadButton and evento.pressed:
		cancelar = evento.button_index == JOY_BUTTON_START
		hecho = not cancelar and Teclas.asignar_boton(_esperando, evento.button_index)
	if not (hecho or cancelar):
		return
	get_viewport().set_input_as_handled()
	_esperando = ""
	if hecho:
		Juego.guardar_ajustes()
	Sonido.tocar("clic" if hecho else "mover")
	queue_redraw()


func _cambiar_con_flechas(sentido: int) -> void:
	if _vista == Vista.OPCIONES and _items[_indice] != "volver":
		_activar(_items[_indice], sentido)


func _atras() -> void:
	match _vista:
		Vista.OPCIONES:
			_ir_a(Vista.PAUSA if _desde_pausa else Vista.PRINCIPAL)
		Vista.CONTROLES, Vista.CAMBIOS:
			_ir_a(Vista.OPCIONES)
		Vista.TECLAS:
			_ir_a(Vista.CONTROLES)
		Vista.PAUSA:
			cerrar()
			continuar.emit()


func _activar(id: String, sentido: int) -> void:
	Sonido.tocar("clic")
	match id:
		"coleccion":
			cerrar()
			ver_coleccion.emit()
		"logros":
			cerrar()
			ver_logros.emit()
		"reto":
			cerrar()
			ver_reto.emit()
		"reanudar":
			cerrar()
			reanudar.emit()
		"online":
			cerrar()
			ver_online.emit()
		"musica":
			Juego.cambiar_volumenes(_siguiente_volumen(Juego.volumen_musica, sentido), Juego.volumen_efectos)
		"efectos":
			Juego.cambiar_volumenes(Juego.volumen_musica, _siguiente_volumen(Juego.volumen_efectos, sentido))
		"jugar":
			cerrar()
			jugar.emit()
		"continuar":
			cerrar()
			continuar.emit()
		"opciones":
			_ir_a(Vista.OPCIONES)
		"controles":
			_ir_a(Vista.CONTROLES)
		"cambios":
			_ir_a(Vista.CAMBIOS)
		"teclas":
			_ir_a(Vista.TECLAS)
		"fabrica":
			Teclas.de_fabrica()
			Juego.guardar_ajustes()
		"portada":
			ir_a_portada.emit()
		"salir":
			Sonido.salir(get_tree())
		"volver":
			_atras()
		var tecla when tecla.begins_with("tecla:"):
			_esperando = tecla.trim_prefix("tecla:")
		"idioma":
			var i := Idioma.IDIOMAS.find(Idioma.actual)
			Juego.cambiar_idioma(Idioma.IDIOMAS[wrapi(i + sentido, 0, Idioma.IDIOMAS.size())])
		"pantalla":
			Juego.cambiar_pantalla_completa(not Juego.pantalla_completa)
		"sacudida":
			Juego.siguiente_sacudida()
		"subtitulos":
			Juego.subtitulos = not Juego.subtitulos
			Juego.guardar_ajustes()
		"numeros":
			Juego.numeros_dano = not Juego.numeros_dano
			Juego.guardar_ajustes()
		"desglose":
			Juego.desglose_ciclo = not Juego.desglose_ciclo
			Juego.guardar_ajustes()
			Juego.guardar_ajustes()
		"vibracion":
			Mando.vibracion = not Mando.vibracion
			Juego.guardar_ajustes()
			Mando.vibrar(Mando.VIBRAR_GOLPE)  # para notar cómo es


## Va de diez en diez y da la vuelta: con Enter se puede llegar a cualquier valor.
func _siguiente_volumen(actual: float, sentido: int) -> float:
	var pasos := wrapi(roundi(actual * 10.0) + sentido, 0, 11)
	return pasos / 10.0


func _si_no(valor: bool) -> String:
	return Idioma.t("SÍ") if valor else Idioma.t("NO")


## SÍ, SUAVE o NO.
func _sacudida() -> String:
	return Idioma.t("SUAVE") if Juego.sacudida and Juego.sacudida_suave else _si_no(Juego.sacudida)


func _texto(id: String) -> String:
	var texto := id
	match id:
		"jugar": texto = Idioma.t("JUGAR")
		"coleccion": texto = Idioma.t("COLECCIÓN")
		"logros": texto = Idioma.t("LOGROS")
		"reto": texto = Idioma.t("RETO DIARIO")
		"online": texto = Idioma.t("COOPERATIVO ONLINE")
		"reanudar": texto = Idioma.t("CONTINUAR PARTIDA")
		"musica": texto = Idioma.t("MÚSICA: %d%%") % roundi(Juego.volumen_musica * 100.0)
		"efectos": texto = Idioma.t("EFECTOS: %d%%") % roundi(Juego.volumen_efectos * 100.0)
		"opciones": texto = Idioma.t("OPCIONES")
		"salir": texto = Idioma.t("SALIR")
		"continuar": texto = Idioma.t("CONTINUAR")
		"portada": texto = Idioma.t("MENÚ PRINCIPAL")
		"volver": texto = Idioma.t("VOLVER")
		"controles": texto = Idioma.t("CONTROLES")
		"cambios": texto = Idioma.t("QUÉ HAY NUEVO")
		"idioma": texto = Idioma.t("IDIOMA: %s") % Idioma.NOMBRES[Idioma.actual]
		"pantalla": texto = Idioma.t("PANTALLA COMPLETA: %s") % _si_no(Juego.pantalla_completa)
		"sacudida": texto = Idioma.t("SACUDIDA DE PANTALLA: %s") % _sacudida()
		"subtitulos": texto = Idioma.t("SUBTÍTULOS: %s") % _si_no(Juego.subtitulos)
		"numeros": texto = Idioma.t("NÚMEROS DE DAÑO: %s") % _si_no(Juego.numeros_dano)
		"vibracion": texto = Idioma.t("VIBRACIÓN DEL MANDO: %s") % _si_no(Mando.vibracion)
		"desglose": texto = Idioma.t("CUENTA DE LAS CARTAS: %s") % _si_no(Juego.desglose_ciclo)
		"teclas": texto = Idioma.t("CAMBIAR TECLAS Y BOTONES")
		"fabrica": texto = Idioma.t("TECLAS DE FÁBRICA") + ("" if Teclas.es_de_fabrica() else " *")
	if id.begins_with("tecla:"):
		texto = _texto_tecla(id.trim_prefix("tecla:"))
	return texto


## "RODAR: ESPACIO / A": la tecla y el botón de ahora. Esperando, lo que hay que hacer.
func _texto_tecla(accion: String) -> String:
	if accion == _esperando:
		return Idioma.t("PULSA LA TECLA O EL BOTÓN") if Teclas.BOTONES_FABRICA.has(accion) \
				else Idioma.t("PULSA LA TECLA")
	var partes: Array = []
	if Teclas.TECLAS_FABRICA.has(accion):
		partes.append(Teclas.nombre(accion))
	if Teclas.BOTONES_FABRICA.has(accion):
		partes.append(Mando.nombre(accion))
	return "%s: %s" % [Idioma.t(NOMBRES_ACCION[accion]), " / ".join(partes)]


func _draw() -> void:
	if _desde_pausa:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.06, 0.05, 0.1, 0.88))
	else:
		_dibujar_fondo()
	var cabecera := ""
	match _vista:
		Vista.PRINCIPAL: _dibujar_titulo()
		Vista.OPCIONES: cabecera = Idioma.t("OPCIONES")
		Vista.PAUSA: cabecera = Idioma.t("PAUSA")
		Vista.CONTROLES: cabecera = Idioma.t("CONTROLES")
		Vista.CAMBIOS: cabecera = Idioma.t("QUÉ HAY NUEVO")
		Vista.TECLAS: cabecera = Idioma.t("CAMBIAR TECLAS Y BOTONES")
	if cabecera != "":
		var ancho := Juego.fuente_grande.get_string_size(cabecera, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(Juego.fuente_grande, Vector2(320.0 - ancho * 0.5, 92), cabecera,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_ORO)
	for i in _items.size():
		_dibujar_boton(i)
	if _vista == Vista.PRINCIPAL and not solo_titulo:
		_dibujar_instrucciones()
	if _vista == Vista.CONTROLES:
		_dibujar_controles()
	if _vista == Vista.CAMBIOS:
		_dibujar_cambios()
	if _vista == Vista.TECLAS:
		var notas := notas_teclas()
		for i in notas.size():
			draw_string(Juego.fuente, Vector2(0, 336 + i * 12), notas[i], HORIZONTAL_ALIGNMENT_CENTER, 640, 8,
					COLOR_GRIS)


func _dibujar_fondo() -> void:
	draw_rect(Rect2(0, 0, 640, 360), COLOR_FONDO)
	for c in _caen:
		draw_set_transform(c.pos, c.ang)
		draw_texture(c.tex, Vector2(-16, -22), Color(0.42, 0.38, 0.5))
	draw_set_transform(Vector2.ZERO)


func _dibujar_titulo() -> void:
	var titulo := Idioma.t("LA CASA SIEMPRE GANA")
	var ancho := Juego.fuente_grande.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 2.0
	var origen := Vector2(320.0 - ancho * 0.5, 92)
	for capa in [[Vector2(2, 2), Color8(143, 35, 64)], [Vector2.ZERO, COLOR_ORO]]:
		draw_set_transform(origen + capa[0], 0.0, Vector2(2, 2))
		draw_string(Juego.fuente_grande, Vector2.ZERO, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, capa[1])
	draw_set_transform(Vector2.ZERO)


func _dibujar_boton(i: int) -> void:
	var caja := _caja(i)
	var elegido := i == _indice
	draw_rect(caja, Color8(122, 90, 160) if elegido else Color8(42, 31, 61))
	draw_rect(caja, COLOR_ORO if elegido else Color8(74, 52, 102), false, 1.0)
	draw_string(Juego.fuente, Vector2(caja.position.x, caja.position.y + 12), _texto(_items[i]),
			HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, 8, COLOR_CREMA)


func _dibujar_instrucciones() -> void:
	var lineas := instrucciones()
	for i in lineas.size():
		draw_string(Juego.fuente, Vector2(0, 306 + i * 12), lineas[i], HORIZONTAL_ALIGNMENT_CENTER, 640, 8,
				COLOR_GRIS)


## La tabla de controles (los botones, los del mando que se está usando) y las notas de debajo.
func _dibujar_controles() -> void:
	var y := 118.0
	for c in [1, 2]:
		draw_string(Juego.fuente, Vector2(COLUMNAS[c][0], y), [Idioma.t("TECLADO"), Idioma.t("MANDO")][c - 1],
				HORIZONTAL_ALIGNMENT_LEFT, COLUMNAS[c][1], 8, COLOR_ORO)
	for fila in filas_controles():
		y += 16.0
		for c in 3:
			draw_string(Juego.fuente, Vector2(COLUMNAS[c][0], y), fila[c], HORIZONTAL_ALIGNMENT_LEFT, COLUMNAS[c][1],
					8, COLOR_CREMA if c == 0 else COLOR_GRIS)
	y += 8.0
	for nota in notas_controles():
		y += 14.0
		draw_string(Juego.fuente, Vector2(0, y), nota, HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_GRIS)


## Las versiones de CambiosDB, de la más nueva hacia atrás, mientras quepan encima del botón.
func _dibujar_cambios() -> void:
	for bloque in cambios_visibles():
		draw_string(Juego.fuente, Vector2(0, bloque.y), Idioma.t("VERSIÓN %s") % bloque.version,
				HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_ORO)
		for i in bloque.lineas.size():
			draw_string(Juego.fuente, Vector2(0, bloque.y + 13.0 + i * 11.0), Idioma.t(bloque.lineas[i]),
					HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_CREMA)


## Las versiones que caben en la pantalla, con la altura de su título: [{version, lineas, y}].
func cambios_visibles() -> Array:
	var y := 118.0
	var fuera: Array = []
	for v in CambiosDB.VERSIONES:
		var alto: float = 13.0 + v.lineas.size() * 11.0
		if y + alto - 11.0 > 304.0:
			break
		fuera.append({"version": v.version, "lineas": v.lineas, "y": y})
		y += alto + 7.0
	return fuera


## Las filas de la pantalla de controles, ya traducidas: [acción, teclado, mando].
func filas_controles() -> Array:
	return [
		[Idioma.t("MOVERSE"), Teclas.texto_mover(), Idioma.t("STICK O CRUCETA")],
		[Idioma.t("RODAR (ESQUIVAS TODO)"), Teclas.texto("voltereta"), Mando.nombre("voltereta")],
		[Idioma.t("ÓRDAGO (BORRA LAS BALAS)"), Teclas.texto("ordago"), Mando.nombre("ordago")],
		[Idioma.t("VOLCAR MESAS, COMPRAR Y JUGAR"), Teclas.texto("interactuar"), Mando.nombre("interactuar")],
		[Idioma.t("ORDENAR LAS CARTAS"), Idioma.t("ARRASTRARLAS CON EL RATÓN"), Mando.nombre("cartas")],
		[Idioma.t("PAUSAR"), "ESC", Mando.nombre("pausa")],
	]


func notas_controles() -> Array:
	return [
		Idioma.t("TU PERSONAJE ATACA SOLO: TÚ ESQUIVAS Y PONES LAS CARTAS EN ORDEN."),
		Idioma.t("PAREJA EN UN TECLADO: TECLAS FIJAS. J1: WASD, ESPACIO, Q Y E."),
		Idioma.t("J2: FLECHAS, INTRO (RODAR), MAYÚS DCHA. (ÓRDAGO) Y FIN (INTERACTUAR)."),
	]


## Debajo de CAMBIAR TECLAS: cómo se hace y a quién no le afecta.
func notas_teclas() -> Array:
	return [
		Idioma.t("ELIGE UNA Y PULSA LA NUEVA. ESC: DEJARLA COMO ESTABA."),
		Idioma.t("CON EL TECLADO REPARTIDO ENTRE DOS, CADA MITAD TIENE SUS TECLAS FIJAS."),
	]


## Las cuatro líneas de abajo, ya traducidas: con el mando enseñan sus botones.
func instrucciones() -> Array:
	if Mando.activo:
		return [
			Idioma.t("MUÉVETE CON EL STICK O LA CRUCETA. TU PERSONAJE ATACA SOLO."),
			Idioma.t("CADA CICLO, TUS CARTAS SE EJECUTAN DE IZQUIERDA A DERECHA."),
			Idioma.t("EL ORDEN IMPORTA: ORDÉNALAS CON %s ENTRE SALA Y SALA.") % Mando.nombre("cartas"),
			Idioma.t("%s: RODAR (ESQUIVAS TODO). %s: ÓRDAGO (BORRA LAS BALAS). %s: VOLCAR MESAS.") % [
				Mando.nombre("voltereta"), Mando.nombre("ordago"), Mando.nombre("interactuar")],
		]
	if Juego.tactil:
		return [
			Idioma.t("DESLIZA EL DEDO POR LA SALA PARA ANDAR. TU PERSONAJE ATACA SOLO."),
			Idioma.t("CADA CICLO, TUS CARTAS SE EJECUTAN DE IZQUIERDA A DERECHA."),
			Idioma.t("EL ORDEN IMPORTA: PONLAS BIEN ENTRE SALA Y SALA."),
			Idioma.t("BOTONES DE LA DERECHA: RODAR (ESQUIVAS TODO) Y ÓRDAGO (BORRA LAS BALAS)."),
		]
	return [
		Idioma.t("MUÉVETE CON %s. TU PERSONAJE ATACA SOLO.") % Teclas.texto_mover(),
		Idioma.t("CADA CICLO, TUS CARTAS SE EJECUTAN DE IZQUIERDA A DERECHA."),
		Idioma.t("EL ORDEN IMPORTA: PONLAS BIEN ENTRE SALA Y SALA."),
		Idioma.t("%s: RODAR (ESQUIVAS TODO). %s: ÓRDAGO (BORRA LAS BALAS). %s: VOLCAR MESAS.") % [
			Teclas.nombre("voltereta"), Teclas.nombre("ordago"), Teclas.nombre("interactuar")],
	]
