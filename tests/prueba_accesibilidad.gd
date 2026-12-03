extends "res://tests/base.gd"
## La sacudida de pantalla en tres niveles (SÍ, SUAVE, NO): el menú los recorre en orden, se
## guardan, y la suave mueve la pantalla menos que la normal y más que nada.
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
