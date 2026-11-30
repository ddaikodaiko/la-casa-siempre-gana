extends SceneTree
## La regla propia de cada personaje: hace lo que dice, solo a quien la lleva y nada en los demás.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_personajes.gd

const MONEDA := 0  # Recogible.Clase
const CARTA := 2
const JEFE := 4  # GeneradorMazmorra.Tipo

var _fallos := 0
var J: Node
var m
var DB
var C


func _ok(c: bool, que: String) -> void:
	print("bien: " if c else "MAL: ", que)
	if not c:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _empezar(id: String, coop := "") -> void:
	if m._selector.visible:
		m._cerrar_selector()
	paused = false
	m._coop_cfg = {} if coop == "" else {"personaje2": coop, "entrada1": 0, "entrada2": 1}
	m.empezar_partida(id, 0)
	_ok(J.coop == (coop != ""), "empieza %s %s" % [id, coop])


func _hay(clase: int) -> Array:
	return m._recogibles.get_children().filter(func(r): return r.clase == clase and not r.is_queued_for_deletion())


func _vaciar_suelo() -> void:
	for r in m._recogibles.get_children():
		r.free()


func _correr() -> void:
	J = root.get_node("Juego")
	DB = load("res://scripts/cartas_db.gd")
	C = load("res://scripts/combo.gd")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	await _tahur()
	await _borracho()
	await _crupier()
	await _heredera()
	await _gorila()
	_ilusionista()
	await _guardado()
	print("FALLOS: ", _fallos)
	quit(1 if _fallos > 0 else 0)


func _tahur() -> void:
	_empezar("tahur")
	for _i in 9:
		J.anotar_baja(0)
	_ok(not J.mano_doble(0), "Tahúr: con nueve bajas, todavía no")
	J.anotar_baja(0)
	_ok(J.mano_doble(0), "Tahúr: a la décima, mano doble")
	var fila := ["bala", "propina", "abanico", "doble_nada"]
	var normal: float = C.resolver(fila).total
	var plan: Dictionary = C.resolver(fila, J.contexto_combo(false, 0))
	_ok(is_equal_approx(plan.total, normal * 2.0), "Tahúr: hace justo el doble (%s y %s)" % [normal, plan.total])
	var cuenta := 0.0
	for p in plan.pasos:
		cuenta = cuenta + p.valor if p.aporte == "suma" else cuenta * p.valor if p.aporte == "mult" else cuenta
	_ok(is_equal_approx(cuenta, plan.total), "Tahúr: la cuenta carta a carta sigue cuadrando")
	J.cartas = ["", "afilar", "", "", ""]
	m._motor._nuevo_ciclo()
	_ok(J.mano_doble(0), "Tahúr: una mano sin ataques no la gasta")
	J.cartas = ["bala", "", "", "", ""]
	m._motor._nuevo_ciclo()
	_ok(not J.mano_doble(0) and J.bajas_limpias == [0, 0], "Tahúr: jugarla la gasta y vuelve a contar")
	for _i in 7:
		J.anotar_baja(0)
	J.herir(1, 0)
	_ok(J.bajas_limpias[0] == 0, "Tahúr: un golpe lo pone a cero")
	_empezar("crupier")
	for _i in 30:
		J.anotar_baja(0)
	_ok(not J.mano_doble(0) and J.bajas_limpias == [0, 0], "los demás no cuentan bajas")
	_empezar("tahur", "tahur")
	for _i in 10:
		J.anotar_baja(1)
	_ok(J.mano_doble(1) and not J.mano_doble(0), "en pareja cada uno cuenta las suyas")
	J.herir(1, 0)
	_ok(J.mano_doble(1), "y el golpe del otro no te las quita")
	J.bajas_limpias = [0, 0]
	var e = m._horda.crear("ficha", Vector2(200, 160), 1.0)
	e.nacer_ya()
	m._horda.danar(e, 9999.0, Vector2.ZERO, Color.WHITE, 1)
	m._horda._retirar_muertos()
	_ok(J.bajas_limpias == [0, 1], "la baja es del último que le dio")
	await _esperar(1)


func _borracho() -> void:
	_empezar("borracho")
	J.oro = 3
	m._sangria_t = [0.0, 0.0]
	m._contar_sangria(1.9)
	_ok(J.oro == 3, "Borracho: antes de los dos segundos no bebe")
	m._contar_sangria(0.2)
	_ok(J.oro == 2, "Borracho: a los dos segundos, una moneda menos")
	_ok(not J.sediento(0), "Borracho: con monedas va a su ritmo")
	var rapido: float = m._motor._duracion_ciclo()
	for _i in 4:
		m._contar_sangria(2.1)
	_ok(J.oro == 0 and J.sediento(0), "Borracho: para en cero, nunca en negativo")
	_ok(is_equal_approx(m._motor._duracion_ciclo(), rapido * 1.1), "Borracho: sin monedas, cartas un 10 % más lentas")
	m.en_combate = false
	J.oro = 5
	m._sangria_t = [1.99, 0.0]
	await _esperar(20)
	_ok(J.oro == 5, "Borracho: fuera de la pelea no bebe")
	_vaciar_suelo()
	for _i in 400:
		m._soltar_moneda(Vector2(10, 10))
	await _esperar(1)
	var cuantas := _hay(MONEDA).size()
	_ok(cuantas > 540 and cuantas < 660, "Borracho: la mitad de las monedas caen dobles (%d de 400)" % cuantas)
	_vaciar_suelo()
	_empezar("tahur")
	J.oro = 5
	m._contar_sangria(50.0)
	_ok(J.oro == 5 and not J.sediento(0), "los demás no beben")
	J.oro = 0
	_ok(not J.sediento(0), "ni van más lentos sin monedas")


func _crupier() -> void:
	for jefe in load("res://scripts/personajes_db.gd").JEFES:
		_ok(DB.carta_de_jefe(jefe) != "" and DB.CARTAS[DB.carta_de_jefe(jefe)].jefe == jefe, "hay carta de " + jefe)
	for pj in ["crupier", "tahur"]:
		_empezar(pj)
		J.orden_jefes = ["poker", "pez", "dados", "bingo", "dueno"]
		_vaciar_suelo()
		m._robar_al_jefe(true)
		await _esperar(1)
		var cartas := _hay(CARTA)
		if pj == "tahur":
			_ok(cartas.is_empty(), "los demás no roban nada")
			continue
		_ok(cartas.size() == 1 and cartas[0].datos.fija == "jefe_poker", "Crupier: el jefe deja su carta")
		_vaciar_suelo()
		m._robar_al_jefe()
		await _esperar(1)
		cartas = _hay(CARTA)
		_ok(cartas.size() == 1, "Crupier: si se va sin cogerla, al volver sigue ahí")
		m.recogido(cartas[0])
		_ok(m._selector.visible and m._selector.get("_ids") == ["jefe_poker"], "Crupier: se ofrece esa y solo esa")
		m._al_elegir_carta("jefe_poker")
		_ok(J.cartas.has("jefe_poker"), "Crupier: va a su fila")
		_vaciar_suelo()
		m._robar_al_jefe()
		await _esperar(1)
		_ok(_hay(CARTA).is_empty(), "Crupier: ya cogida, no sale otra")
	_empezar("crupier", "crupier")
	J.orden_jefes = ["bingo", "pez", "dados", "poker", "dueno"]
	_vaciar_suelo()
	m._robar_al_jefe(true)
	await _esperar(1)
	_ok(_hay(CARTA).map(func(r): return int(r.datos.dueno)) == [0, 1], "en pareja, dos Crupieres roban una cada una")
	_empezar("tahur", "crupier")
	_vaciar_suelo()
	m._robar_al_jefe(true)
	await _esperar(1)
	_ok(_hay(CARTA).map(func(r): return int(r.datos.dueno)) == [1], "y si solo lo es una, solo la suya")
	_vaciar_suelo()
	# Fuera de la Crupier no existen.
	_empezar("tahur")
	var P = load("res://scripts/progreso.gd")
	var antes: Array = P.cartas_extra
	P.cartas_extra = DB.baraja()
	var fuera := true
	for _i in 300:
		for id in J.robar_cartas(5, 3.0):
			fuera = fuera and not DB.es_de_jefe(id)
	_ok(fuera, "con todo desbloqueado, ninguna sale en la baraja")
	_ok(P.cartas_libres() == DB.baraja().size(), "ni cuentan para completar la colección")
	P.cartas_extra = antes
	# Atacan como la carta a la que se parecen.
	for id in DB.CARTAS:
		if DB.es_de_jefe(id) and DB.CARTAS[id].tipo == DB.Tipo.ATAQUE:
			_ok(DB.CARTAS.has(DB.CARTAS[id].como) and C.resolver([id]).ataques[0].id == DB.CARTAS[id].como, "%s ataca como %s" % [id, DB.CARTAS[id].como])


func _heredera() -> void:
	_empezar("heredera")
	_ok(J.oro == 40 and J.precio_final(100) == 80, "Heredera: 40 monedas y un 20 % de descuento")
	_vaciar_suelo()
	for _i in 30:
		m._soltar_moneda(Vector2(10, 10))
	await _esperar(1)
	_ok(_hay(MONEDA).is_empty(), "Heredera: los enemigos no sueltan monedas")
	J.oro = 11
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.oro == 3 and J.vida == 4, "Heredera: paga 8")
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.oro == 0 and J.vida == 4, "Heredera: si no le llega, paga lo que le queda")
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.vida == 0, "Heredera: sin una moneda, el golpe es el último")
	_empezar("heredera", "tahur")
	_vaciar_suelo()
	for _i in 20:
		m._soltar_moneda(Vector2(10, 10))
	await _esperar(1)
	var suyas := _hay(MONEDA).filter(func(r): return int(r.datos.get("dueno", -1)) == 0).size()
	_ok(suyas == 0 and _hay(MONEDA).size() == 10, "en pareja el otro sigue cobrando lo suyo (%d)" % _hay(MONEDA).size())
	_vaciar_suelo()
	_empezar("tahur")
	J.oro = 0
	m.jugador._invulnerable_t = 0.0
	m.jugador.recibir_golpe(1)
	_ok(J.vida == 7, "los demás pierden lo de siempre")


func _gorila() -> void:
	var lejos := Vector2(320, 160) + Vector2(150, 0)
	for pj in ["guarda", "tahur"]:
		_empezar(pj)
		m._horda.limpiar()
		m.jugador.position = Vector2(320, 160)
		var cerca = m._horda.crear("portero", Vector2(320, 160) + Vector2(24, 2), 40.0)
		var fuera = m._horda.crear("portero", lejos, 40.0)
		for e in [cerca, fuera]:
			e._nacer = 0.0
		m._horda._rehacer_rejilla()
		var antes := [cerca.vida, fuera.vida]
		m.jugador._dar_porrazo()
		if pj == "guarda":
			_ok(cerca.vida < antes[0] and fuera.vida == antes[1], "Gorila: golpea a los de al lado y no a los de lejos")
			_ok(is_equal_approx(m.jugador._enfriamiento_tras_rodar(), m.jugador.VOLTERETA_ENFRIAMIENTO * 1.4), "Gorila: tarda un 40 % más en volver a rodar")
		else:
			_ok(cerca.vida == antes[0], "los demás caen sin hacer nada")
			_ok(is_equal_approx(m.jugador._enfriamiento_tras_rodar(), m.jugador.VOLTERETA_ENFRIAMIENTO), "y ruedan como siempre")
		m._horda.limpiar()
	# De verdad, rodando.
	_empezar("guarda")
	m._horda.limpiar()
	m.jugador.position = Vector2(200, 160)
	var golpes := [0]
	m.jugador.porrazo.connect(func(_p): golpes[0] += 1)
	m.jugador.pedir_voltereta()
	await _esperar(40)
	_ok(golpes[0] == 1, "Gorila: un porrazo por voltereta, al caer")


func _ilusionista() -> void:
	_empezar("mago")
	_ok(J.cartas.size() == 6 and J.cartas.has("comodin"), "Ilusionista: seis ranuras y su carta trampa")
	_ok(J.copias_max(0) == 3, "Ilusionista: le caben tres copias")
	J.cartas = ["bala", "bala", "", "", "", ""]
	_ok(not J.carta_al_tope("bala", -1, 0), "Ilusionista: con dos, aún cabe otra")
	J.cartas = ["bala", "bala", "bala", "", "", ""]
	_ok(J.carta_al_tope("bala", -1, 0), "Ilusionista: con tres, ya no")
	var ctx: Dictionary = J.contexto_combo(false, 0)
	_ok(C.resolver(["bala", "bala"], ctx).total == 10.0, "Ilusionista: la repetida pega igual")
	_ok(C.resolver(["bala", "bala", "pareja"], ctx).total == 10.0, "Ilusionista: pero no hace pareja")
	_ok(C.resolver(["bala", "bala", "pareja"]).total == 20.0, "a los demás sí")
	_ok(C.resolver(["bala", "comodin", "pareja"], ctx).total == 10.0, "Ilusionista: la copia del comodín tampoco")
	_empezar("tahur")
	_ok(J.copias_max(0) == 2 and not J.contexto_combo(false, 0).repetidas_mudas, "los demás, dos copias y con combos")


func _guardado() -> void:
	_empezar("mago")
	var datos: Dictionary = J.volcar()
	_empezar("tahur")
	J.restaurar(datos)
	_ok(J.copias_max(0) == 3 and J.bajas_limpias == [0, 0], "la regla se guarda con la partida")
	for clave in ["copia_extra", "repetidas_mudas", "racha_doble", "sangria"]:
		datos.stats.erase(clave)
	J.restaurar(datos)
	_ok(J.copias_max(0) == 2 and not J.sediento(0), "una partida de antes sigue como estaba")
	var PA = load("res://scripts/pareja.gd")
	_ok(PA.CAMPOS_JUEGO.has("bajas_limpias") and PA._vale_para_juego("bajas_limpias", [3, 0]) and not PA._vale_para_juego("bajas_limpias", [1]),
			"online viaja la cuenta, y una mal hecha no entra")
	await _esperar(1)
