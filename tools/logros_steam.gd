extends SceneTree
## La lista de logros para darlos de alta en Steamworks: nombre de API, nombre y descripción en
## español y en inglés, y si es oculto. Escribe una tabla Markdown (la de docs/steam.md) o, con
## csv, un CSV para hoja de cálculo.
##   godot --headless --path . -s res://tools/logros_steam.gd
##   godot --headless --path . -s res://tools/logros_steam.gd -- csv


func _initialize() -> void:
	_listar.call_deferred()


## En diferido y con load(): Plataforma usa Juego, que aún no existe al compilar este script.
func _listar() -> void:
	var api = load("res://scripts/plataforma.gd")
	var csv := OS.get_cmdline_user_args().has("csv")
	var logros: Dictionary = LogrosDB.LOGROS
	if csv:
		print("api,nombre_es,nombre_en,descripcion_es,descripcion_en,oculto")
	else:
		print("| API | Nombre | Name | Oculto |")
		print("|-----|--------|------|:------:|")
	for id in logros:
		var datos: Dictionary = logros[id]
		var es := [String(datos.nombre), String(datos.desc)]
		var en := [Idioma.buscar(es[0], {}), Idioma.buscar(es[1], {})]
		var oculto: bool = datos.get("secreto", false)
		if csv:
			print(",".join([api.nombre_api(id), _csv(es[0]), _csv(en[0]), _csv(es[1]), _csv(en[1]),
				"1" if oculto else "0"]))
		else:
			print("| `%s` | %s | %s | %s |" % [api.nombre_api(id), es[0], en[0], "sí" if oculto else ""])
	quit()


func _csv(texto: String) -> String:
	return "\"" + texto.replace("\"", "\"\"") + "\""
