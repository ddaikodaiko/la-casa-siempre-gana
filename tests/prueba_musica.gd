extends "res://tests/base.gd"
## La música (punto 21): todas las pistas cargan, cada capa de intensidad dura lo mismo que su
## pista (si no, se desfasan), "piso" y "jefe" cambian de pista con el piso (y con la ronda en el
## desfile), al bajar de piso suena la del piso nuevo y al invitado online le llega la concreta.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_musica.gd

var J: Node
var m


func _esperar(n: int) -> void:
	for _i in n:
		await process_frame


func _correr() -> void:
	J = root.get_node("Juego")
	load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await _esperar(2)
	_pistas()
	_reparto()
	await _partida()
	_red()
	_terminar()


func _pistas() -> void:
	var s = m._sonido
	var faltan: Array = s.MUSICAS.filter(func(n): return s._musicas.get(n) == null)
	_ok(faltan.is_empty(), "las %d pistas cargan %s" % [s.MUSICAS.size(), faltan])
	var mal: Array = []
	for n in s.TEMPO:
		if not s._capas.has(n) or absf(s._capas[n].get_length() - s._musicas[n].get_length()) > 0.01:
			mal.append(n)
	_ok(mal.is_empty(), "cada pista que se acelera tiene su capa, igual de larga %s" % [mal])
	var sueltas: Array = []
	for lista in s.VARIANTES.values():
		for n in lista:
			if not s.TEMPO.has(n):
				sueltas.append(n)
	_ok(sueltas.is_empty(), "y todas las variantes se aceleran como la de siempre %s" % [sueltas])


func _reparto() -> void:
	var s = m._sonido
	J.desfile = false
	var pisos: Array = []
	var jefes: Array = []
	for p in range(1, 7):
		J.piso = p
		pisos.append(s.pista("piso"))
		jefes.append(s.pista("jefe"))
	_ok(pisos == ["piso", "piso2", "piso3", "piso", "piso2", "piso3"], "cada piso, su pista: %s" % [pisos])
	_ok(jefes == ["jefe", "jefe2", "jefe", "jefe2", "jefe", "jefe2"], "y los jefes se turnan: %s" % [jefes])
	_ok(s.pista("menu") == "menu" and s.pista("victoria") == "victoria" and s.pista("") == "",
			"el menú y la victoria no cambian")
	J.desfile = true
	var rondas: Array = []
	for r in range(1, 5):
		J.ronda = r
		rondas.append(s.pista("jefe"))
	J.desfile = false
	J.piso = 1
	_ok(rondas == ["jefe2", "jefe", "jefe2", "jefe"], "en el desfile cambia con cada jefe: %s" % [rondas])


func _partida() -> void:
	var s = m._sonido
	m.empezar_partida("tahur", 0)
	await _esperar(5)
	_ok(J.piso == 1 and s._musica_actual == "piso", "el piso 1 suena con la de siempre (%s)" % s._musica_actual)
	m._bajar_piso()
	await _esperar(5)
	_ok(J.piso == 2 and s._musica_actual == "piso2" and s._capa.stream == s._capas["piso2"],
			"al bajar, la del piso 2 y su capa (%s)" % s._musica_actual)
	s.musica("piso")
	_ok(s._musica_actual == "piso2", "pedirla otra vez en el mismo piso no la cambia")
	m._bajar_piso()
	await _esperar(5)
	_ok(s._musica_actual == "piso3", "y en el 3, la tercera (%s)" % s._musica_actual)


func _red() -> void:
	var Red: GDScript = load("res://scripts/red.gd")
	var antes := [Red.reenviando, Red.eco]
	Red.reenviando = true
	Red.eco = true
	Red.cola.clear()
	J.piso = 2
	m._sonido.musica("piso")
	var mandado: Array = Red.cola.filter(func(ev): return ev[0] == Red.MUSICA)
	Red.reenviando = antes[0]
	Red.eco = antes[1]
	Red.cola.clear()
	_ok(mandado.size() == 1 and mandado[0][1] == "piso2", "al invitado le llega la pista concreta: %s" % [mandado])
