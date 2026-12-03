extends "res://tests/base.gd"
## La sacudida de pantalla en tres niveles (SÍ, SUAVE, NO): el menú los recorre en orden, se
## guardan, y la suave mueve la pantalla menos que la normal y más que nada. Y la pantalla de
## controles y la de QUÉ HAY NUEVO: se llega desde Opciones (también en pausa), se vuelve, y caben
## en todos los idiomas.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_accesibilidad.gd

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
	await _menu()
	_temblor()
	_controles()
	_cambios()
	_terminar()


func _menu() -> void:
	J.sacudida = true
	J.sacudida_suave = false
	m._menu.abrir_principal()
	m._menu._ir_a(1)  # Vista.OPCIONES
	var textos: Array = []
	for _i in 4:
		textos.append(m._menu._texto("sacudida"))
		m._menu._activar("sacudida", 1)
	_ok(textos == ["SACUDIDA DE PANTALLA: SÍ", "SACUDIDA DE PANTALLA: SUAVE", "SACUDIDA DE PANTALLA: NO",
			"SACUDIDA DE PANTALLA: SÍ"], "el menú recorre SÍ, SUAVE, NO y vuelve a SÍ: %s" % [textos])
	_ok(J.sacudida and J.sacudida_suave, "tras cuatro pulsaciones, en SUAVE")
	J.sacudida = false
	J.sacudida_suave = false
	J.cargar_ajustes()
	_ok(J.sacudida and J.sacudida_suave, "SUAVE se guarda en ajustes.cfg y se recupera")
	m._menu.cerrar()
	await _esperar(1)


## La fuerza de un temblor con cada nivel.
func _temblor() -> void:
	var fuerzas: Array = []
	for nivel in [[true, false], [true, true], [false, false]]:
		J.sacudida = nivel[0]
		J.sacudida_suave = nivel[1]
		m._jugo._temblor = 0.0
		m._jugo._sacudir(10.0)
		fuerzas.append(m._jugo._temblor)
	_ok(is_equal_approx(fuerzas[0], 10.0), "normal: el temblor entero")
	_ok(fuerzas[1] > 0.0 and fuerzas[1] < fuerzas[0], "suave: menos, pero algo (%.1f)" % fuerzas[1])
	_ok(fuerzas[2] == 0.0, "sin sacudida: nada")
	J.sacudida = true
	J.sacudida_suave = false


func _controles() -> void:
	var menu = m._menu
	for desde_pausa in [false, true]:
		if desde_pausa:
			menu.abrir_pausa()
		else:
			menu.abrir_principal()
		menu._activar("opciones", 1)
		_ok(menu._items.has("controles"), "Opciones tiene CONTROLES" + (" (en pausa)" if desde_pausa else ""))
		_ok(menu._caja(menu._items.size() - 1).end.y <= 356.0, "y todos los botones de Opciones caben en la pantalla")
		menu._activar("controles", 1)
		_ok(menu._vista == 3 and menu._items == ["volver"], "CONTROLES abre la pantalla de controles")
		menu._atras()
		_ok(menu._vista == 1, "y volver lleva a Opciones")
		menu._atras()
		_ok(menu._vista == (2 if desde_pausa else 0), "y de ahí a donde se estaba")
	menu.cerrar()
	var idioma_antes: String = Idioma.actual
	var no_caben: Array = []
	for idioma in Idioma.IDIOMAS:
		Idioma.actual = idioma
		var filas: Array = menu.filas_controles()
		for fila in filas:
			for c in 3:
				if fila[c] == "" or J.fuente.get_string_size(fila[c], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > menu.COLUMNAS[c][1]:
					no_caben.append([idioma, fila[c]])
		for nota in menu.notas_controles():
			if J.fuente.get_string_size(nota, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > 620.0:
				no_caben.append([idioma, nota])
	Idioma.actual = idioma_antes
	_ok(no_caben.is_empty(), "todos los textos de los controles caben en su columna, en los seis idiomas %s" % [no_caben])


func _cambios() -> void:
	var menu = m._menu
	var cambios = load("res://scripts/cambios_db.gd")
	menu.abrir_principal()
	menu._activar("opciones", 1)
	_ok(menu._items.has("cambios"), "Opciones tiene QUÉ HAY NUEVO")
	menu._activar("cambios", 1)
	_ok(menu._vista == 4 and menu._items == ["volver"], "QUÉ HAY NUEVO abre su pantalla")
	var bloques: Array = menu.cambios_visibles()
	_ok(not bloques.is_empty() and bloques[0].version == cambios.VERSIONES[0].version, "empieza por la versión más nueva")
	var ultimo: Dictionary = bloques.back()
	_ok(ultimo.y + 13.0 + (ultimo.lineas.size() - 1) * 11.0 <= 304.0, "y lo que enseña cabe encima del botón")
	menu._atras()
	_ok(menu._vista == 1, "y volver lleva a Opciones")
	menu.cerrar()
	var idioma_antes: String = Idioma.actual
	var mal: Array = []
	for idioma in Idioma.IDIOMAS:
		Idioma.actual = idioma
		for v in cambios.VERSIONES:
			for linea in v.lineas:
				var texto := Idioma.t(linea)
				if (idioma != "es" and texto == linea) or J.fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x > 630.0:
					mal.append([idioma, linea])
	Idioma.actual = idioma_antes
	_ok(mal.is_empty(), "cada novedad está traducida y cabe en una línea, en los seis idiomas %s" % [mal])

