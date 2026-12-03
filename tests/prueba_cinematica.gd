extends "res://tests/base.gd"
## La presentación del jefe estilo cómic: cuándo sale, cuánto dura, cómo se salta,
## que respeta el ajuste y que después siempre sale el cartel del nombre.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_cinematica.gd

const JEFES := ["pez", "tragaperras", "ruleta", "baccarat", "blackjack", "dados",
	"revolver", "bingo", "trilero", "cajero", "coctelero", "poker", "dueno"]

var J: Node
var m


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _tiempo_de(seg: float) -> int:
	# A 60 Hz y con --fixed-fps 60, cada physics_frame avanza 1/60 s. Un poco de holgura.
	return int(seg * 60.0) + 2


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
	for parte in [_todos_los_jefes, _duracion, _desactivada, _desfile_corto, _saltos, _cartel_despues, _jefe_desconocido,
			_salir_a_medias, _camara_lenta, _sin_presentacion, _puerta_en_pausa]:
		await parte.call()
	_terminar()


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


## Salir de la partida (el final, el menú) con la presentación a medias la cierra: no se queda
## tapando la pantalla ni comiéndose la primera tecla, y la pelea ya no arranca después.
func _salir_a_medias() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = true
	m._horda.limpiar()
	J.orden_jefes = ["pez"]
	J.poner_ronda(1)
	m._empezar_jefe()
	await _esperar(3)
	_ok(m._cinematica.en_curso(), "en curso antes de salir")
	m._ir_al_menu()
	await _esperar(2)
	_ok(not m._cinematica.en_curso() and not m._cinematica.visible, "al ir al menú se cierra la presentación")
	_ok(not m._motor.activo and not m.en_combate, "y la pelea de ese jefe ya no arranca")
	m._menu.cerrar()


## La cámara lenta del juego no alarga la presentación: va con su propio reloj.
func _camara_lenta() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = true
	m._horda.limpiar()
	J.orden_jefes = ["pez"]
	J.poner_ronda(1)
	m._empezar_jefe()
	m._jugo.camara_lenta(10.0, 0.05)
	await _esperar(3)
	_ok(m._cinematica.en_curso() and Engine.time_scale < 0.5, "en curso, con el juego a cámara lenta")
	await _esperar(_tiempo_de(1.6))
	_ok(not m._cinematica.en_curso(), "y acaba a su hora igual")
	m._jugo.limpiar()


## Sin presentación (ajuste apagado), la pelea del jefe arranca en el mismo fotograma.
func _sin_presentacion() -> void:
	_empezar("tahur")
	await _esperar(2)
	J.cinematica_jefe = false
	m._horda.limpiar()
	J.orden_jefes = ["pez"]
	J.poner_ronda(1)
	m._empezar_jefe()
	_ok(m._motor.activo and m.en_combate, "sin presentación, las cartas disparan ya")
	J.cinematica_jefe = true


## Cruzar una puerta y pausar en el mismo instante: el cambio de sala no espera a ninguna
## animación (lo marca un temporizador que corre también en pausa).
func _puerta_en_pausa() -> void:
	_empezar("tahur")
	await _esperar(2)
	m._horda.limpiar()
	m._oleadas = []
	m._por_nacer.clear()
	await _esperar(2)
	var d: Vector2i = m._sala._vecinas.keys()[0]
	var antes: Vector2i = m.actual.pos
	m._sala.poner_puertas(true)
	m._cruzar_puerta(d)
	paused = true
	await _esperar(_tiempo_de(0.2))
	_ok(m.actual.pos == antes + d and not m._cambiando_sala, "con el juego en pausa también se entra en la sala")
	paused = false

