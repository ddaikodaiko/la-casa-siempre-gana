extends "res://tests/base.gd"
## Lo que invita a echar otra: otra mano y siguiente desbloqueo, racha del reto y resultado para
## compartir, frases del Dueño (con la causa de la muerte), requisitos visibles, pistas de
## transformación, desglose del ciclo de cartas, pegatinas de mesa por personaje y Contrato de la Casa.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_enganche.gd
## Deja progreso.cfg y ajustes.cfg como estaban.

var J: Node
var m
var F  # FrasesDB, con load(): usa Juego y este script se compila antes que los autoloads
var _copia_progreso := ""
var _copia_ajustes := ""


func _leer(ruta: String) -> String:
	return FileAccess.get_file_as_string(ruta) if FileAccess.file_exists(ruta) else ""


func _escribir(ruta: String, texto: String) -> void:
	if texto == "":
		DirAccess.remove_absolute(ruta)
		return
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


func _tecla(codigo: Key) -> void:
	for pulsada in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = pulsada
		Input.parse_input_event(e)
		await process_frame


func _boton(boton: int) -> void:
	for pulsado in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = boton
		e.pressed = pulsado
		e.pressure = 1.0 if pulsado else 0.0
		Input.parse_input_event(e)
		await process_frame


func _correr() -> void:
	_copia_progreso = _leer("user://progreso.cfg")
	_copia_ajustes = _leer("user://ajustes.cfg")
	J = root.get_node("Juego")
	F = load("res://scripts/frases_db.gd")
	load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]  # sin tabla mundial
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	_progreso_limpio()
	# Al acabar una partida.
	comprobar_objetivo()
	await comprobar_otra_mano()
	comprobar_racha()
	comprobar_compartir()
	comprobar_frases()
	await comprobar_causa()
	comprobar_requisitos()
	await comprobar_pistas()
	# Cartas, mesas y Contrato, desde un progreso limpio otra vez.
	m._ir_al_menu()
	m._menu.cerrar()
	_progreso_limpio()
	_desglose()
	await _opcion_desglose()
	_migracion()
	_mesas_por_personaje()
	await _seleccion_mesas()
	_contrato_partida()
	_calor_y_premios()
	await _contrato_pantalla()
	# Todo como estaba.
	_escribir("user://progreso.cfg", _copia_progreso)
	_escribir("user://ajustes.cfg", _copia_ajustes)
	Progreso.cargar()
	J.cargar_ajustes()
	DirAccess.remove_absolute("user://partida.sav")
	_terminar()


func _progreso_limpio() -> void:
	Progreso.partidas = 0
	Progreso.victorias = 0
	Progreso.mesa_max = 0
	Progreso.jefes_vencidos = []
	Progreso.personajes = ["tahur"]
	Progreso.transformaciones = []
	Progreso.contadores = {}
	Progreso.vistos = {}
	Progreso.reto_racha = 0
	Progreso.reto_ultimo = ""


# ------------------------------------------------------------ 1. siguiente desbloqueo
func comprobar_objetivo() -> void:
	_progreso_limpio()
	var o := Progreso.siguiente_objetivo()
	_ok(String(o.get("texto", "")).begins_with(PersonajesDB.nombre("borracho").to_upper()) and int(o.meta) == 1,
		"de primeras, el siguiente es El Borracho (vence al Pez Rojo)")
	Progreso.contadores["enemigos"] = 800
	o = Progreso.siguiente_objetivo()
	_ok(int(o.actual) == 800 and int(o.meta) == 1000, "con 800 bajas manda el Gorila: 800/1000")
	Progreso.contadores["enemigos"] = 10
	Progreso.jefes_vencidos = ["pez", "ruleta"]
	Progreso.personajes = ["tahur", "borracho"]
	o = Progreso.siguiente_objetivo()
	_ok(int(o.actual) == 2 and int(o.meta) == 3, "luego La Crupier: 2/3 jefes")
	Progreso.personajes = PersonajesDB.PERSONAJES.keys()
	o = Progreso.siguiente_objetivo()
	_ok(String(o.texto).contains(Idioma.t("Mesa Roja").to_upper()), "con todos los personajes, la mesa siguiente")
	Progreso.mesa_max = PersonajesDB.MESAS.size() - 1
	_ok(Progreso.siguiente_objetivo().is_empty(), "con todo abierto no hay objetivo")
	_progreso_limpio()


# ------------------------------------------------------------ 1. otra mano
func comprobar_otra_mano() -> void:
	var p = m._pantalla
	m.empezar_partida("tahur", 0, true, false)
	await physics_frame
	p.mostrar_final(false)
	_ok(p.opciones() == ["otra", "menu"], "al perder: otra mano y salir")
	p.mostrar_final(true)
	_ok(p.opciones() == ["infinito", "otra", "menu"], "al ganar: infinito, otra mano y salir")
	J.diario = true
	_ok(p.opciones().is_empty(), "en el reto diario no se ofrece nada")
	J.diario = false
	p._t = p._fin
	_ok(p._hay_oferta() and p._caja_opcion(0).end.x < p._caja_opcion(1).position.x and p._caja_opcion(2).end.x <= 640.0,
		"tres botones en fila, dentro de la pantalla")
	# Con ratón: clic en OTRA MANO.
	J.piso = 3
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = p._caja_opcion(1).get_center()
	p._gui_input(clic)
	await physics_frame
	_ok(not p.visible and not paused and J.extremo and not J.imposible and J.piso == 1 and J.personaje == "tahur",
		"clic en OTRA MANO: otra partida en extremo con el mismo personaje")
	m.empezar_partida("tahur", 0, false, true)
	await physics_frame
	m._otra_mano()
	await physics_frame
	_ok(J.imposible and J.extremo, "otra mano respeta el imposible")


# ------------------------------------------------------------ 3. racha del reto
func comprobar_racha() -> void:
	_progreso_limpio()
	Progreso.registrar_reto("2026-03-01", 100)
	Progreso.registrar_reto("2026-03-02", 100)
	Progreso.registrar_reto("2026-03-03", 100)
	_ok(Progreso.reto_racha == 3, "tres días seguidos: racha 3")
	Progreso.registrar_reto("2026-03-03", 300)
	_ok(Progreso.reto_racha == 3, "el mismo día no suma")
	_ok(Progreso.racha_viva("2026-03-04") == 3, "al día siguiente sigue viva")
	_ok(Progreso.racha_viva("2026-03-06") == 0, "con un hueco ya no se enseña")
	Progreso.registrar_reto("2026-03-06", 100)
	_ok(Progreso.reto_racha == 1, "tras un hueco vuelve a 1, sin más castigo")
	Progreso.registrar_reto("2026-02-28", 100)
	Progreso.registrar_reto("2026-03-01", 100)
	_ok(Progreso.reto_racha == 2, "también cruzando de mes")
	Progreso.guardar()
	Progreso.reto_racha = 0
	Progreso.cargar()
	_ok(Progreso.reto_racha == 2 and Progreso.reto_ultimo == "2026-03-01", "la racha se guarda en progreso.cfg")


func comprobar_compartir() -> void:
	var reto = m._reto
	var hoy: String = J.fecha_hoy()
	var antes := Progreso.reto_ultimo
	Progreso.reto_fecha = hoy
	Progreso.reto_mejor = 23410
	Progreso.reto_detalle = {"fecha": hoy, "puntos": 23410, "piso": 4, "gano": false, "tiempo": 600, "bajas": 1, "monedas": 1, "golpes": 1}
	Progreso.reto_ultimo = hoy
	Progreso.reto_racha = 3
	Idioma.actual = "es"
	reto.abrir()
	_ok(reto.puede_copiar(), "con el reto de hoy hecho se puede copiar")
	reto.tocar(reto.CAJA_COPIAR.get_center())
	var t: String = reto._copiado
	_ok(t.contains("23.410 pts") and t.contains("piso 4/5") and t.contains("racha: 3 días") and t.contains(hoy)
			and t.contains("https://hellboy1240.itch.io/la-casa-siempre-gana"), "el texto para compartir: " + t.replace("\n", " | "))
	Idioma.actual = "en"
	reto._copiado = ""
	reto.tecla(KEY_C)
	_ok(reto._copiado.contains("23,410 pts") and reto._copiado.contains("streak: 3 days"), "en inglés, y también con la tecla C")
	Idioma.actual = "es"
	Progreso.reto_detalle = {}
	_ok(not reto.puede_copiar(), "sin reto de hoy no hay nada que copiar")
	reto.visible = false
	Progreso.reto_ultimo = antes


# ------------------------------------------------------------ 5. el Dueño
func comprobar_frases() -> void:
	var fuente: Font = load("res://assets/fuente/pixel.fnt")
	var ids: Array = F.FRASES.keys()
	_ok(ids.size() >= 40, "hay %d frases" % ids.size())
	var mal := []
	for id in ids:
		var es: String = F.FRASES[id].texto
		if not Idioma.EN.has(es):
			mal.append(id)
			continue
		for texto in [es, Idioma.EN[es]]:
			for i in texto.length():
				if not fuente.has_char(texto.unicode_at(i)):
					mal.append(id)
			if fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > 560.0:
				mal.append(id + " (larga)")
	_ok(mal.is_empty(), "todas traducidas, con letras de la fuente y en una línea (%s)" % [mal])
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var base := {"gano": false, "piso": 3, "modo": "normal", "racha": 0, "causa": {}}
	var ctx := base.duplicate()
	ctx.causa = {"tipo": "jefe", "id": "ruleta"}
	_ok(F.elegir(ctx, [], r) == "jefe_ruleta", "si te mata la Ruleta, habla de la Ruleta")
	ctx.causa = {"tipo": "enemigo", "id": "ficha", "rango": 2}
	_ok(F.elegir(ctx, [], r) in ["elite", "elite_2"], "un élite pesa más que el tipo de enemigo")
	_ok(F.elegir(ctx, ["elite", "elite_2"], r) == "ficha", "las vistas pasan detrás: luego, la de la ficha")
	ctx.causa = {"tipo": "enemigo", "id": "dado", "rango": 0, "apuestas": true}
	_ok(F.elegir(ctx, [], r).begins_with("apuestas"), "morir en la sala de apuestas")
	ctx = base.duplicate()
	ctx.piso = 1
	_ok(F.elegir(ctx, [], r).begins_with("piso_1"), "caer en el piso 1")
	ctx.racha = 7
	_ok(F.elegir(ctx, [], r) == "racha_6", "una racha larga de derrotas")
	ctx = base.duplicate()
	ctx.gano = true
	var todas_gano := true
	for _i in 20:
		if not F.FRASES[F.elegir(ctx, [], r)].si.get("gano", false):
			todas_gano = false
	_ok(todas_gano, "al ganar solo salen frases de victoria")
	ctx.modo = "extremo"
	_ok(F.elegir(ctx, [], r) == "gano_extremo", "ganar en extremo tiene la suya")
	ctx = base.duplicate()
	ctx.modo = "infinito"
	ctx.piso = 1
	_ok(F.elegir(ctx, [], r) == "modo_infinito", "en el infinito no se habla del piso 1")
	var vistas := []
	for _i in 6:
		vistas.append(F.elegir(base, vistas, r))
	_ok(vistas.size() == 6 and _sin_repetir(vistas), "las generales rotan sin repetirse")


func _sin_repetir(lista: Array) -> bool:
	var vistos := {}
	for x in lista:
		if vistos.has(x):
			return false
		vistos[x] = true
	return true


func comprobar_causa() -> void:
	_progreso_limpio()
	m.empezar_partida("tahur", 0)
	await physics_frame
	J.vida = 1
	J.extremo = false
	var e = m._horda.crear("dado_bomba", m.jugador.position)
	e.hacer_rango(2, ["veloz", "blindado"])
	m.jugador._invulnerable_t = 0.0
	for _i in 30:
		await physics_frame
		if m._pantalla.visible:
			break
	_ok(m._pantalla.visible, "un enemigo te toca y mueres")
	_ok(J.ultima_causa.get("tipo") == "enemigo" and J.ultima_causa.get("id") == "dado_bomba" and int(J.ultima_causa.get("rango")) == 2,
		"queda apuntado quién fue: %s" % [J.ultima_causa])
	_ok(m._pantalla.frase() in ["elite", "elite_2"] and Progreso.visto("frases", m._pantalla.frase()),
		"el Dueño comenta el élite, y la frase queda vista")
	_ok(int(Progreso.contadores.get("derrotas_seguidas", 0)) == 1, "cuenta una derrota seguida")
	# Una bala de un jefe se apunta al jefe.
	m._pantalla.visible = false
	m.empezar_partida("tahur", 0)
	await physics_frame
	var jefe = load("res://scripts/jefe.gd").crear("bingo")
	jefe.position = Vector2(500, 200)
	m._horda.anadir_jefe(jefe)
	jefe.preparar(1.0)
	await physics_frame
	var causa: Dictionary = m._ataques.causa_en(Vector2(100, 100))
	_ok(causa.get("tipo") == "jefe" and causa.get("id") == "bingo", "con jefe en la sala, sus balas son suyas")
	m._horda.limpiar()
	m._ataques.limpiar()
	_ok(m._ataques.causa_en(Vector2(100, 100)).get("tipo") == "bala", "sin nadie cerca, una bala sin dueño")


# ------------------------------------------------------------ 6. requisitos visibles
func comprobar_requisitos() -> void:
	_progreso_limpio()
	Progreso.contadores["enemigos"] = 734
	_ok(Progreso.progreso_personaje("guarda") == Vector2i(734, 1000), "el Gorila: 734/1000")
	Progreso.jefes_vencidos = ["pez"]
	_ok(Progreso.progreso_personaje("crupier") == Vector2i(1, 3) and Progreso.progreso_personaje("borracho") == Vector2i(1, 1),
		"la Crupier 1/3 y el Borracho 1/1")
	m._seleccion.abrir()
	m._seleccion._indice = PersonajesDB.PERSONAJES.keys().find("guarda")
	m._seleccion.queue_redraw()
	m._seleccion.visible = false
	var col = m._coleccion
	col.abrir()
	var cerrada := ""
	for i in col._cartas.size():
		if not Progreso.carta_libre(col._cartas[i]):
			cerrada = col._cartas[i]
			col._mirar(col._caja_carta(i).get_center())
			break
	_ok(cerrada != "" and col._titulo_info.contains(Idioma.t(CartasDB.NOMBRE_RAREZA[CartasDB.CARTAS[cerrada].rareza]))
			and col._texto_info.contains(Idioma.t("LA ABRE UN JEFE: CADA JEFE QUE VENCES ABRE 3 CARTAS AL AZAR."))
			and col._texto_info.contains("%d/%d" % [Progreso.cartas_libres(), col._cartas.size()]),
		"una carta cerrada dice su rareza, cómo se abre y el recuento")
	col._cambiar_pagina(1)
	for i in col._objetos.size():
		if not Progreso.objeto_libre(col._objetos[i]):
			col._mirar(col._caja_objeto(i).get_center())
			break
	_ok(col._texto_info.contains(Idioma.t("LO ABRE UN JEFE: CADA JEFE QUE VENCES ABRE 2 OBJETOS AL AZAR.")), "un objeto cerrado, igual")
	col.visible = false


# ------------------------------------------------------------ 7. pistas de transformación
func comprobar_pistas() -> void:
	_progreso_limpio()
	_ok(ObjetosDB.a_un_paso(["traje", "puro"], []) == ["mafioso"], "traje y puro: a un paso del Mafioso")
	_ok(ObjetosDB.completa("whisky", ["traje", "puro"], []) == "mafioso", "el whisky lo completaría")
	_ok(ObjetosDB.completa("whisky", ["traje", "puro"], ["mafioso"]) == "", "si ya lo eres, no")
	m.empezar_partida("tahur", 0)
	await physics_frame
	var avisos := []
	var apuntar := func(id: String) -> void: avisos.append(id)
	J.a_un_paso.connect(apuntar)
	J.dar_objeto("traje")
	J.dar_objeto("puro")
	_ok(avisos.is_empty(), "la primera vez no se avisa: se descubre jugando")
	_ok(Progreso.visto("objetos", "traje"), "lo que coges queda como pieza vista")
	m.empezar_partida("tahur", 0)
	await physics_frame
	Progreso.transformaciones = ["mafioso"]
	J.dar_objeto("traje")
	J.dar_objeto("puro")
	_ok(avisos == ["mafioso"], "ya conocida: A UN PASO DE EL MAFIOSO")
	_ok(m._hud.aviso_actual() == "paso:mafioso", "y sale en la caja de avisos")
	_ok(m.objeto_completa("whisky") == "mafioso", "el whisky de la tienda brillaría")
	m._crear_objeto_suelo("whisky", Vector2(200, 200))
	await process_frame
	var con_brillo := false
	for r in m._recogibles.get_children():
		if r.datos.get("id", "") == "whisky":
			for h in r.get_children():
				if "centro" in h and "radio" in h:
					con_brillo = true
	_ok(con_brillo, "el objeto del tesoro lleva brillo")
	Progreso.transformaciones = []
	Progreso.partidas = 10
	m.empezar_partida("tahur", 0)
	await physics_frame
	avisos.clear()
	J.dar_objeto("trebol")
	J.dar_objeto("herradura")
	_ok(avisos == ["suertudo"], "con 10 partidas también se avisa de las no descubiertas")
	J.a_un_paso.disconnect(apuntar)
	# La colección: piezas vistas de una transformación sin descubrir.
	Progreso.partidas = 0
	var col = m._coleccion
	col.abrir()
	col._cambiar_pagina(1)
	var i: int = ObjetosDB.TRANSFORMACIONES.keys().find("mafioso")
	col._mirar(col._caja_transformacion(i).get_center())
	_ok(col._titulo_info == "???" and col._texto_info.contains(Idioma.t("PIEZAS VISTAS: %d/%d") % [3, 4])
			and col._texto_info.contains(ObjetosDB.nombre("traje").to_upper()) and not col._texto_info.contains(ObjetosDB.nombre("gafas").to_upper()),
		"sin descubrir: traje, puro y el whisky ofrecido; las gafas no (" + col._texto_info + ")")
	col.visible = false


# ---------------------------------------------------------------- 2. desglose del ciclo
func _ciclo(barra, fila: Array, record := false) -> Dictionary:
	var plan := Combo.resolver(fila)
	plan["record"] = record
	barra._al_empezar_ciclo(plan)
	for paso in plan.pasos:
		barra._al_ejecutar_paso(paso)
	return plan


func _desglose() -> void:
	var barra = m._barra
	J.desglose_ciclo = true
	barra._desde_desglose = 99.0
	barra._total_desglose = -1
	var antes: int = barra.desgloses
	_ciclo(barra, ["afilar", "bala", "doble_nada"])
	_ok(barra.desgloses == antes + 1, "un ciclo nuevo se desglosa")
	_ok(barra._aporte_texto[1] == "+8" and barra._aporte_texto[2] == "X2" and barra._aporte_t[0] == 0.0,
		"cada carta enseña su aporte: +8 y X2 (el modificador no suma nada)")
	_ok(barra._pop_t > 0.0 and not barra._pop_record, "el total da un salto al final, sin oro si no es récord")
	_ciclo(barra, ["afilar", "bala", "doble_nada"])
	_ok(barra.desgloses == antes + 1, "el mismo total enseguida no se vuelve a desglosar")
	barra._desde_desglose = 0.7
	_ciclo(barra, ["afilar", "bala", "doble_nada"])
	_ok(barra.desgloses == antes + 1, "ni a los 0,7 s si el total no cambia")
	_ciclo(barra, ["bala", "bala", "doble_nada"])
	_ok(barra.desgloses == antes + 2, "si el total cambia, sí (pasado el mínimo)")
	barra._desde_desglose = 0.1
	_ciclo(barra, ["bala", "bala", "bala", "doble_nada"])
	_ok(barra.desgloses == antes + 2, "pero no antes del mínimo")
	_ciclo(barra, ["bala", "bala", "bala", "doble_nada", "doble_nada"], true)
	_ok(barra.desgloses == antes + 3 and barra._pop_record, "un récord se desglosa siempre, en oro")
	barra._desde_desglose = 99.0
	J.desglose_ciclo = false
	_ciclo(barra, ["bala", "doble_nada", "doble_nada"])
	_ok(barra.desgloses == antes + 3, "con la opción quitada no se desglosa")
	J.desglose_ciclo = true
	# El motor marca el récord: supera el mejor combo que ya llevabas.
	var motor = m._motor
	var planes: Array = []
	var apuntar := func(p): planes.append(p)
	motor.ciclo_empezado.connect(apuntar)
	J.cartas = ["bala", "doble_nada", "", "", ""]
	J.mejor_combo = 5.0
	motor._nuevo_ciclo()
	J.mejor_combo = 50.0
	motor._nuevo_ciclo()
	motor.ciclo_empezado.disconnect(apuntar)
	motor._cola.clear()
	_ok(planes.size() == 2 and planes[0].record and not planes[1].record, "el motor marca cuándo un ciclo es récord")


func _opcion_desglose() -> void:
	var menu = m._menu
	menu.abrir_principal()
	menu._activar("opciones", 1)
	_ok("desglose" in menu._items, "la opción está en Opciones")
	menu._indice = menu._items.find("desglose")
	await _tecla(KEY_ENTER)
	var cfg := ConfigFile.new()
	_ok(not J.desglose_ciclo and cfg.load("user://ajustes.cfg") == OK and cfg.get_value("ajustes", "desglose_ciclo") == false,
		"Enter la quita y se guarda en ajustes.cfg")
	await _boton(JOY_BUTTON_A)
	_ok(J.desglose_ciclo, "y con el mando se vuelve a poner")
	menu.cerrar()


# ---------------------------------------------------------------- 4. pegatinas de mesa
func _migracion() -> void:
	var viejo := ConfigFile.new()
	viejo.set_value("progreso", "mesa_max", 3)
	viejo.set_value("progreso", "personajes", ["tahur", "borracho", "heredera"])
	viejo.set_value("progreso", "personajes_ganadores", ["tahur"])
	viejo.save("user://progreso.cfg")
	Progreso.cargar()
	_ok(Progreso.mesa_elegible("tahur") == 3 and Progreso.mesa_elegible("borracho") == 3 and Progreso.mesa_elegible("heredera") == 3,
		"progreso antiguo: todos los que tenía abiertos conservan sus mesas")
	_ok(Progreso.mesa_ganada("tahur") == 2 and Progreso.mesa_ganada("borracho") == -1,
		"la pegatina del único ganador es la mesa anterior a la abierta")
	_ok(Progreso.mesa_elegible("guarda") == 0, "los que se abran después empiezan en la Blanca")
	viejo.set_value("progreso", "personajes_ganadores", ["tahur", "borracho"])
	viejo.save("user://progreso.cfg")
	Progreso.cargar()
	_ok(Progreso.mesa_ganada("tahur") == 0 and Progreso.mesa_ganada("borracho") == 0 and Progreso.mesa_elegible("borracho") == 3,
		"con varios ganadores, pegatina blanca (la segura) y las mesas intactas")
	Progreso.guardar()
	Progreso.cargar()
	_ok(Progreso.mesa_elegible("borracho") == 3 and Progreso.mesa_ganada("borracho") == 0, "ya migrado se guarda y se carga igual")


func _mesas_por_personaje() -> void:
	Progreso.mesa_max = 0
	Progreso.mesa_max_pj = {}
	Progreso.mesa_ganada_pj = {}
	Progreso.personajes = ["tahur", "borracho"]
	Progreso.al_ganar(1, false, "tahur")
	_ok(Progreso.mesa_ganada("tahur") == 1 and Progreso.mesa_elegible("tahur") == 2, "ganar en la Roja con el Tahúr abre su Verde")
	_ok(Progreso.mesa_elegible("borracho") == 0 and Progreso.mesa_ganada("borracho") == -1,
		"ganar con el Tahúr en la Roja no abre la Verde al Borracho")
	var nuevo := Progreso.al_ganar(0, false, "borracho")
	_ok(Progreso.mesa_elegible("borracho") == 1 and nuevo.any(func(n): return n.tipo == "mesa" and n.id == "1"), "el Borracho abre la suya")
	Progreso.al_ganar(0, false, "tahur")
	_ok(Progreso.mesa_ganada("tahur") == 1 and Progreso.mesa_elegible("tahur") == 2, "ganar en una mesa más baja no quita nada")
	for _i in 6:
		Progreso.al_ganar(Progreso.mesa_elegible("tahur"), false, "tahur")
	_ok(Progreso.mesa_elegible("tahur") == 4 and Progreso.mesa_ganada("tahur") == 4, "la Mesa de Oro es el tope")


func _seleccion_mesas() -> void:
	var sel = m._seleccion
	sel._indice = 0  # Tahúr: hasta la de Oro
	sel._mesa = 0
	sel._mesa_deseada = 0
	sel.abrir()
	for _i in 3:
		sel._cambiar_mesa(1)
	_ok(sel._mesa == 3, "el Tahúr elige la Mesa Negra")
	sel._elegir_personaje(1)  # Borracho: hasta la Roja
	_ok(sel._mesa == 1, "al pasar al Borracho se recorta a su mesa más alta")
	sel._cambiar_mesa(1)
	_ok(sel._mesa == 0, "y no pasa de ahí (da la vuelta)")
	sel._cambiar_mesa(-1)
	sel._mesa_deseada = 3
	sel._elegir_personaje(0)
	_ok(sel._mesa == 3, "al volver al Tahúr recupera la que había elegido")
	sel.queue_redraw()
	await process_frame
	sel.visible = false


# ---------------------------------------------------------------- 8. Contrato de la Casa
func _contrato_partida() -> void:
	Progreso.personajes = ["tahur", "borracho", "heredera"]
	Progreso.personajes_ganadores = ["tahur"]
	Progreso.firmar("tahur", ["corazon", "ranura", "recargo", "inventada"])
	_ok(Progreso.contrato("tahur") == ["corazon", "ranura", "recargo"], "las cláusulas que no existen se ignoran")
	J.nueva_partida(0, "tahur", 0)
	_ok(J.calor() == 6, "calor: 2 + 3 + 1 = 6 (%d)" % J.calor())
	_ok(J.vida_max == 6 and J.cartas.size() == 4 and J.precio_final(100) == 130,
		"un corazón menos, una ranura menos y la tienda un 30% más cara")
	J.nueva_partida(0, "tahur", 4)
	_ok(J.vida_max == 4 and J.precio_final(100) == 169, "se suma encima de la mesa (Oro: dos corazones menos, recargo doble)")
	var guardado: Dictionary = J.volcar()
	J.nueva_partida(0, "tahur", 0, true)
	_ok(J.contrato.is_empty() and J.vida_max == 2, "en extremo no hay contrato")
	J.nueva_partida(0, "tahur", 0, false, false, true)
	_ok(J.contrato.is_empty(), "en imposible tampoco")
	J.nueva_partida_reto("2026-11-12", false)
	_ok(J.contrato.is_empty() and J.calor() == 0, "ni en el reto diario")
	Progreso.firmar("borracho", ["plomo"])
	J.nueva_partida(0, "borracho", 0)
	_ok(J.contrato.is_empty(), "sin haber ganado con él, no hay contrato")
	J.restaurar(guardado)
	_ok(J.contrato == ["corazon", "ranura", "recargo"] and J.calor() == 6, "el contrato se guarda con la partida")
	var vieja: Dictionary = guardado.duplicate()
	vieja.erase("contrato")
	J.restaurar(vieja)
	_ok(J.contrato.is_empty(), "una partida guardada de antes no trae contrato")
	var plan := {"umbral": 0.6}
	Director.aplicar_contrato(plan, ["oleadas"])
	_ok(is_equal_approx(plan.umbral, 0.42), "Prisas: la oleada siguiente entra antes")
	# Sin botiquín: la tienda no vende corazones.
	Progreso.firmar("tahur", ["sin_cura"])
	J.nueva_partida(0, "tahur", 0)
	m.actual = {"tienda": [], "semilla": 7}
	m._llenar_tienda()
	_ok(not m.actual.tienda.any(func(a): return a.id == "_corazon"), "Sin botiquín: no hay corazón en la tienda")
	Progreso.firmar("tahur", [])
	J.nueva_partida(0, "tahur", 0)
	m.actual = {"tienda": [], "semilla": 7}
	m._llenar_tienda()
	_ok(m.actual.tienda.any(func(a): return a.id == "_corazon"), "sin contrato, sí")
	m.actual = {}
	var claves := []
	for c in PersonajesDB.CLAUSULAS:
		var d: Dictionary = PersonajesDB.CLAUSULAS[c]
		if int(d.calor) < 1 or int(d.calor) > 3 or not Idioma.EN.has(d.nombre) or not Idioma.EN.has(d.desc):
			claves.append(c)
	_ok(PersonajesDB.CLAUSULAS.size() >= 6 and PersonajesDB.CLAUSULAS.size() <= 8 and claves.is_empty(),
		"6-8 cláusulas con calor de 1 a 3, traducidas (mal: %s)" % [claves])


func _calor_y_premios() -> void:
	Progreso.calor_pj = {}
	Progreso.traje_pj = {}
	Progreso.dorso = 0
	_ok(Progreso.dorsos_libres() == 1 and Progreso.ruta_dorso().ends_with("carta_suelo.png"), "sin calor, solo el dorso de siempre")
	var nuevo := Progreso.al_ganar(0, false, "tahur", 6)
	_ok(Progreso.calor_record("tahur") == 6, "récord de calor del Tahúr: 6")
	_ok(nuevo.any(func(n): return n.tipo == "dorso" and n.id == "1") and nuevo.any(func(n): return n.tipo == "traje" and n.id == "tahur"),
		"calor 6 abre el primer dorso y el traje de gala")
	_ok(Progreso.dorsos_libres() == 2 and not Progreso.traje_libre("borracho"), "el traje es por personaje; los dorsos, de todos")
	nuevo = Progreso.al_ganar(0, false, "tahur", 2)
	_ok(Progreso.calor_record("tahur") == 6 and not nuevo.any(func(n): return n.tipo == "dorso"), "un calor más bajo no cambia el récord")
	Progreso.dorso = 1
	_ok(ResourceLoader.exists(Progreso.ruta_dorso()) and Progreso.ruta_dorso().ends_with("carta_suelo_1.png"), "el dorso elegido existe")
	Progreso.dorso = 3
	_ok(Progreso.ruta_dorso().ends_with("carta_suelo_1.png"), "un dorso sin abrir no se usa")
	Progreso.traje_pj["tahur"] = true
	_ok(PersonajesDB.textura("tahur").resource_path.ends_with("pj_tahur_gala.png"), "con el traje, el dibujo de gala")
	Progreso.traje_pj["borracho"] = true
	_ok(PersonajesDB.textura("borracho").resource_path.ends_with("pj_borracho.png"), "sin ganarlo, el traje no se pone")
	for id in PersonajesDB.PERSONAJES:
		_ok(ResourceLoader.exists("res://assets/personajes/pj_%s_gala.png" % id), "existe el traje de gala de " + id)
	for n in range(1, 4):
		_ok(ResourceLoader.exists("res://assets/objetos/carta_suelo_%d.png" % n), "existe el dorso %d" % n)
	Progreso.traje_pj = {}
	# En la partida: HUD y pantalla final enseñan el calor.
	Progreso.firmar("tahur", ["plomo", "jefes"])
	J.nueva_partida(0, "tahur", 1)
	_ok(m._pantalla._nombre_mesa().contains(Idioma.t("CALOR %d") % 3), "la pantalla final pone el calor junto a la mesa")


func _contrato_pantalla() -> void:
	var sel = m._seleccion
	Progreso.firmar("tahur", [])
	sel._indice = 0
	sel._modo = 0
	sel.abrir()
	await _tecla(KEY_C)
	_ok(sel._contrato, "C abre el contrato")
	await _tecla(KEY_ENTER)
	await _tecla(KEY_DOWN)
	await _tecla(KEY_ENTER)
	_ok(sel._c_firmadas.size() == 2, "Enter marca cláusulas")
	await _tecla(KEY_UP)
	await _tecla(KEY_ENTER)
	_ok(sel._c_firmadas.size() == 1, "y la desmarca")
	await _tecla(KEY_ESCAPE)
	_ok(not sel._contrato and sel.visible and Progreso.contrato("tahur").size() == 1, "Esc cierra firmando, sin salir de la selección")
	await _boton(JOY_BUTTON_Y)
	_ok(sel._contrato, "Y del mando lo abre")
	for _i in PersonajesDB.CLAUSULAS.size() + 2:
		await _boton(JOY_BUTTON_DPAD_DOWN)
	_ok(sel._c_items[sel._c_indice] == "listo", "la cruceta baja hasta Firmar")
	await _boton(JOY_BUTTON_A)
	_ok(not sel._contrato, "A en Firmar lo cierra")
	# Con el ratón (y el dedo): tocar una cláusula la marca.
	sel._abrir_contrato()
	var clic := InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = sel._caja_item(PersonajesDB.CLAUSULAS.size() - 1).get_center()
	sel._gui_input(clic)
	_ok(sel._c_firmadas.has("ranura"), "un clic marca la cláusula")
	clic.position = sel._caja_item(sel._c_items.size() - 1).get_center()
	sel._gui_input(clic)
	_ok(not sel._contrato and Progreso.contrato("tahur").has("ranura"), "un clic en Firmar la guarda")
	sel._elegir_personaje(1)  # el Borracho no ha ganado
	sel._abrir_contrato()
	_ok(not sel._contrato, "sin ganar con él no se abre")
	sel._elegir_personaje(0)
	sel._modo = 1
	sel._abrir_contrato()
	_ok(not sel._contrato, "en extremo tampoco")
	sel._modo = 0
	sel.visible = false
