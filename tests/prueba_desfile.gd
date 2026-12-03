extends "res://tests/base.gd"
## El desfile de jefes: cuándo aparece, el orden, el respiro, la puntuación, el récord y la pareja.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_desfile.gd

const CARTA := 2
const TRAMPILLA := 4
const OBJETO := 6
const BOTE := 9

var J: Node
var P
var m


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _hay(clase: int) -> Array:
	return m._recogibles.get_children().filter(func(r): return r.clase == clase and not r.is_queued_for_deletion())


func _respiro(dueno := -1) -> Array:
	return m._recogibles.get_children().filter(func(r): return int(r.datos.get("respiro", 0)) > 0 and int(r.datos.get("dueno", -1)) == dueno and not r.is_queued_for_deletion())


func _empezar(pj: String, coop := "") -> void:
	paused = false
	m._coop_cfg = {} if coop == "" else {"personaje2": coop, "entrada1": 0, "entrada2": 1}
	m.empezar_partida(pj, 0, false, false, true)


## Empieza y pasa la antesala: queda delante del primer jefe.
func _al_jefe(pj: String, coop := "") -> void:
	_empezar(pj, coop)
	await _esperar(2)
	m._bajar_piso()


## Mata al jefe de la sala, y a lo que saque mientras cae (los Dados, con dobles, sueltan dados
## pequeños), hasta que la sala se da por limpia. Mientras tanto nadie recibe golpes: las balas
## que quedan en el aire no deben decidir la prueba (algunas empiezan con un corazón).
func _matar_jefe() -> void:
	for j in m.jugadores:
		j.invulnerable = true
	for _i in 600:
		for e in m._horda.enemigos.duplicate():
			if is_instance_valid(e) and e.vida > 0.0:
				e.vida = 0.1
				e._nacer = 0.0
				m._horda.golpear(e, 9999.0, Vector2.ZERO) if m._horda.has_method("golpear") \
						else e.aplicar_golpe(9999.0, Vector2.ZERO)
		await physics_frame
		if not m.en_combate:
			break
	for j in m.jugadores:
		j.invulnerable = false


func _correr() -> void:
	J = root.get_node("Juego")
	P = load("res://scripts/progreso.gd")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m._menu.cerrar()
	for parte in [_desbloqueo, _partida, _jefes, _respiros, _puntos, _final, _guardado, _pareja, _red]:
		await parte.call()
	_terminar()


func _desbloqueo() -> void:
	var s = m._seleccion
	P.jefes_vencidos = ["pez", "poker"]
	s._modo = 0
	var modos := {}
	for _i in 8:
		s._cambiar_extremo()
		modos[s._modo] = true
	_ok(not modos.has(3), "sin vencer al Dueño, el desfile ni aparece")
	P.jefes_vencidos = ["pez", "dueno"]
	modos = {}
	for _i in 8:
		s._cambiar_extremo()
		modos[s._modo] = true
	_ok(modos.has(3), "tras vencer al Dueño, sale en los modos")
	s._modo = 3
	var dicho := []
	var oye := func(pj, mesa, extremo, imposible, desfile): dicho.assign([pj, mesa, extremo, imposible, desfile])
	s.elegido.disconnect(m._al_elegir_personaje)
	s.elegido.connect(oye)
	s._indice = 0
	s._empezar()
	s.elegido.disconnect(oye)
	s.elegido.connect(m._al_elegir_personaje)
	_ok(dicho.size() == 5 and dicho[4] and not dicho[2] and not dicho[3], "elegirlo no lleva ni extremo ni imposible")
	var antes: int = s._mesa
	s._cambiar_mesa(1)
	_ok(s._mesa == antes, "en el desfile no se elige mesa")
	s._modo = 0


func _partida() -> void:
	P.personajes_ganadores = ["tahur"]
	P.contrato_pj = {"tahur": ["jefes"]}
	J.mesa = 3
	paused = false
	m._coop_cfg = {}
	m.empezar_partida("tahur", 3, false, false, true)
	_ok(J.desfile and not J.extremo and not J.imposible and not J.infinito and not J.diario, "modo propio, sin mezclas")
	_ok(J.contrato.is_empty(), "sin Contrato de la Casa")
	_ok(J.mesa == 0, "siempre en la misma mesa")
	var distintos := {}
	for _k in 40:
		_empezar("tahur")
		var o: Array = J.orden_jefes
		var unicos := {}
		for jefe in o:
			unicos[jefe] = true
		if o.size() != 13 or unicos.size() != 13 or o[-1] != "dueno" or o.slice(0, 12).has("dueno"):
			_ok(false, "los trece, sin repetir y el Dueño al final: " + str(o))
			return
		distintos[o[0]] = true
	_ok(true, "los trece, sin repetir y el Dueño al final (40 veces)")
	_ok(distintos.size() > 4, "el orden cambia (primeros vistos: %d)" % distintos.size())
	await _esperar(2)
	_empezar("tahur")
	await _esperar(2)
	_ok(J.ronda == 0 and m.salas.size() == 1 and m.actual.tipo == 0 and not m.en_combate, "se empieza en la antesala, sin pelea")
	_ok(_respiro().size() == 3 and _hay(TRAMPILLA).size() == 1, "con una carta, dos objetos y la salida")
	m.recogido(_hay(OBJETO)[0])
	_ok(_hay(OBJETO).is_empty() and _hay(CARTA).size() == 1, "el objeto y la carta de la antesala son independientes")
	m.recogido(_hay(CARTA)[0])
	m._selector.cerrar()
	paused = false
	_ok(_respiro().is_empty(), "y la carta se lleva la suya")
	_ok(J.jefes_caidos(false) == 0 and J.puntos_desfile(false) == 0, "en la antesala no hay puntos")
	m._bajar_piso()
	_ok(J.ronda == 1 and m.salas.size() == 1 and m.actual.tipo == 4 and not m.actual.limpia, "y por la trampilla, el primer jefe")
	# Al continuar una partida guardada en la antesala, sigue ahí lo que se puede coger.
	_empezar("tahur")
	await _esperar(2)
	m.entrar_sala(m.actual.pos, Vector2i.ZERO)
	await _esperar(2)
	_ok(_respiro().size() == 3, "volver a entrar en la antesala no la deja vacía")
	P.contrato_pj = {}


func _jefes() -> void:
	_empezar("tahur")
	var pisos := []
	for r in 13:
		J.poner_ronda(r + 1)
		pisos.append(J.piso)
		if r == 6:
			_ok(J.jefe_del_piso() == J.orden_jefes[6], "el jefe es el de la ronda")
	_ok(pisos[0] == 1 and pisos[12] == 3 and pisos == pisos.duplicate() and range(12).all(func(k): return pisos[k] <= pisos[k + 1]), "el piso sube de 1 a 3 con la ronda: " + str(pisos))
	# La vida: x1,4 frente a una partida normal en el mismo piso.
	J.poner_ronda(1)
	J.orden_jefes[0] = "pez"
	m._horda.limpiar()
	m._empezar_jefe()
	var con: float = m._horda.enemigos.filter(func(e): return e.vida_max > 0)[-1].vida_max
	m._horda.limpiar()
	m._coop_cfg = {}
	m.empezar_partida("tahur", 0)
	_ok(not J.desfile and J.ronda == 1, "la partida normal no hereda el desfile")
	m._horda.limpiar()
	J.orden_jefes[0] = "pez"
	m._empezar_jefe()
	var sin_ello: float = m._horda.enemigos.filter(func(e): return e.vida_max > 0)[-1].vida_max
	_ok(is_equal_approx(con, sin_ello * 1.4), "los jefes tienen x1,4 de vida (%d frente a %d)" % [con, sin_ello])
	m._horda.limpiar()
	J.piso = 5
	m._bajar_piso()
	_ok(J.piso == 5 and m._pantalla.visible, "y en la normal, el piso 5 sigue siendo el último")
	m._pantalla.visible = false


func _respiros() -> void:
	await _al_jefe("tahur")
	await _esperar(2)
	J.vida = 1
	P.cartas_extra = []
	P.objetos_extra = []
	var vencidos: Array = P.jefes_vencidos.duplicate()
	await _matar_jefe()
	await _esperar(2)
	_ok(not m.en_combate, "el jefe cae y la sala queda limpia")
	_ok(J.vida == 5, "el respiro cura dos corazones y nada más (vida %d)" % J.vida)
	_ok(P.cartas_extra.is_empty() and P.objetos_extra.is_empty() and P.jefes_vencidos == vencidos, "el desfile no abre colección")
	_ok(_respiro().size() == 3 and _hay(CARTA).size() == 1 and _hay(OBJETO).size() == 2, "una carta y dos objetos para elegir")
	_ok(_hay(TRAMPILLA).size() == 1, "y la salida")
	_ok(_hay(BOTE).is_empty() and J.bote == 0, "sin Bote")
	var ids := _hay(OBJETO).map(func(r): return r.datos.id)
	_ok(ids[0] != ids[1], "los dos objetos son distintos")
	var todos: Array = m._recogibles.get_children().filter(func(r): return not r.is_queued_for_deletion())
	var cerca := false
	for a in todos:
		for b in todos:
			if a != b and a.clase != 0 and b.clase != 0 and a.position.distance_to(b.position) < a.RADIO[a.clase] + b.RADIO[b.clase]:
				cerca = true
	_ok(not cerca, "nada del suelo se pisa")
	var n: int = J.objetos.size()
	m.recogido(_hay(OBJETO)[0])
	_ok(J.objetos.size() == n + 1, "coger un objeto lo da")
	_ok(_respiro().is_empty(), "y retira lo demás")
	m._bajar_piso()
	await _esperar(2)
	_ok(J.ronda == 2 and m.en_combate and m.salas.size() == 1, "por la trampilla, al jefe siguiente")
	var segundo: String = J.jefe_del_piso()
	await _matar_jefe()
	await _esperar(2)
	_ok(not m.en_combate and _hay(CARTA).size() == 1, "ese también cae y deja su respiro (%s)" % segundo)
	if _hay(CARTA).is_empty():
		return
	m.recogido(_hay(CARTA)[0])
	_ok(m._selector.visible and m._selector.get("_ids").size() == 3, "la carta se elige de tres")
	_ok(_respiro().is_empty(), "y los objetos se van")
	m._selector.cerrar()
	paused = false
	# El último jefe ya no da respiro.
	J.poner_ronda(13)
	m._recogibles.get_children().map(func(r): r.free())
	m._crear_respiro()
	await _esperar(1)
	_ok(_respiro().is_empty() and _hay(TRAMPILLA).size() == 1, "tras el Dueño, solo la salida")


func _puntos() -> void:
	_empezar("tahur")
	J.ronda = 5
	J.golpes = 3
	_ok(J.puntos_desfile(false) == 4 * 1000 - 300, "cuatro jefes y tres golpes: 3700")
	J.golpes = 99
	_ok(J.puntos_desfile(false) == 0, "nunca baja de cero")
	J.ronda = 13
	J.golpes = 0
	J.tiempo_partida = 1200.0
	_ok(J.puntos_desfile(true) == 13000 + 5000 + 600 * 5, "ganar: 13 jefes, el premio y los segundos que sobran")
	J.tiempo_partida = 9999.0
	_ok(J.puntos_desfile(true) == 18000, "pasada la media hora no resta")
	P.desfile_pj = {}
	_ok(P.registrar_desfile("tahur", {"puntos": 500}) and P.desfile_record("tahur") == 500, "el primero es récord")
	_ok(not P.registrar_desfile("tahur", {"puntos": 400}) and P.desfile_record("tahur") == 500, "uno peor no lo pisa")
	_ok(P.desfile_record("mago") == 0, "el récord es de cada personaje")
	P.guardar()
	P.desfile_pj = {}
	P.cargar()
	_ok(P.desfile_record("tahur") == 500, "y se guarda")


func _final() -> void:
	for gano in [true, false]:
		_empezar("borracho")
		P.desfile_pj = {}
		var victorias: int = P.victorias
		var partidas: int = P.partidas
		var ganadores: Array = P.personajes_ganadores.duplicate()
		P.contadores["derrotas_seguidas"] = 2
		P.logros = []
		J.poner_ronda(13)
		J.golpes = 0
		J.mesas_volcadas = 0
		J.vida = 2
		m._guardar_punto()
		_ok(not load("res://scripts/guardado.gd").cargar().is_empty(), "había una partida guardada")
		if gano:
			m._bajar_piso()
		else:
			m._acabar(false)
		var t := "al ganar" if gano else "al perder"
		_ok(m._pantalla.visible, t + " sale el final")
		_ok(P.victorias == victorias and P.partidas == partidas and P.personajes_ganadores == ganadores, t + " no cuenta como partida normal")
		_ok(int(P.contadores["derrotas_seguidas"]) == 2, t + " no toca la racha de derrotas")
		_ok(not P.logros.has("sin_huellas") and not P.logros.has("ultimo_baile"), t + " no da logros de ganar la partida")
		_ok(P.desfile_record("borracho") > 0, t + " queda el récord")
		_ok(m._pantalla.opciones() == ["otra", "menu"], t + " se ofrece otra mano o el menú, no el infinito")
		_ok(load("res://scripts/guardado.gd").cargar().is_empty(), t + " no queda partida guardada")
		m._pantalla.visible = false
	_empezar("guarda")
	m._acabar(false)
	m._pantalla.visible = false
	m._otra_mano()
	_ok(J.desfile and J.ronda == 0 and J.personaje == "guarda", "OTRA MANO repite el desfile")


func _guardado() -> void:
	_empezar("tahur")
	J.poner_ronda(4)
	var d: Dictionary = J.volcar()
	var orden: Array = J.orden_jefes.duplicate()
	m._coop_cfg = {}
	m.empezar_partida("tahur", 0)
	J.restaurar(d)
	_ok(J.desfile and J.ronda == 4 and J.orden_jefes == orden and J.piso == 1, "se guarda por dónde ibas")
	d.erase("desfile")
	d.erase("ronda")
	J.restaurar(d)
	_ok(not J.desfile and J.ronda == 1, "una partida guardada de antes no es un desfile")


func _pareja() -> void:
	await _al_jefe("tahur", "borracho")
	await _esperar(2)
	_ok(J.coop and J.desfile, "en pareja también")
	J.vida = 1
	J.vida2 = 1
	await _matar_jefe()
	await _esperar(2)
	_ok(J.vida == 5 and J.vida2 == 5, "cura a los dos")
	_ok(_respiro(0).size() == 3 and _respiro(1).size() == 3, "cada uno su respiro")
	m.recogido(_respiro(0)[1], m.jugador2)
	_ok(_respiro(0).size() == 3, "lo del otro no se coge")
	var mio: Array = _respiro(1).filter(func(r): return r.clase == OBJETO)
	m.recogido(mio[0], m.jugador2)
	_ok(_respiro(1).is_empty() and _respiro(0).size() == 3, "el J2 coge lo suyo y lo del J1 sigue")
	m._pantalla.visible = false


func _red() -> void:
	var Pa = load("res://scripts/pareja.gd")
	_ok(Pa.CAMPOS_JUEGO.has("desfile") and Pa.CAMPOS_JUEGO.has("ronda"), "el invitado sabe que es un desfile y la ronda")
	_ok(Pa._vale_para_juego("ronda", 13) and Pa._vale_para_juego("ronda", 0) and not Pa._vale_para_juego("ronda", -1) and not Pa._vale_para_juego("ronda", 99), "una ronda imposible no entra")
