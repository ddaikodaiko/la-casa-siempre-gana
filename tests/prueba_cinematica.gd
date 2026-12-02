extends SceneTree
## La presentación del jefe estilo cómic: cuándo sale, cuánto dura, cómo se salta,
## que respeta el ajuste y que después siempre sale el cartel del nombre.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_cinematica.gd

const JEFES := ["pez", "tragaperras", "ruleta", "baccarat", "blackjack", "dados",
	"revolver", "bingo", "trilero", "cajero", "coctelero", "poker", "dueno"]

var _fallos := 0
var J: Node
var m


func _ok(cond: bool, texto: String) -> void:
	print(("bien: " if cond else "MAL: ") + texto)
	if not cond:
		_fallos += 1


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _tiempo_de(seg: float) -> int:
	# A 60 Hz y con --fixed-fps 60, cada physics_frame avanza 1/60 s. Un poco de holgura.
	return int(seg * 60.0) + 2


func _initialize() -> void:
	_correr.call_deferred()


func _empezar(pj := "tahur") -> void:
	paused = false
	m._coop_cfg = {}
	m.empezar_partida(pj, 0)


func _correr() -> void:
	J = root.get_node("Juego")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._menu.cerrar()
	# Las pruebas sueltas apagan la cinemática por defecto (ver Juego._ready):
	# aquí la queremos ENCENDIDA para comprobarla.
	J.cinematica_jefe = true
	for parte in [_todos_los_jefes, _duracion, _desactivada, _desfile_corto, _saltos, _cartel_despues, _jefe_desconocido]:
		await parte.call()
	print("FALLOS: %d" % _fallos)
	# Antes de cerrar, silenciamos el audio y esperamos un par de frames para que el
	# servidor de audio suelte los AudioStreamPlayback: así Godot no avisa de
	# "ObjectDB instances were leaked at exit".
	if m._sonido != null:
		m._sonido.silenciar()
		for _i in 5:
			await physics_frame
	quit(1 if _fallos > 0 else 0)


## La cinemática se dispara para cada uno de los 13 jefes.
func _todos_los_jefes() -> void:
	for id in JEFES:
		_empezar("tahur")
		await _esperar(2)
		J.cinematica_jefe = true
		m._horda.limpiar()
		J.orden_jefes = [id]
		J.poner_ronda(1)
		m._empezar_jefe()
		await _esperar(2)
		var vista: bool = m._cinematica != null and m._cinematica.en_curso()
		_ok(vista, "la cinemática sale con el jefe '%s'" % id)
		if m._cinematica != null:
			m._cinematica.saltar()
		await _esperar(2)


## Dura entre 1,2 y 1,8 s (DURACION = 1,5) en modo normal y acaba sola.
func _duracion() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = true
	m._horda.limpiar()
	J.orden_jefes = ["pez"]
	J.poner_ronda(1)
	m._empezar_jefe()
	await _esperar(2)
	_ok(m._cinematica.en_curso(), "en curso al empezar")
	await _esperar(_tiempo_de(0.6))
	_ok(m._cinematica.en_curso(), "sigue a los 0,6 s")
	await _esperar(_tiempo_de(1.2))
	_ok(not m._cinematica.en_curso(), "acaba sola antes de 1,9 s (dura 1,2-1,8 s)")


## Si el ajuste está apagado, no se muestra y el cartel sale en seguida.
func _desactivada() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = false
	m._horda.limpiar()
	J.orden_jefes = ["dueno"]
	J.poner_ronda(1)
	m._cartel.text = ""
	m._empezar_jefe()
	await _esperar(2)
	_ok(not m._cinematica.en_curso(), "con el ajuste a NO no se muestra")
	_ok(m._cartel.text != "", "y el cartel con el nombre sale igual")
	J.cinematica_jefe = true


## En el desfile dura menos (DURACION_DESFILE = 1 s).
func _desfile_corto() -> void:
	paused = false
	m._coop_cfg = {}
	m.empezar_partida("tahur", 0, false, false, true)
	await _esperar(2)
	J.cinematica_jefe = true
	m._horda.limpiar()
	J.orden_jefes = ["pez"]
	J.poner_ronda(1)
	m._empezar_jefe()
	await _esperar(2)
	_ok(m._cinematica.en_curso(), "en el desfile también sale")
	await _esperar(_tiempo_de(0.4))
	_ok(m._cinematica.en_curso(), "sigue a los 0,4 s")
	await _esperar(_tiempo_de(0.75))
	_ok(not m._cinematica.en_curso(), "en el desfile dura menos de 1,2 s")


## Varias entradas la saltan: una tecla, un botón de mando, un toque.
func _saltos() -> void:
	var casos := [
		["tecla", InputEventKey.new(), func(e): e.keycode = KEY_SPACE; e.pressed = true],
		["mando", InputEventJoypadButton.new(), func(e): e.button_index = JOY_BUTTON_A; e.pressed = true],
		["toque", InputEventScreenTouch.new(), func(e): e.pressed = true],
		["ratón", InputEventMouseButton.new(), func(e): e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true],
	]
	for caso in casos:
		_empezar("tahur")
		await _esperar(2)
		J.cinematica_jefe = true
		m._horda.limpiar()
		J.orden_jefes = ["pez"]
		J.poner_ronda(1)
		m._empezar_jefe()
		await _esperar(3)
		_ok(m._cinematica.en_curso(), "en curso antes del " + caso[0])
		var evento: InputEvent = caso[1]
		(caso[2] as Callable).call(evento)
		Input.parse_input_event(evento)
		await _esperar(2)
		_ok(not m._cinematica.en_curso(), "el " + caso[0] + " la salta")


## Tras la cinemática (acabada o saltada) siempre sale el cartel con el nombre del jefe.
func _cartel_despues() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = true
	m._horda.limpiar()
	J.orden_jefes = ["coctelero"]
	J.poner_ronda(1)
	m._cartel.text = ""
	m._empezar_jefe()
	await _esperar(2)
	_ok(m._cinematica.en_curso() and m._cartel.text == "", "mientras la cinemática va, el cartel aún no sale")
	m._cinematica.saltar()
	await _esperar(4)
	_ok(m._cartel.text != "", "al acabar/saltar la cinemática sale el cartel con el nombre")
	_ok(m.en_combate, "y el combate arranca de verdad")


## Si el jefe no tiene textura (o no existe), no bloquea: termina en el acto.
func _jefe_desconocido() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = true
	m._cinematica.lanzar("inventado_xyz", null, 1, 1.5)
	await _esperar(2)
	_ok(not m._cinematica.en_curso(), "sin textura, la cinemática ni empieza")
