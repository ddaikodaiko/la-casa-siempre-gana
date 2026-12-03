class_name Pantalla
extends Control
## El final de la partida. Si ganas: tres sietes, lluvia de monedas y marcador.
## Si pierdes, solo el marcador. Enter salta la animación y, ya terminada, sale.

signal aceptada
signal seguir_infinito
signal otra_mano  # repetir con el mismo personaje, mesa y modo, sin pasar por el menú

const COLOR_CREMA := Color8(247, 236, 210)
const COLOR_ORO := Color8(247, 198, 74)
const COLOR_GRIS := Color8(168, 154, 142)
const COLOR_ROJO := Color8(214, 61, 79)
const COLOR_FONDO := Color8(20, 16, 30)

const FIN_RODILLOS := 2.5
const SEG_POR_DATO := 0.55
const SEG_POR_DESBLOQUEO := 0.2
const POR_FILA := 16
const ANCHO_CASILLA := 36.0
const MAX_NOVEDADES := 32
const Y_BOTONES := 334.0
const COLOR_DUENO := Color8(232, 160, 190)  # la voz del Dueño, en otro color

var _gano := false
var _historia := false  # con las tres pistas oídas, el final es otro
var _opcion := 0
var _t := 0.0
var _inicio_datos := 0.4
var _inicio_novedades := 0.0
var _fin := 0.0
var _datos: Array = []
var _novedades: Array = []
var _monedas: Array = []
var _sonados := {}
var _tex_rodillos: Texture2D
var _tex_moneda: Texture2D
var _tex_jugador: Texture2D
var _tex_cerrada: Texture2D
var _tex_trofeo: Texture2D
var _tex_dueno: Texture2D
var _frase := ""  # id de FrasesDB: lo que dice el Dueño
var _objetivo: Dictionary = {}  # Progreso.siguiente_objetivo(), al terminar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(640, 360)
	visible = false
	_tex_rodillos = load("res://assets/personajes/rodillos.png")
	_tex_moneda = load("res://assets/objetos/moneda.png")
	_tex_cerrada = load("res://assets/cartas/_hueco.png")
	_tex_trofeo = load("res://assets/objetos/trofeo.png")
	_tex_dueno = load("res://assets/personajes/dueno_retrato.png")


func mostrar_final(gano: bool, historia := false) -> void:
	_gano = gano
	_historia = gano and historia
	_opcion = 0
	_t = 0.0
	_sonados.clear()
	_monedas.clear()
	_tex_jugador = PersonajesDB.textura(Juego.personaje)
	_preparar_datos()
	_preparar_novedades()
	_preparar_frase(gano)
	_objetivo = Progreso.siguiente_objetivo()
	_inicio_datos = FIN_RODILLOS + 0.9 if gano else 0.5
	_inicio_novedades = _inicio_datos + _datos.size() * SEG_POR_DATO + 0.3
	_fin = _inicio_novedades + _novedades.size() * SEG_POR_DESBLOQUEO
	visible = true


func animacion_terminada() -> bool:
	return _t >= _fin


func _preparar_datos() -> void:
	var minutos := int(Juego.tiempo_partida) / 60
	var segundos := int(Juego.tiempo_partida) % 60
	_datos = [
		{"texto": "ENEMIGOS", "valor": Juego.enemigos_eliminados},
		{"texto": "MEJOR COMBO", "valor": roundi(Juego.mejor_combo)},
		{"texto": "MONEDAS GANADAS", "valor": Juego.oro_total},
		{"texto": "PUNTOS", "valor": Juego.puntos_reto(_gano)} if Juego.diario
		else {"texto": "OBJETOS", "valor": Juego.objetos_equipo().size()},
		{"texto": "TIEMPO", "fijo": "%d:%02d" % [minutos, segundos]},
		{"texto": "PERSONAJE", "fijo": PersonajesDB.nombre(Juego.personaje).to_upper()},
		{"texto": "MESA", "fijo": _nombre_mesa()},
	]
	# En el reto la mesa es siempre la misma: en su sitio, los golpes, que restan puntos.
	if Juego.diario:
		_datos[-1] = {"texto": "GOLPES RECIBIDOS", "valor": Juego.golpes}
	if Juego.desfile:
		# El invitado no sabe ni los golpes ni el tiempo exactos del equipo: ve el marcador, sin puntos.
		_datos[-1] = {"texto": "JEFES VENCIDOS", "valor": Juego.jefes_caidos(_gano)}
		if not Red.espejo:
			_datos[3] = {"texto": "PUNTOS", "valor": Juego.puntos_desfile(_gano)}
			_datos[2] = {"texto": "GOLPES RECIBIDOS", "valor": Juego.golpes}
			_datos.append({"texto": "RÉCORD DEL DESFILE", "valor": Progreso.desfile_record(Juego.personaje)})
	if Juego.infinito:
		_datos.append({"texto": "RÉCORD INFINITO", "valor": Progreso.mejor_infinito})


func _nombre_mesa() -> String:
	if Juego.imposible:
		return Idioma.t("IMPOSIBLE")
	var nombre := Idioma.t("EXTREMO") if Juego.extremo else Idioma.t(PersonajesDB.MESAS[Juego.mesa].nombre).to_upper()
	if Juego.calor() > 0:  # el Contrato de la Casa va con la mesa
		nombre += "  " + Idioma.t("CALOR %d") % Juego.calor()
	return nombre


## El Dueño elige qué decir: las frases que aún no has oído van primero.
func _preparar_frase(gano: bool) -> void:
	var vistas: Array = Progreso.vistos.get("frases", [])
	var azar := RandomNumberGenerator.new()
	azar.randomize()
	_frase = FrasesDB.elegir(FrasesDB.contexto_actual(gano), vistas, azar)
	if _frase != "" and Progreso.ver("frases", _frase):
		Progreso.guardar()


func frase() -> String:
	return _frase


## Los botones del final. Al ganar: seguir en el infinito, otra mano o salir; al perder:
## otra mano o salir. En el reto diario, nada: solo cuenta un intento.
func opciones() -> Array:
	if Juego.diario:
		return []
	return ["infinito", "otra", "menu"] if _gano and not Juego.desfile else ["otra", "menu"]


func _hay_oferta() -> bool:
	return not opciones().is_empty() and animacion_terminada()


func _caja_opcion(i: int) -> Rect2:
	var n := opciones().size()
	var ancho := 180.0 if n >= 3 else 190.0
	var hueco := 12.0 if n >= 3 else 20.0
	var x0 := 320.0 - (n * ancho + (n - 1) * hueco) * 0.5
	return Rect2(x0 + i * (ancho + hueco), Y_BOTONES, ancho, 18)


func _elegir(opcion: int) -> void:
	Sonido.tocar("clic")
	visible = false
	match String(opciones()[opcion]):
		"infinito": seguir_infinito.emit()
		"otra": otra_mano.emit()
		_: aceptada.emit()


## Se cargan aquí y no al pintar: una textura cargada durante _draw sale en blanco.
func _preparar_novedades() -> void:
	_novedades = []
	for n in Juego.novedades.slice(0, MAX_NOVEDADES):
		var entrada: Dictionary = n.duplicate()
		match String(n.tipo):
			"carta":
				entrada["tex"] = CartasDB.textura(n.id)
				entrada["nombre"] = CartasDB.nombre(n.id)
			"objeto":
				entrada["tex"] = ObjetosDB.textura(n.id)
				entrada["nombre"] = ObjetosDB.nombre(n.id)
			"personaje":
				entrada["tex"] = PersonajesDB.textura(n.id)
				entrada["nombre"] = PersonajesDB.nombre(n.id)
			"logro":
				entrada["tex"] = _tex_trofeo
				entrada["nombre"] = LogrosDB.nombre(n.id)
			"mesa":
				entrada["nombre"] = Idioma.t(PersonajesDB.MESAS[int(n.id)].nombre)
			"dorso":
				entrada["tex"] = load("res://assets/objetos/carta_suelo_%d.png" % int(n.id))
				entrada["nombre"] = Idioma.t("DORSO NUEVO")
			"traje":
				entrada["tex"] = load("res://assets/personajes/pj_%s_gala.png" % n.id)
				entrada["nombre"] = Idioma.t("TRAJE DE GALA: %s") % PersonajesDB.nombre(n.id).to_upper()
		_novedades.append(entrada)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_sonar()
	if _gano and _t > FIN_RODILLOS:
		_mover_monedas(delta)
	queue_redraw()


func _una_vez(clave: String) -> bool:
	if _sonados.has(clave):
		return false
	_sonados[clave] = true
	return true


func _sonar() -> void:
	if _gano:
		for i in 3:
			if _t >= _parada(i) and _una_vez("rodillo%d" % i):
				Sonido.tocar("mult", 1.0 + i * 0.25)
		if _t >= FIN_RODILLOS and _una_vez("premio"):
			Sonido.tocar("victoria")
			Sonido.tocar("explosion", 0.7)
			Sonido.musica("victoria")
	for i in _datos.size():
		if _t >= _inicio_datos + i * SEG_POR_DATO and _una_vez("dato%d" % i):
			Sonido.tocar("tick", 1.0 + i * 0.12)
	for i in _novedades.size():
		if _t >= _inicio_novedades + i * SEG_POR_DESBLOQUEO and _una_vez("nov%d" % i):
			Sonido.tocar("carta_coger", 1.0 + (i % 8) * 0.08, -4.0)


func _parada(i: int) -> float:
	return 1.0 + i * 0.6


func _mover_monedas(delta: float) -> void:
	if _monedas.size() < 170 and randf() < delta * 90.0:
		_monedas.append({"pos": Vector2(randf_range(0.0, 640.0), -10.0), "vel": randf_range(70.0, 190.0),
				"fase": randf() * 4.0})
	for m in _monedas:
		m.pos.y += m.vel * delta
		m.fase += delta * 11.0
		if m.pos.y > 370.0:
			m.pos = Vector2(randf_range(0.0, 640.0), -10.0)


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		if not _hay_oferta():
			_avanzar()
			return
		for i in opciones().size():
			if _caja_opcion(i).has_point(evento.position):
				_elegir(i)


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	# Con el mando, medio segundo de respiro: si mueres aporreando A para rodar, no te saltas el final.
	if Mando.es_mando(evento) and _t < 0.5:
		return
	var tecla := Mando.tecla(evento)  # el mando hace de teclas: A acepta, B sale
	if tecla == KEY_NONE:
		return
	if _hay_oferta():
		match tecla:
			KEY_LEFT, KEY_A:
				_opcion = wrapi(_opcion - 1, 0, opciones().size())
				Sonido.tocar("clic")
			KEY_RIGHT, KEY_D:
				_opcion = wrapi(_opcion + 1, 0, opciones().size())
				Sonido.tocar("clic")
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_elegir(_opcion)
			KEY_ESCAPE:
				_elegir(opciones().find("menu"))
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if tecla not in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		return
	get_viewport().set_input_as_handled()
	_avanzar()


func _avanzar() -> void:
	if animacion_terminada():
		visible = false
		aceptada.emit()
	else:
		_t = _fin
		for i in 3:
			_sonados["rodillo%d" % i] = true
		_sonados["premio"] = true
		if _gano:
			Sonido.musica("victoria")
		for i in _datos.size():
			_sonados["dato%d" % i] = true
		for i in _novedades.size():
			_sonados["nov%d" % i] = true


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), COLOR_FONDO)
	if _gano:
		_dibujar_monedas()
		_dibujar_rodillos()
	if not _gano or _t >= FIN_RODILLOS:
		_dibujar_titulo()
	if _t >= _inicio_datos:
		_dibujar_datos()
		_dibujar_jugador()
	if _t >= _inicio_novedades and not _novedades.is_empty():
		_dibujar_novedades()
	if animacion_terminada():
		_dibujar_objetivo()
	if _hay_oferta():
		_dibujar_oferta()
	elif animacion_terminada() and fmod(_t, 1.0) < 0.65:
		draw_string(Juego.fuente, Vector2(0, 352),
				Idioma.t("TOCA PARA CONTINUAR") if Juego.tactil else (Idioma.t("PULSA %s") % Mando.nombre("aceptar"))
				if Mando.activo else Idioma.t("PULSA ENTER"), HORIZONTAL_ALIGNMENT_CENTER, 640, 8,
				Color8(108, 207, 148))


func _dibujar_oferta() -> void:
	var textos := {"infinito": Idioma.t("SEGUIR: MODO INFINITO"), "otra": Idioma.t("OTRA MANO"),
			"menu": Idioma.t("SALIR AL MENÚ")}
	var lista := opciones()
	for i in lista.size():
		var caja := _caja_opcion(i)
		var elegida := i == _opcion
		var fuerte: bool = lista[i] != "menu"
		draw_rect(caja,
				Color8(143, 35, 64) if elegida and fuerte else Color8(74, 52, 102) if elegida else Color8(42, 31, 61))
		draw_rect(caja, COLOR_ORO if elegida else COLOR_GRIS, false, 1.0)
		var texto: String = textos[lista[i]]
		if elegida and Mando.activo:
			texto += "  (%s)" % Mando.nombre("aceptar")
		draw_string(Juego.fuente, caja.position + Vector2(0, 13), texto, HORIZONTAL_ALIGNMENT_CENTER, caja.size.x, 8,
				COLOR_CREMA)


## La barra del siguiente desbloqueo: debajo de lo desbloqueado, o en su sitio si no hay nada.
func _dibujar_objetivo() -> void:
	if _objetivo.is_empty():
		return
	var y := 236.0
	if not _novedades.is_empty():
		y = 232.0 + ceili(float(_novedades.size()) / POR_FILA) * 47.0 + 14.0
	if y > 318.0:
		return
	var actual := int(_objetivo.actual)
	var meta := maxi(int(_objetivo.meta), 1)
	draw_string(Juego.fuente, Vector2(0, y), Idioma.t("SIGUIENTE: %s") % _objetivo.texto, HORIZONTAL_ALIGNMENT_CENTER,
			640, 8, COLOR_GRIS)
	var barra := Rect2(220, y + 5, 160, 6)
	draw_rect(barra, Color8(42, 31, 61))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(float(actual) / meta, 0.0, 1.0), barra.size.y)),
			COLOR_ORO)
	draw_rect(barra, COLOR_GRIS, false, 1.0)
	draw_string(Juego.fuente, Vector2(barra.end.x + 6, y + 11), "%d/%d" % [actual, meta], HORIZONTAL_ALIGNMENT_LEFT, -1,
			8, COLOR_CREMA)


## El Dueño, pequeño, y su comentario. "y" es la línea base del texto.
func _dibujar_frase(y: float, escala: float) -> void:
	if _frase == "":
		return
	var texto := FrasesDB.texto(_frase)
	var lado := 16.0 * escala
	var ancho := Juego.fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var x := 320.0 - (lado + 6.0 + ancho) * 0.5
	draw_texture_rect(_tex_dueno, Rect2(x, y - 4.0 - lado * 0.5, lado, lado), false)
	draw_string(Juego.fuente, Vector2(x + lado + 6.0, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, COLOR_DUENO)


func _dibujar_monedas() -> void:
	for m in _monedas:
		var marco := int(m.fase) % 4
		draw_texture_rect_region(_tex_moneda, Rect2(m.pos, Vector2(8, 8)), Rect2(marco * 8, 0, 8, 8),
				Color(1, 1, 1, 0.55))


func _dibujar_rodillos() -> void:
	# Grandes al centro y, al salir los tres sietes, suben a acompañar al título.
	var avance := smoothstep(FIN_RODILLOS, FIN_RODILLOS + 0.5, _t)
	var escala: float = lerpf(5.0, 2.0, avance)
	var y: float = lerpf(130.0, 62.0, avance)
	var lado := 10.0 * escala
	var hueco := 3.0 * escala
	var total := lado * 3.0 + hueco * 2.0
	var x0 := 320.0 - total * 0.5
	draw_rect(Rect2(x0 - hueco, y - hueco, total + hueco * 2.0, lado + hueco * 2.0), Color8(143, 35, 64))
	for i in 3:
		var caja := Rect2(x0 + i * (lado + hueco), y, lado, lado)
		draw_rect(caja.grow(1.0), Color8(20, 16, 30))
		draw_rect(caja, COLOR_CREMA)
		var simbolo := 0 if _t >= _parada(i) else int(_t * 20.0 + i) % 3
		draw_texture_rect_region(_tex_rodillos, caja, Rect2(simbolo * 10, 0, 10, 10))
	if _t < FIN_RODILLOS:
		draw_string(Juego.fuente_grande, Vector2(0, 220), Idioma.t("JACKPOT"), HORIZONTAL_ALIGNMENT_CENTER, 640, 16,
				COLOR_GRIS)


func _dibujar_titulo() -> void:
	var titulo := (Idioma.t("LA CASA ERES TÚ") if _historia else Idioma.t("HAS DESBANCADO A LA CASA") if _gano
			else Idioma.t("LA CASA GANA"))
	var ancho := Juego.fuente_grande.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 2.0
	var origen := Vector2(320.0 - ancho * 0.5, 46.0)
	var principal := COLOR_ORO if _gano else COLOR_ROJO
	for capa in [[Vector2(2, 2), Color8(143, 35, 64) if _gano else Color8(42, 31, 61)], [Vector2.ZERO, principal]]:
		draw_set_transform(origen + capa[0], 0.0, Vector2(2, 2))
		draw_string(Juego.fuente_grande, Vector2.ZERO, titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, capa[1])
	draw_set_transform(Vector2.ZERO)
	var frase: String
	if _gano:
		# Al ganar, el Dueño habla en lugar de la frase de siempre (si tiene algo que decir).
		if _frase != "":
			_dibujar_frase(100.0, 1.0)
		else:
			draw_string(Juego.fuente, Vector2(0, 100), Idioma.t("POR ESTA VEZ, LA CASA HA PERDIDO."),
					HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_CREMA)
	else:
		_dibujar_frase(78.0, 2.0)
		frase = ((Idioma.t("HAS CAÍDO CONTRA EL JEFE %d DE %d.") % [Juego.ronda, Juego.orden_jefes.size()])
				if Juego.desfile else (Idioma.t("HAS LLEGADO AL PISO %d EN EL MODO INFINITO.") % Juego.piso)
				if Juego.infinito else (Idioma.t("HAS CAÍDO EN EL PISO %d DE %d.") % [Juego.piso, Juego.PISOS_TOTALES]))
		draw_string(Juego.fuente, Vector2(0, 100), frase, HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_CREMA)
	if Juego.diario:
		var nota := Idioma.t("RETO DEL %s") % Juego.fecha_reto
		if not Juego.reto_puntuable:
			nota += "  " + Idioma.t("PRÁCTICA: ESTE INTENTO NO PUNTÚA")
		draw_string(Juego.fuente, Vector2(0, 112), nota, HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_GRIS)


func _dibujar_datos() -> void:
	var x := 150.0
	for i in _datos.size():
		var inicio := _inicio_datos + i * SEG_POR_DATO
		if _t < inicio:
			continue
		var y := 122.0 + i * 13.0
		var dato: Dictionary = _datos[i]
		draw_string(Juego.fuente, Vector2(x, y), Idioma.t(dato.texto), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, COLOR_GRIS)
		var texto: String
		if dato.has("fijo"):
			texto = dato.fijo
		else:
			# El número sube como un contador de tragaperras.
			var avance := clampf((_t - inicio) / (SEG_POR_DATO * 0.85), 0.0, 1.0)
			texto = str(roundi(float(dato.valor) * avance))
		draw_string(Juego.fuente, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_RIGHT, 220, 8, COLOR_CREMA)


func _dibujar_jugador() -> void:
	var y := 122.0 + (sin(_t * 8.0) * 4.0 if _gano else 0.0)
	var columna := 2 + int(_t * 9.0) % 4 if _gano else int(_t * 2.0) % 2
	draw_texture_rect_region(_tex_jugador, Rect2(430, y, 80, 80), Rect2(columna * 16, 0, 16, 16))


func _dibujar_novedades() -> void:
	draw_string(Juego.fuente, Vector2(0, 222), Idioma.t("DESBLOQUEADO"), HORIZONTAL_ALIGNMENT_CENTER, 640, 8, COLOR_ORO)
	var filas: int = ceili(float(_novedades.size()) / POR_FILA)
	var ultimo := -1
	for i in _novedades.size():
		var inicio := _inicio_novedades + i * SEG_POR_DESBLOQUEO
		if _t < inicio:
			break
		ultimo = i
		var en_fila: int = mini(POR_FILA, _novedades.size() - (i / POR_FILA) * POR_FILA)
		var x0 := 320.0 - en_fila * ANCHO_CASILLA * 0.5 + 2.0
		var p := Vector2(x0 + (i % POR_FILA) * ANCHO_CASILLA, 228.0 + (i / POR_FILA) * 47.0)
		var salto := (1.0 - clampf((_t - inicio) / 0.15, 0.0, 1.0)) * 8.0
		_dibujar_novedad(_novedades[i], p + Vector2(0, -salto))
	if ultimo >= 0:
		var nombre: String = _novedades[ultimo].nombre
		draw_string(Juego.fuente, Vector2(0, 232.0 + filas * 47.0), nombre.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 640,
				8, COLOR_CREMA)


func _dibujar_novedad(n: Dictionary, p: Vector2) -> void:
	match String(n.tipo):
		"carta":
			draw_texture(n.tex, p)
		"objeto", "logro":
			draw_texture(_tex_cerrada, p)
			draw_texture(n.tex, p + Vector2(10, 16))
		"personaje", "traje":
			draw_texture(_tex_cerrada, p)
			draw_texture_rect_region(n.tex, Rect2(p + Vector2(0, 6), Vector2(32, 32)), Rect2(0, 0, 16, 16))
		"dorso":
			draw_texture(_tex_cerrada, p)
			draw_texture(n.tex, p + Vector2(8, 11))
		"mesa":
			draw_texture(_tex_cerrada, p)
			draw_rect(Rect2(p + Vector2(6, 12), Vector2(20, 20)), COLOR_ORO)
