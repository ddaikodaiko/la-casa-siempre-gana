extends SceneTree
## La historia del Dueño: bienvenidas, comentarios tras cada jefe, pistas y final alternativo.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_historia.gd

var _fallos := 0
var J: Node
var P
var F
var m


func _ok(cond: bool, texto: String) -> void:
	print(("bien: " if cond else "MAL: ") + texto)
	if not cond:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _esperar(n: int) -> void:
	for _i in n:
		await process_frame


func _correr() -> void:
	J = root.get_node("Juego")
	P = load("res://scripts/progreso.gd")
	F = load("res://scripts/frases_db.gd")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._menu.cerrar()
	for parte in [_textos, _caben, _elegir, _pistas, _rotulo, _partida, _final, _red]:
		await parte.call()
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _todos() -> Array:
	var ids: Array = F.BIENVENIDAS.keys()
	for jefe in F.TRAS_JEFE:
		for k in F.TRAS_JEFE[jefe].size():
			ids.append("j_%s_%d" % [jefe, k])
	for n in F.PISTAS:
		ids += F.ids_pista(n)
	return ids + F.ids_final()


func _textos() -> void:
	_ok(F.BIENVENIDAS.size() >= 40, "hay %d bienvenidas" % F.BIENVENIDAS.size())
	for jefe in load("res://scripts/personajes_db.gd").JEFES:
		_ok(F.TRAS_JEFE.has(jefe) and F.TRAS_JEFE[jefe].size() >= 3, "tres comentarios al caer " + jefe)
	_ok(F.PISTAS.keys() == [5, 10, 20], "pistas a las 5, 10 y 20 partidas")
	var palabras := 0
	for n in F.PISTAS:
		for t in F.PISTAS[n]:
			palabras += String(t).split(" ", false).size()
	for t in F.FINAL:
		palabras += String(t).split(" ", false).size()
	_ok(palabras >= 200, "la historia tiene cuerpo (%d palabras)" % palabras)
	var sin_texto := []
	for id in _todos():
		if F.texto_historia(id) == "":
			sin_texto.append(id)
	_ok(sin_texto.is_empty(), "todos los ids tienen texto " + str(sin_texto))
	_ok(F.texto_historia("j_nadie_0") == "" and F.texto_historia("p_99_0") == "" and F.texto_historia("f_99") == "" and F.texto_historia("") == "", "los ids inventados no dan texto")


func _caben() -> void:
	var fuente: Font = load("res://assets/fuente/pixel.fnt")
	var I = load("res://scripts/idioma.gd")
	for codigo in ["es", "en", "pt", "fr", "de", "it"]:
		I.actual = codigo
		var mal := []
		for id in _todos():
			var t: String = F.texto_historia(id)
			# En el rótulo y en el epílogo caben como mucho tres líneas.
			for ancho in [352.0, 520.0]:
				if fuente.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, ancho, 8).y / fuente.get_height(8) > 3.01:
					mal.append("%s (%s)" % [id, t.length()])
			for i in t.length():
				if not fuente.has_char(t.unicode_at(i)):
					mal.append(id + " sin glifo " + t[i])
		if codigo != "es":
			for id in _todos():
				if F.texto_historia(id) == I.t(F.texto_historia(id)) and F.BIENVENIDAS.has(id) and F.BIENVENIDAS[id].texto == F.texto_historia(id):
					mal.append(id + " sin traducir")
		_ok(mal.is_empty(), "%s: caben en tres líneas, con sus letras y traducidas %s" % [codigo, mal.slice(0, 5)])
	I.actual = "es"


func _elegir() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var base := {"partidas": 7, "personaje": "mago", "victorias": 0, "racha": 0, "modo": "normal", "coop": false, "mesa": 0, "contrato": false}
	var raras := 0
	for _k in 40:
		var id: String = F.elegir_bienvenida(base, [], r)
		if not F.cumple_bienvenida(id, base):
			raras += 1
	_ok(raras == 0, "solo salen bienvenidas que cumplen sus condiciones")
	var vistas: Array = []
	for _k in F.BIENVENIDAS.size():
		var id: String = F.elegir_bienvenida(base, vistas, r)
		if vistas.has(id):
			break
		vistas.append(id)
	_ok(vistas.size() >= 13 and vistas.size() == F.BIENVENIDAS.keys().filter(func(b): return F.cumple_bienvenida(b, base)).size(), "pasan todas antes de repetir (%d)" % vistas.size())
	var primera: String = F.elegir_bienvenida({"partidas": 0, "personaje": "tahur", "victorias": 0, "racha": 0, "modo": "normal", "coop": false, "mesa": 0, "contrato": false}, [], r)
	_ok(F.cumple_bienvenida(primera, {"partidas": 0, "personaje": "tahur"}) and F.texto_historia(primera) != "", "la primera partida tiene bienvenida")
	_ok(F.cumple_bienvenida("b_primera", base) == false, "PRIMERA VISITA no sale en la séptima")
	var j := {}
	for _k in 30:
		j[F.elegir_tras_jefe("poker", j.keys(), r)] = true
	_ok(j.size() == 3, "tras un jefe salen las tres antes de repetir")
	_ok(F.elegir_tras_jefe("nadie", [], r) == "", "un jefe desconocido no dice nada")


func _pistas() -> void:
	_ok(F.pista_pendiente(4, []) == 0, "con 4 partidas aún no hay pista")
	_ok(F.pista_pendiente(5, []) == 5, "a la quinta, la primera")
	_ok(F.pista_pendiente(50, []) == 5, "si se llegó tarde, empieza por la primera")
	_ok(F.pista_pendiente(50, [5]) == 10 and F.pista_pendiente(50, [5, 10]) == 20, "y luego las demás, en orden")
	_ok(F.pista_pendiente(50, [5, 10, 20]) == 0, "oídas las tres, no hay más")
	_ok(F.pista_pendiente(9, [5]) == 0, "la de 10 espera a 10")
	_ok(not F.pistas_completas([5, 10]) and F.pistas_completas([5, 10, 20]), "están completas con las tres")


func _rotulo() -> void:
	var r = m._rotulo
	r.decir(["b_1", "b_2"])
	_ok(r.diciendo() and r.texto() == F.texto_historia("b_1"), "el rótulo dice la primera")
	var t := InputEventKey.new()
	t.keycode = KEY_ENTER
	t.pressed = true
	_ok(r.evento(t) and r.texto() == F.texto_historia("b_2"), "Intro pasa a la segunda")
	var otra := InputEventKey.new()
	otra.keycode = KEY_A
	otra.pressed = true
	_ok(not r.evento(otra) and r.diciendo(), "otra tecla no lo salta")
	_ok(r.evento(t) and not r.diciendo(), "y la última lo cierra")
	_ok(not r.evento(t), "callado, no se queda con la tecla")
	r.decir(["b_1"])
	for _k in 600:
		await process_frame
		if not r.diciendo():
			break
	_ok(not r.diciendo(), "se calla solo")
	r.decir(["b_1"])
	m._empezar_jefe()
	_ok(not r.diciendo(), "si empieza una pelea, se calla")
	m._horda.limpiar()
	m.en_combate = false


func _partida() -> void:
	P.vistos.erase("pistas")
	P.partidas = 0
	paused = false
	m._coop_cfg = {}
	m._saludar()
	_ok(m._rotulo.diciendo() and P.vistos.get("bienvenidas", []).size() >= 1, "al empezar, saluda")
	_ok(P.vistos.get("pistas", []).is_empty(), "sin partidas suficientes, no hay pista")
	P.partidas = 5
	m._saludar()
	_ok(P.vistos.get("pistas", []) == [5], "a las 5, cuenta la primera pista")
	_ok(m._rotulo._cola.size() == 3, "la pista tiene varias líneas")
	m._saludar()
	_ok(P.vistos.get("pistas", []) == [5], "en la siguiente, saluda normal (la pista no se repite)")
	P.partidas = 20
	m._saludar()
	m._saludar()
	_ok(P.vistos.get("pistas", []) == [5, 10, 20], "y después la segunda y la tercera, una por partida")
	P.vistos.erase("pistas")
	J.diario = true
	m._saludar()
	_ok(P.vistos.get("pistas", []).is_empty(), "en el reto no hay pistas")
	J.diario = false
	J.desfile = true
	m._saludar()
	_ok(P.vistos.get("pistas", []).is_empty(), "ni en el desfile")
	J.desfile = false
	P.vistos.erase("tras_jefe")
	J.orden_jefes = ["poker"]
	J.piso = 1
	m._comentar_jefe()
	_ok(m._rotulo.texto() in F.TRAS_JEFE["poker"], "tras un jefe, comenta")
	_ok(P.visto("tras_jefe", "j_poker_0") or P.visto("tras_jefe", "j_poker_1") or P.visto("tras_jefe", "j_poker_2"), "y queda anotado")


func _final() -> void:
	m._rotulo.callar()
	m._pantalla.visible = false
	P.vistos["pistas"] = [5, 10]
	m._acabar(true)
	_ok(m._pantalla.visible and not m._epilogo.visible, "con dos pistas, el final de siempre")
	m._pantalla.visible = false
	paused = false
	P.vistos["pistas"] = [5, 10, 20]
	m._acabar(true)
	_ok(m._epilogo.visible and not m._pantalla.visible, "con las tres, el final alternativo, antes del marcador")
	for _k in 60:
		var t := InputEventKey.new()
		t.keycode = KEY_ENTER
		t.pressed = true
		m._epilogo._unhandled_input(t)
		if not m._epilogo.visible:
			break
	_ok(not m._epilogo.visible and m._pantalla.visible and m._pantalla._historia, "al acabar el epílogo, el marcador con otro título")
	m._pantalla.visible = false
	paused = false
	m._acabar(false)
	_ok(m._pantalla.visible and not m._pantalla._historia, "perder no lleva el final alternativo")
	m._pantalla.visible = false
	paused = false
	J.desfile = true
	m._acabar(true)
	_ok(m._pantalla.visible and not m._epilogo.visible, "el desfile tampoco")
	J.desfile = false
	m._pantalla.visible = false
	paused = false


func _red() -> void:
	var r = m._rotulo
	r.callar()
	m._pareja._aplicar_evento([load("res://scripts/pareja.gd").DUENO, ["b_1", "b_2"]])
	_ok(r.diciendo(), "el invitado ve lo que dice el Dueño")
	r.callar()
	for malo in [["b_no_existe"], "b_1", [5], [], range(30).map(func(_k): return "b_1")]:
		m._pareja._aplicar_evento([load("res://scripts/pareja.gd").DUENO, malo])
		_ok(not r.diciendo(), "un mensaje mal hecho no dice nada: " + str(malo).left(30))
