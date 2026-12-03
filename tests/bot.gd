extends "res://tests/base.gd"
## Juega partidas enteras cruzando las puertas de verdad.
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot.gd -- modo=invencible partidas=1
##   godot --headless --fixed-fps 60 --path . -s res://tests/bot.gd -- modo=normal partidas=20
##   modo=extremo o modo=imposible: un golpe y fuera. mesa=N para la dificultad de mesa.
##   coop=1: cooperativo, con un J2 en el "mando 1" (eventos de stick inventados) que también
##   esquiva, rueda y lanza órdagos. desfile=1: el desfile de jefes. pisos=N para en cuanto llega al piso N+1.
## Con capturas=DIRECTORIO guarda imágenes (necesita pantalla).
##   cinematica=1: con la presentación de los jefes, como en el juego (las pruebas la apagan).
##   caos=1: pausa y reanuda a ratos, sobre todo al cruzar puertas y en plena presentación,
##   para buscar estados de los que el juego no sale (el bot lo cuenta como sala interminable
##   o puerta que no se cruza). semilla=N fija el azar del caos. mirar=1: sin tocar nada mientras
##   sale la presentación (si no, la primera tecla la salta).

# Mismos valores que Recogible.Clase: nombrar esa clase aquí la compilaría antes que los autoloads.
const CARTA := 2
const COFRE := 3
const ARTICULO := 5
const OBJETO := 6
const TIPO_EVENTO := 5
const BOTE := 9
const COBRAR_DESDE := 4  # el bot deja correr el Bote hasta la carta

var m
var J: Node
var _args := {}
var _visitadas := {}
var _capturas := ""
var _tomadas := {}
var _pulsadas := {}
var _partida := 0
var _salas_t: Array = []  # lo que tarda en limpiarse cada sala normal
var _todas_t: Array = []
var _golpes := {"contacto": 0, "bala": 0, "otro": 0}  # qué te ha dado, en todas las partidas
var _peligro := "otro"  # lo que tenía encima en el último fotograma (si el golpe mata, ya no está)
var _coop := false
var _stick := Vector2(9, 9)  # lo último que se mandó al stick del J2 (para no repetir eventos)
var _caos := RandomNumberGenerator.new()
var _caos_pausa := 0  # fotogramas que le quedan a la pausa que ha puesto el caos (0: ninguna)
var _caos_veces := {"puerta": 0, "presentacion": 0, "otra": 0}
const MANDO_J2 := 1
const MENU_PAUSA := 2  # Menu.Vista.PAUSA (nombrar Menu aquí la compilaría antes que los autoloads)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		_args[t[0]] = t[1]
	_capturas = _args.get("capturas", "")
	if _args.get("caos", "0") == "1":
		_caos.seed = int(_args.get("semilla", str(randi())))
		print("caos con semilla ", _caos.seed)
		physics_frame.connect(_hacer_caos)
	Engine.max_physics_steps_per_frame = 64
	Engine.time_scale = 1.0
	_correr.call_deferred()


func _correr() -> void:
	J = root.get_node("Juego")
	var partidas := int(_args.get("partidas", "1"))
	var invencible: bool = _args.get("modo", "invencible") == "invencible"
	var victorias := 0
	var informe: Array = []
	var pisos := {}
	var bajas := 0.0
	var tiempo := 0.0
	for n in partidas:
		var res: Dictionary = await _jugar(invencible)
		if res.gana:
			victorias += 1
		informe.append(res)
		pisos[res.salas] = int(pisos.get(res.salas, 0)) + 1
		bajas += res.muertos
		tiempo += res.t
		print("partida %d: %s vida=%d oro=%d cartas=%s total=%d muertos=%d piso=%d en=%s objetos=%d ordagos=%d t=%d ronda=%d bps=%.2f roces=%d desatados=%d propinas=%d/%d" % [
			n, "GANA" if res.gana else ("para (pisos=%s)" % _args.pisos if _parar_por_pisos() else "pierde"), res.vida, res.oro, res.cartas, res.total, res.muertos, res.salas, res.donde, res.objetos, res.ordagos,
			res.t, res.ronda, res.muertos / maxf(res.t, 1.0), res.roces, res.desatados, res.propinas, _salas_t.size()])
		_todas_t += _salas_t
	var claves: Array = pisos.keys()
	claves.sort()
	_todas_t.sort()
	var mediana: float = _todas_t[_todas_t.size() / 2] if not _todas_t.is_empty() else 0.0
	print("PISOS %s  BAJAS/SEG %.2f  SALA_MEDIANA %.1fs" % [", ".join(claves.map(func(k): return "%d:%d" % [k, pisos[k]])), bajas / maxf(tiempo, 1.0), mediana])
	print("GOLPES contacto=%d bala=%d otro=%d" % [_golpes.contacto, _golpes.bala, _golpes.otro])
	print("VICTORIAS %d/%d" % [victorias, partidas])
	if _args.get("caos", "0") == "1":
		print("CAOS pausas al cruzar puerta=%d en la presentación=%d otras=%d (fotogramas de presentación: %d)" % [
				_caos_veces.puerta, _caos_veces.presentacion, _caos_veces.otra, _caos_veces.get("fotogramas_presentacion", 0)])
	await _soltar_audio()
	quit()


func _jugar(invencible: bool) -> Dictionary:
	if m != null:
		m.queue_free()
		await process_frame
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await physics_frame
	await _captura("portada")
	m._pantalla.visible = false
	m._menu.cerrar()
	var ids: Array = ["tahur", "borracho", "crupier", "heredera", "mago", "guarda"]
	var modo: String = _args.get("modo", "invencible")
	_coop = _args.get("coop", "0") == "1"
	if _coop:
		# El J1 con el teclado (WASD) y el J2 con el mando 1: así se prueba que cada uno mueve al suyo.
		m._coop_cfg = {"personaje2": ids[(_partida + 1) % ids.size()], "entrada1": -1, "entrada2": MANDO_J2}
	if _args.get("cinematica", "0") == "1":
		J.cinematica_jefe = true  # Juego la apaga al ver "-s" en la línea de órdenes
	m.empezar_partida(ids[_partida % ids.size()], int(_args.get("mesa", "0")), modo == "extremo", modo == "imposible", _args.get("desfile", "0") == "1")
	_salas_t = []
	var P = load("res://scripts/progreso.gd")
	var antes := {}
	for clave in ["roces", "desatados", "propinas"]:
		antes[clave] = int(P.contadores.get(clave, 0))
	_partida += 1
	m.jugador.invulnerable = invencible
	m.jugador.golpeado.connect(_al_golpe)
	if _coop:
		m.jugador2.invulnerable = invencible
	_visitadas = {GeneradorMazmorra.INICIO: true}
	await _esperar(5)
	await _captura("inicio")
	while not _acabada():
		_visitadas = {GeneradorMazmorra.INICIO: true}
		await _recorrer(GeneradorMazmorra.INICIO, Vector2i.ZERO)
	var plan := Combo.resolver(J.cartas)
	# Dónde cae: en el jefe o en la sala normal número N del piso.
	var donde: String = "jefe" if m.actual.get("tipo") == GeneradorMazmorra.Tipo.JEFE else "sala%d" % m._salas_limpiadas
	if _coop:
		print("COOP: J2 %s vida=%d/%d piso=%d caidas_j2_vistas=%d" % [J.personaje2, J.vida2, J.vida_max2, J.piso, _caidas_j2])
	return {"gana": J.vida > 0 and not _parar_por_pisos(), "vida": J.vida, "oro": J.oro, "donde": "-" if J.vida > 0 else donde,
		"cartas": ",".join(J.cartas), "total": plan.total, "ronda": J.ronda, "muertos": J.enemigos_eliminados, "salas": J.piso, "objetos": J.objetos.size(),
		"ordagos": J.ordagos, "t": J.tiempo_partida,
		"roces": int(P.contadores.get("roces", 0)) - antes.roces,
		"desatados": int(P.contadores.get("desatados", 0)) - antes.desatados,
		"propinas": int(P.contadores.get("propinas", 0)) - antes.propinas}


## Al recibir un golpe, lo que había encima: un enemigo, una bala, o una zona/explosión.
func _al_golpe() -> void:
	var que := _que_hay_encima(m.jugador.position, 6.0, 9.0)
	_golpes[_peligro if que == "otro" else que] += 1


func _que_hay_encima(yo: Vector2, radio_enemigo: float, radio_bala: float) -> String:
	if not m._horda.en_radio(yo, radio_enemigo).is_empty():
		return "contacto"
	if m._ataques.balas_enemigas_cerca(yo, radio_bala) > 0:
		return "bala"
	return "otro"


func _acabada() -> bool:
	return m._pantalla.visible or _parar_por_pisos()


func _parar_por_pisos() -> bool:
	return _args.has("pisos") and J.piso > int(_args.pisos)


## Recorre el árbol de salas. El jefe se deja para el final.
func _recorrer(c: Vector2i, _desde: Vector2i) -> bool:
	if await _resolver_sala():
		return true
	var hijos: Array = []
	for d in GeneradorMazmorra.DIRECCIONES:
		var q: Vector2i = c + d
		if m.salas.has(q) and not _visitadas.has(q):
			hijos.append(d)
	hijos.sort_custom(func(a, b): return _lleva_al_jefe(c + a, c) and not _lleva_al_jefe(c + b, c) == false and false)
	var finales: Array = []
	for d in hijos:
		if _lleva_al_jefe(c + d, c):
			finales.append(d)
	for d in hijos:
		if not finales.has(d):
			finales.push_front(d)
	for d in finales:
		var q: Vector2i = c + d
		_visitadas[q] = true
		if await _cruzar(d):
			return true
		if await _recorrer(q, c):
			return true
		if await _cruzar(-d):
			return true
		if await _resolver_sala():
			return true
	return false


func _lleva_al_jefe(c: Vector2i, padre: Vector2i) -> bool:
	if m.salas[c].tipo == GeneradorMazmorra.Tipo.JEFE:
		return true
	for d in GeneradorMazmorra.DIRECCIONES:
		var q: Vector2i = c + d
		if q != padre and m.salas.has(q) and _lleva_al_jefe(q, c):
			return true
	return false


func _cruzar(d: Vector2i) -> bool:
	_soltar_teclas()
	var destino: Vector2i = m.actual.pos + d
	m.jugador.position = Sala.HUECOS[d].get_center() + Vector2(d) * 8.0
	for _i in 200:
		await physics_frame
		if _acabada():
			return true
		if m.actual.pos == destino and not m._cambiando_sala:
			await _esperar(3)
			return false
		if m._selector.visible or m.sustituyendo():
			# Una carta que quedó en el suelo (la de un élite) se ha recogido de camino.
			await _atender_objetos()
		if m.actual.pos != destino and not m._cambiando_sala:
			m.jugador.position = Sala.HUECOS[d].get_center() + Vector2(d) * 8.0
	push_error("no se pudo cruzar la puerta %s en %s pausa=%s selector=%s sustituir=%s combate=%s cambiando=%s jugador=%s piso=%s tipo=%s limpia=%s abiertas=%s vecinas=%s vivos=%d oleadas=%d" % [d, m.actual.pos, paused, m._selector.visible, m.sustituyendo(), m.en_combate, m._cambiando_sala, m.jugador.position, J.piso,
		m.actual.tipo, m.actual.get("limpia"), m._sala.get("_puertas_abiertas"), m._sala.get("_vecinas").keys() if m._sala.get("_vecinas") is Dictionary else [], m._horda.enemigos.size(), m._oleadas.size()])
	quit(2)
	return true


func _resolver_sala() -> bool:
	if _args.has("traza"):
		print("sala ", m.actual.pos, " tipo ", m.actual.tipo, " pausa ", paused, " combate ", m.en_combate)
	var marcas := {GeneradorMazmorra.Tipo.TIENDA: "tienda", GeneradorMazmorra.Tipo.TESORO: "tesoro"}
	if marcas.has(m.actual.tipo):
		await _esperar(4)
		await _captura(marcas[m.actual.tipo])
	if m.actual.tipo == TIPO_EVENTO and not m.actual.get("evento_hecho", false):
		await _jugar_evento()
	var t := 0
	while m.en_combate:
		await physics_frame
		t += 1
		if _acabada():
			return true
		if m._selector.visible or m.sustituyendo():
			# La carta que suelta un élite se puede recoger en plena pelea.
			await _atender_objetos()
		_esquivar(t > 60 * 45)
		if _args.has("traza") and t % 600 == 0:
			print(m.actual.pos, " t=", t, " vivos=", m._horda.enemigos.size(), " oleadas=", m._oleadas.size(), " pausa=", paused, " jugador=", m.jugador.position, " motor=", m._motor.activo, " hijos_ataques=", m._ataques.get_child_count(), " e0=", m._horda.enemigos[0].vida if m._horda.enemigos.size()>0 else -1, " ", m._horda.enemigos[0]._nacer if m._horda.enemigos.size()>0 else -1, " ", m._horda.enemigos[0].position if m._horda.enemigos.size()>0 else Vector2.ZERO, " fps=", Engine.get_frames_per_second(), " efectos=", m._efectos.get_child_count(), " cola=", m._motor._cola.size(), " esp=", m._motor._espera)
		if t == 360:
			await _captura("combate" if m.actual.tipo != GeneradorMazmorra.Tipo.JEFE else "jefe")
		if not m.en_combate and m.actual.tipo == GeneradorMazmorra.Tipo.NORMAL and m.get("_sala_t") != null:
			_salas_t.append(m._sala_t)
		if t > 60 * 300:
			push_error("sala interminable en %s (piso %d, cierre %.1f): %s, jugador %s, columnas %s, cartas %s, cartas2 %s, enemigos %s" % [m.actual.pos, J.piso, J.cierre, m.actual.tipo, m.jugador.position, m._sala.solidos.size(), J.cartas, J.cartas2, m._horda.enemigos.map(func(e): return [e.tipo, e.position, e.activo(), e.rango, e.mods, e.vida, e.vida_max])])
			quit(3)
			return true
	_soltar_teclas()
	if _coop:
		_stick_j2(Vector2.ZERO)
		m.jugador2._pedida = 0.0
		m.jugador2._rodar_t = 0.0
		m.jugador2.velocity = Vector2.ZERO
		m.jugador2.position = m.jugador2.position.clamp(Vector2(40, 44), Vector2(600, 272))
	# Si la huida le ha dejado metido en el hueco de una puerta, al abrirse cruzaría solo
	# y el recorrido se descuadraría: se le aparta del borde.
	# Lo mismo con una voltereta pedida en el último momento: se anula.
	m.jugador._pedida = 0.0
	m.jugador._rodar_t = 0.0
	m.jugador.velocity = Vector2.ZERO
	m.jugador.position = m.jugador.position.clamp(Vector2(40, 44), Vector2(600, 272))
	await _esperar(70)
	for r in m._recogibles.get_children():
		if not is_instance_valid(r):
			continue
		if r.clase == COFRE and not m.actual.get(m._clave_cofre(int(r.datos.get("dueno", 0))), false):
			_dueno_de(r).position = r.position
			await _esperar(4)
			await _atender_objetos()
	await _atender_objetos()
	await _cobrar_bote()
	_ordenar_cartas()
	if m.actual.tipo == GeneradorMazmorra.Tipo.TIENDA:
		await _comprar()
	if (m.actual.tipo == GeneradorMazmorra.Tipo.JEFE or (J.desfile and J.ronda == 0)) and m.actual.limpia:
		m.jugador.position = Sala.CENTRO + Vector2(0, 60)
		await _esperar(10)
		m.jugador.position = Sala.CENTRO
		await _esperar(10)
		return true
	return _acabada()


func _jugar_evento() -> void:
	m.jugador.position = Sala.CENTRO
	await _esperar(4)
	await _captura("evento")
	var pasos := 0
	while m._panel.visible:
		pasos += 1
		if pasos > 6000:
			push_error("evento sin salida: %s" % m.actual.evento)
			quit(4)
			return
		m._panel.actuar_al_azar()
		await _esperar(5)
	m.jugador.position = Sala.CENTRO + Vector2(0, 80)
	await _esperar(3)
	await _atender_objetos()


func _cobrar_bote() -> void:
	if J.bote < COBRAR_DESDE:
		return
	for r in m._recogibles.get_children():
		if is_instance_valid(r) and r.clase == BOTE:
			m.jugador.position = r.position
			await _esperar(45)
			await _atender_objetos()


func _atender_objetos() -> void:
	for r in m._recogibles.get_children():
		if not is_instance_valid(r):
			continue
		if r.clase == CARTA or r.clase == OBJETO:
			_dueno_de(r).position = r.position
			await _esperar(3)
	await _esperar(4)
	if m._selector.visible:
		await _captura("selector")
		m._selector.elegida.emit(_mejor(m._selector._ids))
		await _esperar(2)
	if m.sustituyendo():
		await _captura("sustituir")
		# La fila que toca cambiar es la del titular (quien abrió el panel).
		var q: int = J.titular if _coop else 0
		var barra = m.barra_de(q)
		if barra == null:
			barra = m._barra
		var peor := _peor_ranura(q)
		if peor >= 0 and _valor(m._carta_pendiente) > _valor(J.cartas_de(q)[peor]):
			barra.sustitucion_elegida.emit(peor)
		if m.sustituyendo():
			barra.sustitucion_cancelada.emit()
		await _esperar(2)


## Quien tiene que ir a por eso: en pareja, el dueño del pedestal, la carta o el cofre.
func _dueno_de(r: Node) -> Node2D:
	if _coop and int(r.datos.get("dueno", 0)) == 1:
		return m.jugador2
	return m.jugador


func _valor(id: String) -> float:
	var c: Dictionary = CartasDB.CARTAS[id]
	return float(c.rareza) * 2.0 + (1.5 if c.tipo == CartasDB.Tipo.MULTIPLICADOR else (1.0 if c.tipo == CartasDB.Tipo.ATAQUE else 0.0))


func _mejor(ids: Array) -> String:
	var mejor: String = ids[0]
	for id in ids:
		if _valor(id) > _valor(mejor):
			mejor = id
	return mejor


func _peor_ranura(q := 0) -> int:
	var fila: Array = J.cartas_de(q)
	var peor := -1
	for i in fila.size():
		if peor == -1 or _valor(fila[i]) < _valor(fila[peor]):
			peor = i
	return peor


## Modificadores delante de cada ataque y multiplicadores al final.
func _ordenar_cartas() -> void:
	for q in (2 if _coop and J.coop else 1):
		_ordenar_fila(q)
	J.cartas_cambiadas.emit()


func _ordenar_fila(q: int) -> void:
	var mods: Array = []
	var ataques: Array = []
	var mults: Array = []
	var huecos := 0
	var finales := 0
	for id in J.cartas_de(q):
		if id == "":
			huecos += 1
			continue
		if id == "all_in":  # solo cuenta en la última ranura, con la fila llena
			finales += 1
			continue
		match CartasDB.CARTAS[id].tipo:
			CartasDB.Tipo.MODIFICADOR: mods.append(id)
			CartasDB.Tipo.ATAQUE: ataques.append(id)
			CartasDB.Tipo.MULTIPLICADOR: mults.append(id)
	var fila: Array = []
	for a in ataques:
		if not mods.is_empty():
			fila.append(mods.pop_front())
		fila.append(a)
	fila = mods + fila + mults
	for _i in finales:
		fila.append("all_in")
	for _i in huecos:
		fila.append("")
	J.cartas_de(q).assign(fila)


func _comprar() -> void:
	for r in m._recogibles.get_children():
		if not is_instance_valid(r) or r.clase != ARTICULO or r.is_queued_for_deletion() or r.datos.id == "_rebarajar":
			continue
		var dueno := int(r.datos.get("dueno", 0)) if _coop else 0
		if J.oro_de(dueno) >= int(r.datos.precio):
			var quien := _dueno_de(r)
			quien.position = r.position
			m.comprar(r, quien)
			await _esperar(2)
			await _atender_objetos()


func _esquivar(perseguir := false) -> void:
	var yo: Vector2 = m.jugador.position
	_peligro = _que_hay_encima(m.jugador.position, 12.0, 16.0)
	var huida := Vector2.ZERO
	for e in m._horda.en_radio(yo, 90.0):
		var d: Vector2 = yo - e.position
		huida += d / maxf(d.length_squared(), 1.0)
	# Las marcas de nacimiento se ven en el suelo: como una persona, no se queda al lado.
	for pendiente in m._por_nacer:
		var d: Vector2 = yo - pendiente[2]
		if d.length_squared() < 70.0 * 70.0:
			huida += d / maxf(d.length_squared(), 1.0) * 0.7
	huida += (Sala.CENTRO - yo) * 0.00006
	var cerca: Array = m._horda.en_radio(yo, 90.0)
	if cerca.is_empty() or perseguir:
		var lista: Array = m._horda.mas_cercanos(yo, 1)
		if not lista.is_empty():
			huida = (lista[0].position - yo).normalized()
	_pulsar(KEY_D, huida.x > 0.002)
	_pulsar(KEY_A, huida.x < -0.002)
	_pulsar(KEY_S, huida.y > 0.002)
	_pulsar(KEY_W, huida.y < -0.002)
	# Como una persona: rueda de vez en cuando con enemigos cerca, y si se ve
	# rodeado de balas, tira un órdago. Así la voltereta y el órdago también se prueban.
	if not cerca.is_empty() and randf() < 0.03:
		m.jugador.pedir_voltereta()
	if J.ordagos > 0 and randf() < 0.05 and m._ataques.balas_enemigas_cerca(yo, 40.0) >= 5:
		m.lanzar_ordago()
	# Al límite (o en extremo, donde siempre lo está) se tira de órdago antes, como haría cualquiera.
	elif J.ordagos > 0 and (J.al_limite() or J.extremo) and randf() < 0.2 \
			and (m._ataques.balas_enemigas_cerca(yo, 28.0) >= 3 or not m._horda.en_radio(yo, 16.0).is_empty()):
		m.lanzar_ordago()
	if _coop:
		_esquivar_j2(perseguir)


var _caidas_j2 := 0
var _j2_caido_antes := false


## El J2 con su "mando": se mueve con el stick (eventos de verdad del dispositivo 1), rueda
## con A y lanza órdagos con X. Si el otro está en el suelo, va a levantarlo.
func _esquivar_j2(perseguir: bool) -> void:
	var j2 = m.jugador2
	if j2 == null:
		return
	if j2.caido and not _j2_caido_antes:
		_caidas_j2 += 1
	_j2_caido_antes = j2.caido
	var yo: Vector2 = j2.position
	var huida := Vector2.ZERO
	if m.jugador.caido:
		huida = (m.jugador.position - yo) * 0.01
	else:
		for e in m._horda.en_radio(yo, 90.0):
			var d: Vector2 = yo - e.position
			huida += d / maxf(d.length_squared(), 1.0)
		huida += (Sala.CENTRO - yo) * 0.00006
		var cerca: Array = m._horda.en_radio(yo, 90.0)
		var quedan: int = m._horda.enemigos.size() + m._por_nacer.size()
		if cerca.is_empty() or perseguir:
			var lista: Array = m._horda.mas_cercanos(yo, 1)
			if not lista.is_empty():
				huida = (lista[0].position - yo).normalized()
		if (perseguir or quedan <= 2) and not m._horda.enemigos.is_empty():
			# Lo que haría un compañero: rodear al último por la espalda (el escudo mira al J1).
			var e = m._horda.mas_cercanos(m.jugador.position, 1)
			if not e.is_empty():
				var detras: Vector2 = e[0].position + (e[0].position - m.jugador.position).normalized() * 18.0
				huida = (detras - yo).normalized()
		if not cerca.is_empty() and randf() < 0.03:
			_boton_j2(JOY_BUTTON_A)
		if J.ordagos > 0 and randf() < 0.05 and m._ataques.balas_enemigas_cerca(yo, 40.0) >= 5:
			_boton_j2(JOY_BUTTON_X)
	_stick_j2(huida.normalized() if huida.length() > 0.002 else Vector2.ZERO)


func _stick_j2(v: Vector2) -> void:
	v = (v * 4.0).round() / 4.0  # pocos valores: no hace falta un evento por fotograma
	if v == _stick:
		return
	_stick = v
	for eje in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var e := InputEventJoypadMotion.new()
		e.device = MANDO_J2
		e.axis = eje
		e.axis_value = v.x if eje == JOY_AXIS_LEFT_X else v.y
		Input.parse_input_event(e)


func _boton_j2(boton: int) -> void:
	if _mirando():
		return
	for pulsado in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = MANDO_J2
		e.button_index = boton
		e.pressed = pulsado
		Input.parse_input_event(e)


func _pulsar(tecla: Key, si: bool) -> void:
	if _pulsadas.get(tecla, false) == si or _mirando():
		return
	_pulsadas[tecla] = si
	var e := InputEventKey.new()
	e.physical_keycode = tecla
	e.pressed = si
	Input.parse_input_event(e)


func _soltar_teclas() -> void:
	for t in [KEY_W, KEY_A, KEY_S, KEY_D]:
		_pulsar(t, false)


func _esperar(n: int) -> void:
	for _i in n:
		await physics_frame


func _captura(nombre: String) -> void:
	if _capturas == "" or _tomadas.has(nombre):
		return
	_tomadas[nombre] = true
	var escala := Engine.time_scale
	Engine.time_scale = 1.0
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [_capturas, nombre])
	Engine.time_scale = escala


## caos=1: en cada fotograma, a veces, la pausa del menú (la de Start o Esc) y al rato se
## reanuda como con CONTINUAR. Donde más pausa es donde el juego espera algo: el fundido de
## una puerta y la presentación del jefe.
func _hacer_caos() -> void:
	if m == null or not is_instance_valid(m) or not m.is_inside_tree():
		return
	if m._cinematica != null and m._cinematica.en_curso():
		_caos_veces["fotogramas_presentacion"] = int(_caos_veces.get("fotogramas_presentacion", 0)) + 1
	if _caos_pausa > 0:
		_caos_pausa -= 1
		# Se reanuda como CONTINUAR, y solo si lo que hay abierto es la pausa que ha puesto el caos.
		if _caos_pausa == 0 and paused and m._menu.visible and m._menu._vista == MENU_PAUSA:
			m._menu.cerrar()
			m._reanudar()
		return
	if paused:
		return  # una pausa del propio juego (selector, panel...): esa la lleva el bot
	var momento := "otra"
	var prob := 0.002
	if m._cambiando_sala:
		momento = "puerta"
		prob = 0.5
	elif m._cinematica != null and m._cinematica.en_curso():
		momento = "presentacion"
		prob = 0.05
	if _caos.randf() < prob:
		m.quizas_pausar()
		if paused:
			_caos_veces[momento] += 1
			_caos_pausa = _caos.randi_range(1, 20)


## mirar=1: mientras sale la presentación del jefe, el bot no toca nada (cualquier tecla la salta).
## Tampoco mientras dura una pausa del caos: con el menú de pausa abierto, sus teclas y la A del J2
## elegirían opciones del menú (PORTADA, por ejemplo), y eso ya no sería caos sino otra partida.
func _mirando() -> bool:
	if _caos_pausa > 0:
		return true
	return (_args.get("mirar", "0") == "1" and m != null and is_instance_valid(m)
			and m._cinematica != null and m._cinematica.en_curso())
