extends SceneTree
## Cooperativo: cada jugador con su fila de cartas, sus objetos, sus estadísticas, su oro y
## sus transformaciones (solo Juego, sin escena).
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_inventarios.gd

var _fallos := 0


func _ok(cond: bool, texto: String) -> void:
	print(("bien: " if cond else "MAL: ") + texto)
	if not cond:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _cerca(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001


func _correr() -> void:
	var J: Node = root.get_node("Juego")
	var OBJ = load("res://scripts/objetos_db.gd")
	var PJ = load("res://scripts/personajes_db.gd")

	# ---- en solitario todo cae en el J1
	J.nueva_partida(1, "tahur")
	_ok(not J.coop and J.jugadores_n() == 1, "en solitario hay un solo jugador")
	_ok(J.cartas2.is_empty() and J.objetos2.is_empty() and J.transformaciones2.is_empty() and J.oro2 == 0, "en solitario lo del J2 está vacío")
	_ok(J.cartas_de(1) == J.cartas and J.objetos_de(1) == J.objetos and J.transformaciones_de(1) == J.transformaciones, "en solitario cartas_de(1), objetos_de(1) y transformaciones_de(1) son las del J1")
	_ok(J.stats_de(1) == J.stats and _cerca(J.stat("crit", 1), J.stat("crit", 0)), "en solitario stat(x, 1) es el del J1")
	var oro_antes: int = J.oro
	J.ganar_oro(5, 1)
	_ok(J.oro == oro_antes + 5 and J.oro2 == 0, "en solitario ganar_oro(5, 1) cae en el J1")
	J.dar_objeto("zapatos", 1)
	_ok(J.objetos.has("zapatos") and J.objetos2.is_empty() and _cerca(J.stat("velocidad", 1), 0.2), "en solitario dar_objeto(..., 1) cae en el J1")
	_ok(J.sufijo(1) == "" and J.clave("tirada", 1) == "tirada", "en solitario sufijo() y clave() no añaden nada")

	# ---- al activar el cooperativo el J2 recibe su kit
	J.nueva_partida(1, "tahur")
	var kit_j1: Array = J.cartas.duplicate()
	J.activar_coop("crupier")
	var crupier: Dictionary = PJ.PERSONAJES["crupier"]
	_ok(J.coop and J.jugadores_n() == 2, "con el cooperativo hay dos jugadores")
	_ok(J.cartas2.slice(0, crupier.cartas.size()) == crupier.cartas, "el J2 empieza con las cartas de su personaje")
	_ok(J.cartas2.size() == kit_j1.size(), "el J2 empieza con las mismas ranuras que el J1")
	_ok(J.cartas == kit_j1 and J.cartas2 != J.cartas, "las filas son distintas y la del J1 no cambia")
	_ok(J.oro2 == int(crupier.oro) and J.oro == 0, "el J2 empieza con el oro de su personaje")
	_ok(_cerca(J.stat("descuento", 1), 0.25) and _cerca(J.stat("descuento", 0), 0.0), "el efecto del personaje del J2 es solo suyo")
	_ok(_cerca(J.stat("crit", 0), 0.1) and _cerca(J.stat("crit", 1), 0.0), "el efecto del personaje del J1 es solo suyo")
	_ok(J.objetos2.is_empty() and J.transformaciones2.is_empty() and J.objetos.is_empty(), "nadie empieza con objetos ni transformaciones")
	_ok(J.sufijo(0) == "" and J.sufijo(1) == "#1" and J.clave("cofre_abierto", 1) == "cofre_abierto1" and J.clave("cofre_abierto", 0) == "cofre_abierto", "sufijo() y clave() distinguen al J2")

	# ---- el oro es de cada uno y el total, del equipo
	var total0: int = J.oro_total
	var o2: int = J.oro2
	J.ganar_oro(10, 0)
	J.ganar_oro(7, 1)
	_ok(J.oro == 10 and J.oro2 == o2 + 7, "el oro de cada uno es suyo")
	_ok(J.oro_total == total0 + 17, "oro_total cuenta lo que gana el equipo")
	_ok(not J.gastar_oro(500, 1) and J.oro2 == o2 + 7, "no se puede gastar más oro del propio")
	_ok(J.gastar_oro(3, 0) and J.oro == 7 and J.oro2 == o2 + 7, "gastar oro solo resta al que gasta")

	# ---- los objetos van a su dueño
	var vm1: int = J.vida_max
	var vm2: int = J.vida_max2
	var v2: int = J.vida2
	var ran1: int = J.cartas.size()
	var ran2: int = J.cartas2.size()
	var oro2_pre: int = J.oro2
	J.dar_objeto("zapatos", 1)
	_ok(J.objetos2 == ["zapatos"] and J.objetos.is_empty(), "el objeto se guarda en el inventario del J2")
	_ok(_cerca(J.stat("velocidad", 1), 0.2) and _cerca(J.stat("velocidad", 0), 0.0), "zapatos: la velocidad es solo del J2")
	J.dar_objeto("herradura", 1)
	_ok(J.vida_max2 == vm2 + 2 and J.vida2 == v2 + 2 and J.vida_max == vm1, "herradura: los corazones son solo del J2")
	J.dar_objeto("ficha_vip", 1)
	_ok(J.cartas2.size() == ran2 + 1 and J.cartas.size() == ran1, "ficha_vip: la ranura de más es solo del J2")
	J.dar_objeto("fajo", 1)
	_ok(J.oro2 == oro2_pre + 30 and J.oro == 7, "fajo: las monedas son solo del J2")
	_ok(J.tiene_objeto("zapatos", 1) and not J.tiene_objeto("zapatos", 0), "tiene_objeto distingue por jugador")

	# ---- stat_equipo suma a los dos
	J.dar_objeto("gafas", 0)
	_ok(_cerca(J.stat_equipo("bala_lenta"), 0.25), "stat_equipo: con solo las gafas del J1, 0.25")
	J.dar_objeto("chapa", 1)
	_ok(_cerca(J.stat_equipo("bala_lenta"), 0.4), "stat_equipo: gafas del J1 y chapa del J2 suman 0.4")
	_ok(_cerca(J.stat("bala_lenta", 0), 0.25) and _cerca(J.stat("bala_lenta", 1), 0.15), "cada uno guarda solo lo suyo")

	# ---- transformación del J2
	J.dar_objeto("traje", 1)
	J.dar_objeto("puro", 1)
	_ok(J.transformaciones2.is_empty(), "con dos piezas todavía no hay transformación")
	J.dar_objeto("whisky", 1)
	_ok(J.transformaciones2.has("mafioso") and not J.transformaciones.has("mafioso"), "El Mafioso se queda en transformaciones2")
	_ok(J.dueno_transformacion("mafioso") == 1, "dueno_transformacion dice que es del J2")
	_ok(_cerca(J.stat("dano_global", 1), 2.0) and _cerca(J.stat("dano_global", 0), 0.0), "el daño de la transformación es solo del J2")
	_ok(J.transformaciones_de(1) == J.transformaciones2 and J.transformaciones_de(0) == J.transformaciones, "transformaciones_de por jugador")
	_ok(_cerca(J.stat_equipo("ciclo"), J.stat("ciclo", 0) + J.stat("ciclo", 1)), "stat_equipo suma también lo de las transformaciones")

	# ---- robar_objeto nunca da algo que ya lleva alguno de los dos
	var llevados: Array = J.objetos_equipo()
	_ok(llevados.has("gafas") and llevados.has("zapatos") and J.objetos_equipo().size() == J.objetos.size() + J.objetos2.size(), "objetos_equipo junta los dos inventarios")
	var repetido := 0
	var vacio := 0
	var rng := RandomNumberGenerator.new()
	for semilla in 200:
		rng.seed = semilla
		var id: String = J.robar_objeto([], rng)
		if id == "":
			vacio += 1
		elif J.objetos.has(id) or J.objetos2.has(id):
			repetido += 1
	_ok(repetido == 0, "robar_objeto no da nada de objetos ni de objetos2 (200 semillas)")
	_ok(vacio < 200, "robar_objeto sí da objetos nuevos")

	# ---- cartas: cada operación solo toca su fila
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	var f1: Array = J.cartas.duplicate()
	var f2: Array = J.cartas2.duplicate()
	var hueco2: int = f2.find("")
	_ok(J.hay_hueco(0) and J.hay_hueco(1), "las dos filas empiezan con hueco")
	_ok(J.anadir_carta("rayo", 1), "anadir_carta al J2")
	_ok(J.cartas2[hueco2] == "rayo" and J.cartas == f1, "anadir_carta(id, 1) solo toca la fila del J2")
	_ok(J.anadir_carta("molotov", 0) and J.cartas2[hueco2] == "rayo" and J.cartas.has("molotov"), "anadir_carta(id, 0) solo toca la fila del J1")
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	f1 = J.cartas.duplicate()
	var copia2: Array = J.cartas2.duplicate()
	J.mover_carta(0, 1, 1)
	var esperada: Array = copia2.duplicate()
	var movida = esperada[0]
	esperada.remove_at(0)
	esperada.insert(1, movida)
	_ok(J.cartas2 == esperada and J.cartas == f1, "mover_carta(o, d, 1) solo mueve la fila del J2")
	_ok(J.fila_con_movimiento(1, 0, 1) == copia2 and J.cartas2 == esperada, "fila_con_movimiento no toca la fila")
	J.sustituir_carta(0, "rayo", 1)
	_ok(J.cartas2[0] == "rayo" and J.cartas == f1, "sustituir_carta(r, id, 1) solo toca la fila del J2")
	# carta_al_tope por fila: dos copias en el J1 no cuentan para el J2
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	J.anadir_carta("bala", 0)
	_ok(J.copias("bala", -1, 0) == 2 and J.copias("bala", -1, 1) == 0, "copias cuenta por fila")
	_ok(J.carta_al_tope("bala", -1, 0) and not J.carta_al_tope("bala", -1, 1), "carta_al_tope es por fila")
	J.anadir_carta("bala", 1)
	J.anadir_carta("bala", 1)
	_ok(J.carta_al_tope("bala", -1, 1), "al llegar al tope en la fila del J2, también ahí")
	# dejaria_sin_ataques mira la fila del jugador
	J.cartas2 = ["bala", "propina", ""]
	J.cartas = ["bala", "abanico", ""]
	_ok(J.dejaria_sin_ataques(0, "propina", 1) and not J.dejaria_sin_ataques(0, "propina", 0), "dejaria_sin_ataques mira la fila indicada")

	# ---- robar_cartas respeta el tope de la fila del jugador
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	rng.seed = 7
	var muestra: Array = J.robar_cartas(30, 0.0, rng, 1)
	_ok(not muestra.is_empty(), "robar_cartas saca cartas")
	var objetivo := ""
	for id in muestra:
		if not J.cartas2.has(id) and not J.cartas.has(id):
			objetivo = id
			break
	if objetivo == "":
		objetivo = muestra[0]
	J.cartas2 = [objetivo, objetivo, "", ""]
	J.cartas = ["bala", "abanico", "", ""]
	var colada2 := 0
	var falta1 := true
	for semilla in 100:
		rng.seed = semilla
		if J.robar_cartas(30, 0.0, rng, 1).has(objetivo):
			colada2 += 1
		rng.seed = semilla
		if J.robar_cartas(30, 0.0, rng, 0).has(objetivo):
			falta1 = false
	_ok(colada2 == 0, "robar_cartas(..., 1) no saca lo que la fila del J2 ya tiene al tope")
	_ok(not falta1, "robar_cartas(..., 0) sí lo saca: el tope es de la fila del J2")

	# ---- contexto del combo por jugador
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	J.oro = 11
	J.oro2 = 22
	J.herir(1, 1)
	var c0: Dictionary = J.contexto_combo(false, 0)
	var c1: Dictionary = J.contexto_combo(false, 1)
	_ok(c0.monedas == 11 and c1.monedas == 22, "contexto_combo: monedas del dueño")
	_ok(c0.vida == J.vida and c1.vida == J.vida2 and J.vida2 == J.vida_max2 - 1, "contexto_combo: vida del dueño")
	J.dar_objeto("traje", 1)
	J.dar_objeto("puro", 1)
	J.dar_objeto("whisky", 1)
	_ok(_cerca(J.contexto_combo(false, 1).dano_global, 2.0) and _cerca(J.contexto_combo(false, 0).dano_global, 0.0), "contexto_combo: el daño global es del dueño")
	_ok(J.contexto_combo(false, 1).racha == J.contexto_combo(false, 0).racha, "contexto_combo: la racha es del equipo")

	# ---- el titular manda en lo que no dice de quién es
	J.titular = 1
	_ok(J.oro_de() == 22 and J.cartas_de() == J.cartas2 and J.objetos_de() == J.objetos2, "con titular=1, oro_de() y cartas_de() son del J2")
	J.ganar_oro(1)
	_ok(J.oro2 == 23 and J.oro == 11, "con titular=1, ganar_oro(1) va al J2")
	_ok(J.contexto_combo().monedas == 23, "con titular=1, contexto_combo() usa al J2")
	J.titular = 0
	J.ganar_oro(1)
	_ok(J.oro == 12 and J.oro2 == 23, "con titular=0, ganar_oro(1) vuelve al J1")

	# ---- precio con el descuento de cada uno
	var p0: int = J.precio_final(100, 0)
	var p1: int = J.precio_final(100, 1)
	_ok(p1 == roundi(p0 * 0.75), "precio_final(100, 1) lleva el descuento del J2 (%d con el J1, %d con el J2)" % [p0, p1])
	J.titular = 1
	_ok(J.precio_final(100) == p1, "precio_final sin jugador usa al titular")
	J.titular = 0

	# ---- préstamo y cobro con deudor
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	J.titular = 1
	J.oro = 500
	J.oro2 = 0
	J.pedir_prestamo()
	_ok(J.deuda == 60 and J.deudor == 1 and J.oro2 == 40 and J.oro == 500, "el préstamo del J2 es suyo: deudor y 40 monedas para él")
	var max1: int = J.vida_max
	var max2: int = J.vida_max2
	var txt: String = J.cobrar_deuda()
	_ok(J.deuda == 0 and J.oro == 500, "el J1 no paga la deuda del J2 aunque tenga oro")
	_ok(J.vida_max == max1 - 1 and J.vida_max2 == max2 - 1 and txt != "", "si el deudor no llega, medio corazón a cada uno")
	J.oro2 = 100
	J.pedir_prestamo()
	J.oro2 = 100
	txt = J.cobrar_deuda()
	_ok(J.deuda == 0 and J.oro2 == 40 and J.oro == 500, "el deudor paga con su oro")
	J.titular = 0
	J.oro = 0
	J.oro2 = 500
	J.pedir_prestamo()
	_ok(J.deudor == 0 and J.oro == 40, "el préstamo del J1 lo apunta al J1")
	J.cobrar_deuda()
	_ok(J.oro2 == 500 and J.vida_max2 == max2 - 2, "el J2 no paga la deuda del J1")

	# ---- volcar y restaurar: ida y vuelta
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	J.dar_objeto("zapatos", 1)
	J.dar_objeto("gafas", 0)
	J.dar_objeto("ficha_vip", 1)
	J.oro = 13
	J.oro2 = 77
	J.anadir_carta("rayo", 1)
	J.deudor = 1
	var esperadas := {"cartas": J.cartas.duplicate(), "cartas2": J.cartas2.duplicate(), "objetos": J.objetos.duplicate(),
		"objetos2": J.objetos2.duplicate(), "oro": 13, "oro2": 77, "deudor": 1, "vel2": J.stat("velocidad", 1)}
	var datos: Dictionary = J.volcar().duplicate(true)
	_ok(datos.has("cartas2") and datos.has("objetos2") and datos.has("stats2") and datos.has("oro2") and datos.has("transformaciones2") and datos.has("deudor"), "volcar guarda los campos del J2")
	J.cartas2 = []
	J.objetos2 = []
	J.stats2 = J.STATS_BASE.duplicate()
	J.oro2 = 0
	J.deudor = 0
	J.restaurar(datos)
	_ok(J.coop and J.cartas == esperadas.cartas and J.cartas2 == esperadas.cartas2, "restaurar devuelve las dos filas")
	_ok(J.objetos == esperadas.objetos and J.objetos2 == esperadas.objetos2, "restaurar devuelve los dos inventarios")
	_ok(J.oro == 13 and J.oro2 == 77 and J.deudor == 1, "restaurar devuelve el oro de cada uno y el deudor")
	_ok(_cerca(J.stat("velocidad", 1), esperadas.vel2) and _cerca(J.stat("velocidad", 0), 0.0), "restaurar devuelve las estadísticas del J2")

	# ---- una partida cooperativa de antes de los inventarios propios
	var vieja: Dictionary = datos.duplicate(true)
	for campo in ["cartas2", "objetos2", "stats2", "oro2", "transformaciones2", "deudor"]:
		vieja.erase(campo)
	J.restaurar(vieja)
	_ok(J.coop and J.personaje2 == "crupier", "una partida vieja sigue siendo cooperativa")
	_ok(J.cartas2.slice(0, crupier.cartas.size()) == crupier.cartas and J.oro2 == int(crupier.oro), "una partida vieja da al J2 el kit de su personaje")
	_ok(J.objetos2.is_empty() and J.transformaciones2.is_empty(), "una partida vieja deja al J2 sin objetos")
	# y una solitaria no se vuelve cooperativa
	J.nueva_partida(1, "tahur")
	var solitaria: Dictionary = J.volcar().duplicate(true)
	J.activar_coop("crupier")
	J.restaurar(solitaria)
	_ok(not J.coop and J.cartas2.is_empty() and J.oro2 == 0 and J.objetos2.is_empty(), "restaurar una partida en solitario vacía lo del J2")

	# ---- quitar_coop borra lo del J2 y deja lo del J1
	J.nueva_partida(1, "tahur")
	J.activar_coop("crupier")
	J.dar_objeto("zapatos", 1)
	J.dar_objeto("gafas", 0)
	J.ganar_oro(9, 0)
	J.ganar_oro(9, 1)
	J.quitar_coop()
	_ok(not J.coop and J.cartas2.is_empty() and J.objetos2.is_empty() and J.transformaciones2.is_empty() and J.oro2 == 0, "quitar_coop borra el inventario del J2")
	_ok(_cerca(J.stat("velocidad", 1), J.stat("velocidad", 0)) and J.deudor == 0, "quitar_coop deja las estadísticas del J2 a cero")
	_ok(J.objetos == ["gafas"] and J.oro == 9 and not J.cartas.is_empty(), "quitar_coop deja al J1 con lo suyo")

	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
