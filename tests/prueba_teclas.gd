extends "res://tests/base.gd"
## Cambiar teclas y botones (Opciones → CONTROLES → CAMBIAR TECLAS Y BOTONES): cada acción tiene
## una principal que se cambia; si choca con la de otra, se intercambian; las de fábrica de más
## (flechas, Mayús, F, RB, LB) siguen mientras nadie las coja. Se guarda en ajustes.cfg, la
## pantalla del menú funciona con teclado y mando, y en la partida mandan las teclas nuevas.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_teclas.gd

var T: GDScript = load("res://scripts/teclas.gd")
var Mando: GDScript = load("res://scripts/mando.gd")
var J: Node
var m


func _esperar(n: int) -> void:
	for _i in n:
		await process_frame


func _tecla(codigo: Key, pulsada := true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = pulsada
	return e


func _boton(boton: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = boton
	e.pressed = true
	return e


func _correr() -> void:
	J = root.get_node("Juego")
	Idioma.actual = "es"
	_logica()
	_botones()
	_guardado()
	load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await _esperar(2)
	_menu()
	await _partida()
	T.de_fabrica()
	J.guardar_ajustes()
	_terminar()


func _logica() -> void:
	T.de_fabrica()
	_ok(T.es("voltereta", KEY_SPACE) and T.es("voltereta", KEY_SHIFT) and T.es("arriba", KEY_UP),
			"de fábrica: Espacio y Mayús ruedan, la flecha sube")
	_ok(T.texto_mover() == "WASD / FLECHAS" and T.texto("ordago") == "Q / F" and T.texto("voltereta") == "ESPACIO / MAYÚS",
			"y así se enseñan: %s, %s, %s" % [T.texto_mover(), T.texto("ordago"), T.texto("voltereta")])
	_ok(T.asignar("voltereta", KEY_K) and T.de("voltereta") == [KEY_K, KEY_SHIFT],
			"rodar con la K: la K y Mayús, el Espacio ya no %s" % [T.de("voltereta")])
	T.asignar("ordago", KEY_K)
	_ok(T.de("ordago") == [KEY_K, KEY_F] and T.de("voltereta") == [KEY_Q, KEY_SHIFT],
			"la K al órdago: se intercambian y rodar se queda la Q %s %s" % [T.de("ordago"), T.de("voltereta")])
	T.asignar("voltereta", KEY_UP)
	_ok(T.de("arriba") == [KEY_W] and not T.flechas_libres() and T.texto_mover() == "WASD",
			"rodar con la flecha de arriba: subir se queda solo con la W %s" % [T.de("arriba")])
	var teclas_que_hacen: Dictionary = {}
	for a in T.TECLAS_FABRICA:
		for k in T.de(a):
			teclas_que_hacen[k] = teclas_que_hacen.get(k, 0) + 1
	_ok(teclas_que_hacen.values().all(func(n): return n == 1), "ninguna tecla hace dos cosas")
	_ok(not T.asignar("ordago", KEY_ESCAPE) and T.de("ordago")[0] == KEY_K, "Esc no se puede coger: es pausar")
	_ok(not T.asignar("cartas", KEY_C), "ordenar las cartas no va con tecla (es con el ratón)")
	_ok(not T.es_de_fabrica(), "ya no está de fábrica")
	T.de_fabrica()
	_ok(T.es_de_fabrica() and T.de("arriba") == [KEY_W, KEY_UP], "y TECLAS DE FÁBRICA lo deja como al principio")


func _botones() -> void:
	T.de_fabrica()
	_ok(T.asignar_boton("voltereta", JOY_BUTTON_Y) and T.accion_de_boton(JOY_BUTTON_Y) == "voltereta"
			and T.accion_de_boton(JOY_BUTTON_A) == "interactuar",
			"rodar con Y: interactuar se queda la A")
	_ok(T.accion_de_boton(JOY_BUTTON_RIGHT_SHOULDER) == "voltereta", "y RB sigue rodando")
	var e := _boton(JOY_BUTTON_Y)
	_ok(Mando.accion(e) == "voltereta" and Mando.nombre("voltereta") == "Y", "el mando lo lee así, y la ayuda dice Y")
	_ok(not T.asignar_boton("ordago", JOY_BUTTON_START) and not T.asignar_boton("ordago", JOY_BUTTON_DPAD_UP),
			"Start y la cruceta no se pueden coger")
	_ok(not T.asignar_boton("arriba", JOY_BUTTON_B), "moverse no va con botón (es el stick)")
	T.de_fabrica()
	_ok(Mando.accion(_boton(JOY_BUTTON_A)) == "voltereta", "de fábrica, la A vuelve a rodar")


func _guardado() -> void:
	T.de_fabrica()
	T.asignar("interactuar", KEY_R)
	T.asignar_boton("ordago", JOY_BUTTON_B)
	J.guardar_ajustes()
	T.de_fabrica()
	J.cargar_ajustes()
	_ok(T.de("interactuar") == [KEY_R] and T.botones_de("ordago")[0] == JOY_BUTTON_B,
			"se guardan en ajustes.cfg y se recuperan")
	T.de_fabrica()
	J.guardar_ajustes()


func _menu() -> void:
	var menu = m._menu
	menu.abrir_principal()
	menu._activar("opciones", 1)
	menu._activar("controles", 1)
	_ok(menu._items == ["teclas", "volver"], "CONTROLES tiene CAMBIAR TECLAS Y BOTONES")
	_ok(menu._caja(1).end.y <= 356.0, "y sus dos botones caben debajo de la tabla")
	menu._activar("teclas", 1)
	_ok(menu._vista == 5 and menu._items.size() == T.ACCIONES.size() + 2, "abre la pantalla de cambiar teclas")
	_ok(menu._caja(menu._items.size() - 1).end.y < 326.0, "y los botones dejan sitio a las notas de abajo")
	_ok(menu._texto("tecla:voltereta") == "RODAR: ESPACIO / A", "cada acción con su tecla y su botón: %s" % menu._texto("tecla:voltereta"))
	menu._activar("tecla:ordago", 1)
	_ok(menu._texto("tecla:ordago") == "PULSA LA TECLA O EL BOTÓN", "al elegir una, espera la nueva")
	menu._unhandled_input(_tecla(KEY_G))
	_ok(T.de("ordago")[0] == KEY_G and menu._texto("tecla:ordago") == "ÓRDAGO: G / X", "la G es el órdago: %s" % menu._texto("tecla:ordago"))
	menu._activar("tecla:ordago", 1)
	menu._unhandled_input(_tecla(KEY_ESCAPE))
	_ok(T.de("ordago")[0] == KEY_G and menu._esperando == "", "Esc la deja como estaba")
	menu._activar("tecla:arriba", 1)
	menu._unhandled_input(_boton(JOY_BUTTON_A))
	_ok(menu._esperando == "arriba", "un botón no vale para moverse: sigue esperando")
	menu._unhandled_input(_tecla(KEY_I))
	_ok(T.de("arriba") == [KEY_I, KEY_UP], "y una tecla sí")
	menu._activar("tecla:interactuar", 1)
	menu._unhandled_input(_boton(JOY_BUTTON_LEFT_SHOULDER))
	_ok(T.botones_de("interactuar")[0] == JOY_BUTTON_LEFT_SHOULDER and T.botones_de("ordago") == [JOY_BUTTON_X],
			"LB a interactuar: el órdago se queda sin LB %s" % [T.botones_de("ordago")])
	_ok(menu._texto("fabrica").ends_with("*"), "TECLAS DE FÁBRICA avisa de que hay cambios")
	J.cargar_ajustes()
	_ok(T.de("ordago")[0] == KEY_G, "lo de la pantalla se guarda solo")
	menu._activar("fabrica", 1)
	_ok(T.es_de_fabrica() and not menu._texto("fabrica").ends_with("*"), "TECLAS DE FÁBRICA")
	var idioma_antes: String = Idioma.actual
	var no_caben: Array = []
	T.asignar("voltereta", KEY_LEFT)  # el nombre más largo de los que hay
	for idioma in Idioma.IDIOMAS:
		Idioma.actual = idioma
		for id in menu._items:
			if J.fuente.get_string_size(menu._texto(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > menu.ANCHO_BOTON - 8.0:
				no_caben.append([idioma, menu._texto(id)])
		for nota in menu.notas_teclas():
			if J.fuente.get_string_size(nota, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > 630.0:
				no_caben.append([idioma, nota])
		for fila in menu.filas_controles():
			if J.fuente.get_string_size(fila[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > menu.COLUMNAS[1][1]:
				no_caben.append([idioma, fila[1]])
	Idioma.actual = idioma_antes
	T.de_fabrica()
	_ok(no_caben.is_empty(), "todo cabe en los siete idiomas, también con nombres largos %s" % [no_caben])
	menu._atras()
	_ok(menu._vista == 3, "volver lleva a CONTROLES")
	menu.cerrar()


func _partida() -> void:
	m.empezar_partida("tahur", 0)
	await _esperar(30)
	var jugador = m.jugador
	_ok(jugador.entrada == Mando.TODO, "en solitario el jugador lo lleva todo")
	T.asignar("derecha", KEY_L)
	Input.parse_input_event(_tecla(KEY_L))
	await _esperar(12)
	_ok(jugador.velocity.x > 150.0, "con la derecha en la L, la L mueve a la derecha (%d)" % jugador.velocity.x)
	Input.parse_input_event(_tecla(KEY_L, false))
	Input.parse_input_event(_tecla(KEY_D))
	await _esperar(12)
	_ok(jugador.velocity.length() < 1.0, "y la D ya no mueve")
	Input.parse_input_event(_tecla(KEY_D, false))
	Input.parse_input_event(_tecla(KEY_RIGHT))
	await _esperar(12)
	_ok(jugador.velocity.x > 150.0, "la flecha sigue moviendo")
	Input.parse_input_event(_tecla(KEY_RIGHT, false))
	await _esperar(12)

	T.asignar("voltereta", KEY_K)
	J.ultima_voltereta = -100.0
	Input.parse_input_event(_tecla(KEY_SPACE))
	Input.parse_input_event(_tecla(KEY_SPACE, false))
	await _esperar(3)
	_ok(J.ultima_voltereta == -100.0, "el Espacio ya no rueda")
	Input.parse_input_event(_tecla(KEY_K))
	Input.parse_input_event(_tecla(KEY_K, false))
	await _esperar(3)
	_ok(J.ultima_voltereta > -100.0, "la K sí")
	await _esperar(40)

	T.asignar("ordago", KEY_G)
	m.en_combate = true
	m._oleadas = [["ficha"]]
	m._oleada_t = 999.0
	J.ordagos = 2
	Input.parse_input_event(_tecla(KEY_Q))
	Input.parse_input_event(_tecla(KEY_Q, false))
	await _esperar(2)
	_ok(J.ordagos == 2, "la Q ya no lanza el órdago")
	Input.parse_input_event(_tecla(KEY_G))
	Input.parse_input_event(_tecla(KEY_G, false))
	await _esperar(2)
	_ok(J.ordagos == 1, "la G sí")
	m._oleadas = []
	m.en_combate = false

	T.asignar("interactuar", KEY_R)
	_ok(m._tecla_interactuar() == "R" and Idioma.t("%s: COMPRAR") % m._tecla_interactuar() == "R: COMPRAR",
			"las ayudas dicen la tecla nueva: R: COMPRAR")
	T.de_fabrica()
	_ok(m._tecla_interactuar() == "E", "y de fábrica, la E")
