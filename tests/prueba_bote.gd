extends SceneTree
## El Bote: sube al limpiar, baja con los golpes, se cobra quedándose encima y se guarda.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_bote.gd

const NORMAL := 1  # GeneradorMazmorra.Tipo
const JEFE := 4
const APUESTAS := 6
const CARTA := 2  # Recogible.Clase
const OBJETO := 6
const BOTE := 9

var _fallos := 0
var J: Node
var m
var B
var P
var _copia := {}


func _ok(c: bool, que: String) -> void:
	print("bien: " if c else "MAL: ", que)
	if not c:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


## Todo lo de esa clase que hay en el suelo.
func _hay(clase: int) -> Array:
	return m._recogibles.get_children().filter(func(r): return is_instance_valid(r) and r.clase == clase and not r.is_queued_for_deletion())


func _despejar() -> void:
	for r in m._recogibles.get_children():
		r.queue_free()
	m._selector.cerrar()
	m._quitar_sustituir()
	paused = false
	await _esperar(2)


## Acaba la pelea de una sala de ese tipo con el jugador lejos de todo.
func _acabar_sala(tipo: int) -> void:
	await _despejar()
	m.jugador.position = Vector2(40, 60)
	if m.jugador2 != null:
		m.jugador2.position = Vector2(40, 80)
	m.actual = {"pos": Vector2i(50, 50), "tipo": tipo, "semilla": 1234, "limpia": false, "visitada": true}
	m._horda.limpiar()
	m._prob_carta = 0.0  # sin la carta de la sala: aquí solo se mira el Bote
	m.en_combate = true
	m._terminar_combate()
	await _esperar(6)


func _correr() -> void:
	J = root.get_node("Juego")
	B = load("res://scripts/bote.gd")
	P = load("res://scripts/progreso.gd")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	_copia = P.contadores.duplicate(true)

	_premios()
	await _en_solitario()
	await _guardado()
	await _en_pareja()

	P.contadores = _copia
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _premios() -> void:
	var antes := 0
	for n in range(1, B.MAX + 1):
		var premio: Dictionary = B.premio(n, 3)
		_ok(int(premio.monedas) >= antes and int(premio.monedas) > 0, "el peldaño %d no da menos monedas que el anterior (%d)" % [n, premio.monedas])
		antes = int(premio.monedas)
		_ok(B.nombre(n) != "", "y tiene nombre")
	_ok(int(B.premio(0, 1).monedas) == 0, "sin bote no hay premio")
	_ok(int(B.premio(99, 1).monedas) == int(B.premio(B.MAX, 1).monedas), "por encima del máximo, el máximo")
	_ok(B.parte(7, 2) == 4 and B.parte(7, 1) == 7, "en pareja las monedas van a medias, hacia arriba")
	var tapado: Array = [Rect2(Vector2(320, 160) + B.SITIOS[0] - Vector2(8, 8), Vector2(16, 16))]
	_ok(B.sitio(Vector2(320, 160), tapado) == Vector2(320, 160) + B.SITIOS[1], "no sale dentro de una mesa o una columna")


func _en_solitario() -> void:
	m.empezar_partida("tahur", 0)
	await _esperar(3)
	_ok(J.bote == 0, "se empieza sin bote")
	await _acabar_sala(NORMAL)
	_ok(J.bote == 1 and _hay(BOTE).size() == 1, "al limpiar una sala sube a 1 y sale en el suelo")
	await _acabar_sala(APUESTAS)
	_ok(J.bote == 1 and _hay(BOTE).is_empty(), "la emboscada no cuenta")
	await _acabar_sala(JEFE)
	_ok(J.bote == 2, "un jefe sí")
	for _i in 8:
		await _acabar_sala(NORMAL)
	_ok(J.bote == B.MAX, "no pasa del máximo")

	# ---- los golpes
	P.logros.erase("avaricia")
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.bote == B.MAX - 1 and P.logros.has("avaricia"), "un golpe baja un peldaño (y de un bote alto, su logro)")
	m._jugo.limpiar()
	J.bote = 0
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.bote == 0, "nunca baja de cero")
	m._jugo.limpiar()

	# ---- cobrar: hay que quedarse encima
	await _acabar_sala(NORMAL)
	var r = _hay(BOTE)[0]
	var oro: int = J.oro
	m.jugador.position = r.position
	await _esperar(8)
	m.jugador.position = Vector2(40, 60)
	await _esperar(40)
	_ok(J.bote == 1 and J.oro == oro, "pasar por encima no lo cobra")
	m.jugador.position = r.position
	await _esperar(45)
	_ok(J.bote == 0 and J.oro == oro + int(B.premio(1, 1).monedas), "quedarse encima, sí: monedas y el bote a cero")
	_ok(_hay(BOTE).is_empty(), "y desaparece del suelo")

	# ---- si la sala acaba contigo encima, no se cobra solo
	await _despejar()
	var sitio: Vector2 = B.sitio(Vector2(320, 160), m._sala.solidos + m._sala.cajas_mesas)
	m.jugador.position = sitio
	J.bote = 1
	m._crear_bote()
	await _esperar(60)
	_ok(J.bote == 1, "si aparece debajo de ti, antes tienes que apartarte")

	# ---- cada premio
	J.vida = 2
	await _cobrar(3)
	_ok(J.vida == 3, "el 3 cura medio corazón")
	await _cobrar(4)
	_ok(paused and m._selector.visible and m._selector._ids.size() == 3, "el 4 da a elegir entre tres cartas")
	await _despejar()
	var ordagos: int = J.ordagos
	await _cobrar(5)
	_ok(J.ordagos == ordagos + 1 and m._selector._ids.size() == 3, "el 5, carta y órdago")
	await _despejar()
	var objetos: int = J.objetos.size()
	P.logros.erase("pleno")
	m.actual = {"pos": Vector2i(50, 50), "tipo": JEFE, "semilla": 77, "limpia": true, "premio_cogido": false}
	await _cobrar(6)
	_ok(J.objetos.size() == objetos + 1 and P.logros.has("pleno"), "el 6, un objeto (y su logro)")
	_ok(m.actual.premio_cogido == false, "y no gasta el premio del jefe")
	await _despejar()

	# ---- el último jefe no deja bote (no hay después)
	J.piso = J.PISOS_TOTALES
	J.bote = 2
	await _acabar_sala(JEFE)
	_ok(J.bote == 2 and _hay(BOTE).is_empty(), "el último jefe no deja bote")
	J.infinito = true
	await _acabar_sala(JEFE)
	_ok(J.bote == 3, "salvo en el infinito, que sigue")
	J.infinito = false
	J.piso = 1


## Pone el bote en ese nivel y lo cobra.
func _cobrar(nivel: int) -> void:
	await _despejar()
	m.jugador.position = Vector2(40, 60)
	J.bote = nivel
	m._crear_bote()
	await _esperar(4)
	m.jugador.position = _hay(BOTE)[0].position
	await _esperar(48)


func _guardado() -> void:
	J.bote = 4
	var datos: Dictionary = J.volcar()
	J.bote = 0
	J.restaurar(datos)
	_ok(J.bote == 4, "se guarda con la partida")
	datos.erase("bote")
	J.restaurar(datos)
	_ok(J.bote == 0, "una partida de antes del Bote empieza sin él")
	J.bote = 5
	J.nueva_partida(1, "tahur", 0)
	_ok(J.bote == 0, "y una nueva, también")


func _en_pareja() -> void:
	var valida: Script = load("res://scripts/pareja.gd")
	_ok(valida.CAMPOS_JUEGO.has("bote"), "el invitado ve el Bote")
	_ok(not valida._vale_para_juego("bote", 99) and not valida._vale_para_juego("bote", -1) and valida._vale_para_juego("bote", 6), "y no acepta niveles imposibles de fuera")
	m._coop_cfg = {"personaje2": "borracho", "entrada1": 0, "entrada2": 1}
	m.empezar_partida("tahur", 0)
	await _esperar(3)
	await _acabar_sala(NORMAL)
	_ok(J.bote == 1, "el bote es del equipo")
	m.jugador2._invulnerable_t = 0.0
	m.jugador2.recibir_golpe(1)
	_ok(J.bote == 0, "y el golpe de cualquiera lo baja")
	m._jugo.limpiar()
	await _despejar()
	J.bote = 5
	J.oro = 0
	J.oro2 = 0
	m.jugador.position = Vector2(40, 60)
	m.jugador2.position = Vector2(40, 80)
	m._crear_bote()
	await _esperar(4)
	m.jugador2.position = _hay(BOTE)[0].position
	await _esperar(48)
	var cada: int = B.parte(int(B.premio(5, 1).monedas), 2)
	_ok(J.oro == cada and J.oro2 == cada, "las monedas van a medias (%d y %d)" % [J.oro, J.oro2])
	await _esperar(2)
	var cartas := _hay(CARTA)
	_ok(m._selector.visible or cartas.size() == 2, "y sale una carta para cada uno")
	await _despejar()
	J.bote = 6
	var antes1: int = J.objetos.size()
	m.jugador.position = Vector2(40, 60)
	m.jugador2.position = Vector2(40, 80)
	m._crear_bote()
	await _esperar(4)
	var donde: Vector2 = _hay(BOTE)[0].position
	m.jugador.position = donde
	await _esperar(40)
	var ids: Array = _hay(OBJETO).map(func(r): return r.datos.id) + J.objetos.slice(antes1) + J.objetos2
	var distintos := {}
	for id in ids:
		distintos[id] = true
	_ok(ids.size() == 2 and distintos.size() == 2, "el lleno da un objeto distinto a cada uno %s" % [ids])
	await _despejar()
	J.quitar_coop()
