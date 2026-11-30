extends SceneTree
## Los logros secretos: cada uno se consigue cuando toca (y no antes) y la pantalla no los destripa.
##   godot --headless --fixed-fps 60 --path . -s res://tests/prueba_secretos.gd

const JEFE := 4  # GeneradorMazmorra.Tipo

var _fallos := 0
var J: Node
var m
var P
var L


func _ok(c: bool, que: String) -> void:
	print("bien: " if c else "MAL: ", que)
	if not c:
		_fallos += 1


func _initialize() -> void:
	_correr.call_deferred()


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _tiene(id: String) -> bool:
	return P.logros.has(id)


## Comprueba que "hacer" no da el logro con la condición mal y sí con la buena.
func _solo_si(id: String, mal: Callable, bien: Callable, que: String) -> void:
	P.logros.erase(id)
	mal.call()
	var antes := _tiene(id)
	bien.call()
	_ok(not antes and _tiene(id), "%s: %s" % [id, que])


func _jefe_muere(id: String, segundos: float) -> void:
	J.orden_jefes = [id]
	J.piso = 1
	m._sala_t = segundos
	m._al_morir_enemigo(Vector2(320, 160), 0.0, "jefe", 0)


func _correr() -> void:
	J = root.get_node("Juego")
	P = load("res://scripts/progreso.gd")
	L = load("res://scripts/logros_db.gd")
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	m._menu.cerrar()
	var copia: Dictionary = P.contadores.duplicate(true)
	m.empezar_partida("tahur", 0)
	await _esperar(3)

	var ids: Array = L.LOGROS.keys().filter(func(id): return L.secreto(id))
	_ok(ids.size() == 12, "son doce")
	for id in ids:
		_ok(String(L.LOGROS[id].get("pista", "")) != "" and L.LOGROS[id].pista != L.LOGROS[id].desc, "%s tiene pista y no es la solución" % id)
	P.logros = []
	_ok(L.cuenta_secretos() == [0, 12], "sin conseguir ninguno, 0 de 12")

	_solo_si("deuda_saldada",
			func(): J.oro = 500; J.pagado = 0; J.deuda = 60; J.cobrar_deuda(),
			func(): J.deuda = 60; J.cobrar_deuda(), "pagar 120 en una partida")
	P.contadores["sietes"] = 0
	var A = load("res://scripts/apuestas.gd")
	var rng := RandomNumberGenerator.new()
	var tirar := func(): A.aplicar_tragaperras("777", 5, {"semilla": 1}, rng)
	_solo_si("tres_sietes", func(): tirar.call(); tirar.call(), tirar, "tres 777")
	P.contadores["ruleta_seguidas"] = 4
	_solo_si("bola_amanada", func(): pass, _acertar_ruleta.bind(A), "cinco aciertos seguidos")
	_fallar_ruleta(A)
	_ok(int(P.contadores.ruleta_seguidas) == 0, "y un fallo empieza la cuenta de cero")
	_solo_si("sin_huellas",
			func(): J.mesas_volcadas = 1; J.revisar_logros(true); J.mesas_volcadas = 0; J.revisar_logros(false),
			func(): J.revisar_logros(true), "ganar sin volcar mesas")
	var volcadas: int = J.mesas_volcadas
	m._al_volcar_mesa(Vector2.ZERO, Vector2.UP)
	_ok(J.mesas_volcadas == volcadas + 1, "volcar una mesa se apunta")
	_solo_si("pez_volador", func(): _jefe_muere("pez", 10.5); _jefe_muere("ruleta", 3.0), func(): _jefe_muere("pez", 9.0), "el Pez en menos de 10 s")
	_solo_si("casa_pierde", func(): _jefe_muere("dueno", 20.5); _jefe_muere("pez", 3.0), func(): _jefe_muere("dueno", 19.0), "el Dueño en menos de 20 s")
	_solo_si("ultimo_baile",
			func(): J.vida = 3; J.revisar_logros(true); J.vida = 2; J.revisar_logros(false); J.extremo = true; J.revisar_logros(true); J.extremo = false,
			func(): J.revisar_logros(true), "ganar con un corazón")
	J.vida = J.vida_max
	P.contadores["reanimaciones"] = 0
	_solo_si("amigos_intimos",
			func(): P.sumar("reanimaciones", 9); J.revisar_logros(),
			func(): P.sumar("reanimaciones", 1); J.revisar_logros(), "diez reanimaciones")
	var racha := [P.reto_racha, P.reto_ultimo]
	_solo_si("cliente_habitual",
			func(): P.reto_ultimo = J.fecha_hoy(); P.reto_racha = 6; J.revisar_logros(),
			func(): P.reto_racha = 7; J.revisar_logros(), "siete retos seguidos")
	P.reto_racha = racha[0]
	P.reto_ultimo = racha[1]
	var MC = load("res://scripts/motor_cartas.gd")
	var plan := func(x: float) -> Dictionary: return {"pasos": [{"aporte": "suma", "valor": 90.0}, {"aporte": "mult", "valor": 5.0}, {"aporte": "mult", "valor": x}]}
	_ok(is_equal_approx(MC.multiplicador(plan.call(5.0)), 25.0) and MC.multiplicador(plan.call(4.0)) < MC.MATEMATICAS, "matematicas: cuenta solo los multiplicadores")

	# ---- el Dueño con dos cartas
	J.orden_jefes = ["dueno"]
	J.piso = 1
	_solo_si("mano_vacia", func(): _entrar_jefe(["bala", "abanico", "eco", "", ""]), func(): _entrar_jefe(["bala", "", "abanico", "", ""]), "llegar al Dueño con dos cartas")
	_ok(m._sala_t == 0.0, "y el reloj del jefe empieza de cero")
	J.imposible = true
	P.logros.erase("mano_vacia")
	_entrar_jefe(["bala", "abanico"])
	_ok(not _tiene("mano_vacia"), "en el imposible (dos ranuras) no cuenta")
	J.imposible = false
	m._horda.limpiar()
	m.en_combate = false

	# ---- un piso sin golpes
	J.orden_jefes = ["pez", "ruleta", "dados", "bingo", "dueno"]
	P.logros.erase("golpe_perfecto")
	J.golpes = 3
	J.golpes_piso = 2
	m._bajar_piso()
	_ok(not _tiene("golpe_perfecto") and J.golpes_piso == 3, "golpe_perfecto: con un golpe en el piso, no")
	m._bajar_piso()
	_ok(_tiene("golpe_perfecto"), "golpe_perfecto: sin ninguno, sí")
	P.logros.erase("golpe_perfecto")
	J.piso = J.PISOS_TOTALES
	J.golpes = 8
	J.golpes_piso = 5
	m._bajar_piso()
	m._seguir_infinito()
	_ok(not _tiene("golpe_perfecto"), "golpe_perfecto: seguir en el infinito no lo regala")

	# ---- guardado
	J.pagado = 60
	J.mesas_volcadas = 0
	var datos: Dictionary = J.volcar()
	J.pagado = 0
	J.restaurar(datos)
	_ok(J.pagado == 60 and J.mesas_volcadas == 0, "los contadores se guardan con la partida")
	for campo in ["pagado", "mesas_volcadas", "golpes_piso"]:
		datos.erase(campo)
	J.restaurar(datos)
	_ok(J.mesas_volcadas > 0 and J.golpes_piso == -1, "una partida de antes no regala ninguno")

	P.contadores = copia
	print("FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)


func _entrar_jefe(fila: Array) -> void:
	m._horda.limpiar()
	J.cartas = fila
	m._sala_t = 99.0
	m.actual = {"pos": Vector2i(50, 50), "tipo": JEFE, "semilla": 5, "limpia": false, "visitada": true}
	m._empezar_jefe()


## Juega a un color hasta que la primera tirada sea la que se busca (la semilla de la sala manda).
func _ruleta(A, gana: bool) -> void:
	var antes := int(P.contadores.get("ruleta_seguidas", 0))
	for s in 400:
		P.contadores["ruleta_seguidas"] = antes
		var llevaba: bool = P.logros.has("bola_amanada")
		J.oro = 100
		var r: Dictionary = A.jugar_ruleta({"semilla": s}, "rojo", 5)
		if r.ok and bool(r.gana) == gana:
			return
		if not llevaba:
			P.logros.erase("bola_amanada")


func _acertar_ruleta(A) -> void:
	_ruleta(A, true)


func _fallar_ruleta(A) -> void:
	_ruleta(A, false)
