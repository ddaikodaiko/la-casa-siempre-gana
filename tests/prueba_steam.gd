extends "res://tests/base.gd"
## Steam (scripts/plataforma.gd) con un GodotSteam falso: los logros llegan con su nombre de
## Steamworks, los ya conseguidos se mandan al arrancar, la superposición pausa la partida y,
## sin GodotSteam, no pasa nada.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_steam.gd

const PLATAFORMA := "res://scripts/plataforma.gd"

var J: Node
var m


## Lo que usa el juego de GodotSteam, apuntando lo que le piden.
class SteamFalso extends RefCounted:
	signal overlay_toggled(activa: bool, por_el_jugador: bool, app: int)
	var estado := 0
	var logros: Array = []
	var guardados := 0
	var callbacks := 0
	var deck := false
	var teclados: Array = []

	func steamInitEx() -> Dictionary:
		return {"status": estado, "verbal": "falso"}

	func setAchievement(nombre: String) -> bool:
		logros.append(nombre)
		return true

	func storeStats() -> bool:
		guardados += 1
		return true

	func run_callbacks() -> void:
		callbacks += 1

	func isSteamRunningOnSteamDeck() -> bool:
		return deck

	func showFloatingGamepadTextInput(modo: int, x: int, y: int, ancho: int, alto: int) -> bool:
		teclados.append([modo, x, y, ancho, alto])
		return true


func _esperar(n: int) -> void:
	for _i in n:
		await process_frame


func _correr() -> void:
	J = root.get_node("Juego")
	load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]
	var progreso = load("res://scripts/progreso.gd")
	progreso.logros = ["pez", "cien"]
	_nombres()
	await _sin_steam()
	await _con_steam(progreso)
	await _no_arranca()
	await _teclado_deck()
	await _superposicion()
	_terminar()


## Cada logro tiene un nombre de Steam distinto y válido (letras, números y _).
func _nombres() -> void:
	var P = load(PLATAFORMA)
	var vistos := {}
	var validos := true
	var patron := RegEx.create_from_string("^[A-Z0-9_]+$")
	for id in load("res://scripts/logros_db.gd").LOGROS:
		var n: String = P.nombre_api(id)
		validos = validos and patron.search(n) != null
		vistos[n] = true
	_ok(validos, "los nombres de Steam solo llevan A-Z, 0-9 y _")
	_ok(vistos.size() == load("res://scripts/logros_db.gd").LOGROS.size(), "y no se repite ninguno")
	_ok(P.nombre_api("pez_volador") == "PEZ_VOLADOR", "pez_volador es PEZ_VOLADOR")


## Sin GodotSteam (como en las pruebas, itch.io o la web) no hace nada y no se queja.
func _sin_steam() -> void:
	var p = load(PLATAFORMA).new()
	root.add_child(p)
	await _esperar(2)
	_ok(not p.activa(), "sin GodotSteam no está activa")
	J.marcar_logro("primera_sangre")
	await _esperar(1)
	_ok(p.mandados.is_empty(), "y un logro nuevo no va a ninguna parte")
	p.queue_free()


func _con_steam(progreso) -> void:
	var s := SteamFalso.new()
	var p = load(PLATAFORMA).new(s)
	root.add_child(p)
	await _esperar(3)
	_ok(p.activa(), "con GodotSteam está activa")
	_ok(s.logros.has("PEZ") and s.logros.has("CIEN"), "al arrancar manda los ya conseguidos")
	_ok(s.logros.size() == progreso.logros.size(), "todos los del progreso, uno por uno")
	_ok(s.guardados >= 1, "y los guarda en Steam")
	_ok(s.callbacks >= 2, "atiende a Steam en cada fotograma")
	var antes := s.guardados
	J.marcar_logro("ganar")
	_ok(s.logros.back() == "GANAR" and s.guardados == antes + 1, "un logro nuevo llega a Steam en el acto")
	J.logro_obtenido.emit("ganar")
	_ok(s.logros.count("GANAR") == 1, "y no se manda dos veces")
	J.logro_obtenido.emit("no_existe_xyz")
	_ok(not s.logros.has("NO_EXISTE_XYZ"), "uno que no es logro no se manda")
	p.queue_free()
	await _esperar(1)


## Si Steam no arranca (no está abierto, otro App ID), el juego sigue sin logros de Steam.
func _no_arranca() -> void:
	var s := SteamFalso.new()
	s.estado = 2
	var p = load(PLATAFORMA).new(s)
	root.add_child(p)
	await _esperar(2)
	_ok(not p.activa() and s.logros.is_empty() and s.callbacks == 0, "si Steam no arranca, no se usa")
	p.queue_free()


## En la Steam Deck, entrar en un campo de texto saca el teclado de Steam (el de correo si es
## de correo) junto al campo. Fuera de la Deck, no.
func _teclado_deck() -> void:
	for en_deck in [false, true]:
		var s := SteamFalso.new()
		s.deck = en_deck
		var p = load(PLATAFORMA).new(s)
		root.add_child(p)
		var campo := LineEdit.new()
		campo.position = Vector2(100, 50)
		campo.size = Vector2(200, 20)
		campo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
		var boton := Button.new()
		root.add_child(campo)
		root.add_child(boton)
		await _esperar(2)
		boton.grab_focus()
		await _esperar(1)
		_ok(s.teclados.is_empty(), "un botón no saca el teclado" + (" (Deck)" if en_deck else ""))
		campo.grab_focus()
		await _esperar(1)
		if en_deck:
			_ok(s.teclados.size() == 1 and s.teclados[0][0] == 2, "en la Deck, un campo de correo saca el teclado de correo")
			_ok(s.teclados.size() == 1 and s.teclados[0][3] > 0 and s.teclados[0][4] > 0, "y le dice dónde está el campo")
		else:
			_ok(s.teclados.is_empty(), "fuera de la Deck no saca el teclado de Steam")
		for n in [p, campo, boton]:
			n.queue_free()
		await _esperar(1)


## Abrir la superposición de Steam en plena partida la pausa, como Esc.
func _superposicion() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await _esperar(2)
	m._menu.cerrar()
	paused = false
	m._coop_cfg = {}
	m.empezar_partida("tahur", 0)
	await _esperar(3)
	_ok(not paused, "en partida")
	m._plataforma.superposicion.emit(true)
	await _esperar(1)
	_ok(paused and m._menu.visible, "al abrir la superposición se pausa con el menú de pausa")
	m._plataforma.superposicion.emit(false)
	await _esperar(1)
	_ok(paused, "al cerrarla sigue en pausa: se vuelve cuando el jugador quiera")
