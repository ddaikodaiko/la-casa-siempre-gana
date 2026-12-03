extends "res://tests/base.gd"
## Cerrar la ventana en plena partida cierra el juego por Sonido.salir(): para el sonido, espera a
## que el hilo de audio lo suelte y sale con 0. Si no se cerrara, la prueba falla a los 3 s.
## Las fugas al salir las vigila tests/correr_pruebas.sh ("aviso: ... sin liberar").
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_salir.gd

var m


func _correr() -> void:
	DirAccess.remove_absolute("user://partida.sav")
	load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	m.empezar_partida("tahur", 0)
	for _i in 30:
		await physics_frame
	_ok(not auto_accept_quit, "cerrar la ventana no sale en el acto: pasa por Sonido.salir()")
	# Que haya de todo sonando al cerrar: música y unas cuantas voces.
	for nombre in ["disparo", "explosion", "moneda", "jefe_aparece", "carta"]:
		m._sonido._tocar(nombre, 1.0, 0.0)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	# Desde aquí el juego tiene que salir solo, con código 0. Si sigue vivo a los 3 s, mal.
	var hasta := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < hasta:
		await process_frame
	_ok(false, "cerrar la ventana cierra el juego")
	DirAccess.remove_absolute("user://partida.sav")
	_terminar()
