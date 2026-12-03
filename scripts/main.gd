# gdlint: ignore=max-public-methods
# gdlint: disable=max-file-lines
# Excepciones de gdlint: main.gd orquesta la escena de juego (salas, combate, tienda, cooperativo).
# Partirlo es deuda técnica anotada en docs/tecnico/arquitectura.md.
extends Node2D
## Une todas las piezas y lleva el hilo de la partida, sala a sala.

const TIPO := GeneradorMazmorra.Tipo
const ARTICULO_CORAZON := "_corazon"
const ARTICULO_RANURA := "_ranura"
const ARTICULO_REBARAJAR := "_rebarajar"
const ARTICULO_ORDAGO := "_ordago"
const PREFIJO_OBJETO := "obj:"
const PRECIO_REBARAJAR := 6
const PRECIO_ORDAGO := 20
# El órdago: empuja a todos desde ti, los aturde y te deja un respiro.
const ORDAGO_EMPUJE := 520.0
const ORDAGO_ATURDIR := 1.3
const ORDAGO_RESPIRO := 0.6
# Ritmo de las oleadas: se solapan sin esperar a que la sala se vacíe
# (ronda 1: 0,2 s la primera, 4,5 s entre ellas y con 3 vivos).
const PRIMERA_OLEADA := 0.05
# Las oleadas entran por porcentaje: cuando has matado la parte que pide el perfil de la
# sala (Director). ENTRE_OLEADAS es solo el tope: si tardas más que eso, entra igual.
const ENTRE_OLEADAS := 4.5
const CAMPANA_SEG := 1.0  # la Campana: lo que tardan en reaccionar los que nacen
## Hora de cerrar: los segundos que aguanta la última oleada antes de que la casa se canse, y
## lo que sube cada segundo el daño que reciben (los vampíricos, además, dejan de curar).
const CIERRE_ESPERA := 45.0
const CIERRE_RITMO := 0.06
# Logros secretos: los segundos para tumbar al Pez y al Dueño, y las cartas con las que llegar a él.
const PEZ_VOLADOR := 10.0
const CASA_PIERDE := 20.0
const MANO_VACIA := 2
const ULTIMOS := 4  # cuando quedan estos y no viene nadie más, se desesperan
const OLEADA_MINIMO := 0.9  # aunque queden pocos, una oleada no pisa a la anterior antes de esto
# Nacen cerca de ti, pero antes se marca el sitio en el suelo.
const AVISO_NACER := 0.4
const AVISO_PRIMERA := 0.3  # la primera oleada avisa más: acabas de cruzar la puerta
const AVISO_EXTREMO := 0.15  # donde un golpe mata, un pelín más de margen
const ESCALONADO_NACER := 0.035  # cada uno de la oleada sale un pelín después del anterior
const NACER_CERCA := 60.0
const NACER_CERCA_EXTREMO := 95.0
const NACER_LEJOS := 175.0
# Más enemigos y menos duros que en la ronda 1 (x1,0 de presupuesto y de vida): mueren antes, vienen más.
const VIDA_ENEMIGOS := 0.85  # hardcore: antes 0,66
const PRESUPUESTO_EXTRA := 1.8  # hardcore: antes 1,35
# Propina por rapidez: limpiar la sala antes de este tiempo da monedas (hay que ir a por ellos).
const PROPINA_BASE := 2.5
const PROPINA_POR_OLEADA := 1.4
const PROPINA_DOBLE := 0.7  # por debajo de esta parte del tiempo, el doble
# Bajas encadenadas: tantas en tan poco tiempo cuentan como remate.
const CADENA_VENTANA := 0.6
const CADENA_REMATE := 5
# Los que al morir paran el tiempo un instante: se nota que eran duros.
const ENEMIGOS_GORDOS := ["ficha_grande", "portero", "maton", "cubilete", "reina", "joker"]
const COLOR_CRITICO := Color8(247, 198, 74)
const COLOR_FIEBRE := Color8(240, 129, 60)
const COLOR_LIMITE := Color8(214, 61, 79)
const VIDA_JEFE_EXTREMO := 3.0
const VIDA_JEFE_NORMAL := 2.0  # hardcore: antes 1,4
# Los rangos (raro y élite) y su probabilidad viven en Enemigo (prob_rangos, tirar_rango).
# El botín garantizado de un élite: una tirada, carta o corazón (si no, solo sus monedas).
const BOTIN_ELITE_CARTA := 0.2
const BOTIN_ELITE_CORAZON := 0.3
const PRESUPUESTO_MAX := 320
const TINTE_PISO := [Color.WHITE, Color(0.8, 0.9, 1.1), Color(0.8, 1.05, 0.85), Color(1.1, 0.9, 0.75),
		Color(1.15, 0.75, 0.8)]
# tipo, coste en el presupuesto, piso mínimo, salas limpiadas mínimas, peso
const CATALOGO := [
	["ficha", 1, 1, 0, 50.0],
	["dado", 1, 1, 0, 30.0],
	["naipe", 2, 1, 1, 22.0],
	["sota", 3, 1, 2, 16.0],
	["ficha_grande", 4, 1, 4, 12.0],
	["joker", 4, 2, 0, 12.0],
	["cubilete", 5, 2, 2, 10.0],
	["portero", 6, 3, 0, 10.0],
	["ficha_oro", 2, 1, 3, 3.0],
	["camara", 3, 1, 3, 9.0],
	["ratero", 2, 1, 2, 10.0],
	["dado_bomba", 3, 2, 0, 12.0],
	["reina", 5, 3, 0, 8.0],
	["crupier", 3, 1, 3, 12.0],
	["maton", 5, 2, 0, 10.0],
	["botones", 4, 2, 0, 10.0],
]
const PRECIO_CORAZON := 18
const FUNDIDO_IDA := 0.05  # s: el fundido a negro al cruzar una puerta
const PRECIO_RANURA := 25
const MAX_ENEMIGOS := 105  # antes 90; los que esperan a nacer también cuentan
# Cooperativo local: dos jugadores en la misma sala.
const COOP_PRESUPUESTO := 1.7  # enemigos por sala
const COOP_VIDA_JEFE := 1.8
const VIDA_JEFE_DESFILE := 1.4
const CURA_DESFILE := 4  # dos corazones entre jefe y jefe
const COOP_VIDA_ENEMIGOS := 1.15
const COOP_ELITES := 1.6  # más élites en pareja
const COOP_ULTIMOS := 6  # se desesperan antes: hay más gente a la que perseguir
const REANIMAR_SEG := 3.0  # lo que hay que quedarse al lado del caído para levantarlo
const REANIMAR_RADIO := 24.0
const REANIMAR_VIDA := 2  # se levanta con un corazón
const VIDA_AL_LIMPIAR := 1  # y si nadie lo levanta, vuelve con medio al limpiar la sala
## Cada jugador tiene su inventario: las monedas de enemigo y jefe se reparten por turnos
## (cada una es de uno, teñida de su color) y la tienda es entera para cada uno.
const COOP_MONEDAS_REPARTIDAS := true

## Dónde va el "J1"/"J2" en cada cosa con dueño (en lo demás, debajo).
const POS_DUENO := {Recogible.Clase.ARTICULO: Vector2(-23, 3), Recogible.Clase.OBJETO: Vector2(-5, 13),
	Recogible.Clase.CARTA: Vector2(-5, 22), Recogible.Clase.COFRE: Vector2(-5, 9)}

var jugador: CharacterBody2D
## Todos los jugadores: [jugador] o, en cooperativo, [jugador, jugador2]. Horda y Ataques
## comparten esta misma lista.
var jugadores: Array = []
var jugador2: CharacterBody2D = null
var salas: Dictionary = {}
var actual: Dictionary = {}
## Se copia en Juego.en_combate para que la música y los efectos lo sepan.
var en_combate := false:
	set(valor):
		en_combate = valor
		Juego.en_combate = valor
## Cooperativo online, en el invitado: el anfitrión dice que tiene algo que comprar o jugar al lado.
var a_mano_espejo := false

var _coop_cfg: Dictionary = {}  # lo que eligió la selección: personaje2, entrada1, entrada2
var _dueno_panel: Node2D = null  # en cooperativo, quién maneja el panel abierto
var _espera_j2: Dictionary = {}  # al continuar una partida cooperativa, esperando al J2
var _letrero_coop: Label

var _oleadas: Array = []
var _oleada_t := 0.0
var _oleadas_total := 0
var _plan: Dictionary = {}  # el plan procedural de la sala (Director.plan_sala)
var _elites: Array = []  # por oleada, el rango de cada enemigo: [rango, modificadores] (se decide al planear la sala)
var _oleada_base := 0  # los que había vivos justo al soltar la última oleada
var _sala_previstos := 0  # enemigos que trae la sala entre todas las oleadas
var _sala_bajas := 0
var _golpes_sala := 0
var _por_nacer: Array = []  # [tiempo, tipo, posición, vida, rango, modificadores] de los que aún se están avisando
var _sala_t := 0.0  # cronómetro de la propina
var _sangria_t: Array = [0.0, 0.0]  # el Borracho: lo que falta para la siguiente moneda
var _cierre_t := 0.0  # lo que lleva la última oleada ya dentro (ver CIERRE_ESPERA)
var _propina_t := 0.0  # lo que hay para cobrarla; 0 = ya no hay propina
var _cadena := 0
var _cadena_t := 0.0
var _limite_avisado := false
var _crono: Label
var _salas_limpiadas := 0  # en este piso
var _sin_golpes := true
var _favorito := ""
var _ordago_en_sala := false  # para el logro de vencer a un jefe sin gastar ninguno
var _cartel_tween: Tween
var _sonido: Sonido
var _seleccion: Seleccion
var _coleccion: Coleccion
var _panel: PanelEvento
var _tactiles: ControlesTactiles
var _rotulo: RotuloDueno
var _epilogo: Epilogo
var _logros: PantallaLogros
var _reto: PantallaReto
var _online: Online  # la tabla mundial; sin online.cfg no hace nada ni se ve
var _plataforma: Plataforma  # Steam, si está
var _subtitulos: Subtitulos
var _red: Red  # el cable del cooperativo online; sin relé configurado, apagado
var _pareja: Pareja  # la partida online: qué se cuentan el anfitrión y el invitado
var _sala_online: PantallaSala  # el vestíbulo
var _prob_carta := 0.55
var _cambiando_sala := false
var _carta_pendiente := ""
var _hint_tienda := ""
var _articulo_mostrado := ["", ""]  # por jugador: el último artículo señalado
var _motor2: MotorCartas  # la fila del J2 (cooperativo)
var _barra2: BarraCartas
var _sustituyendo := -1  # a quién le toca cambiar carta (-1: nadie; si no, el titular)
var _turno_botin := 0  # a quién le toca la siguiente moneda o carta de élite
var _info := [{}, {}]  # lo que señala cada jugador fuera de su fila
var _jugo: Jugo
var _lenta_hecha := false  # la cámara lenta de la última baja, una vez por sala
var _hint_mesa := ""
var _panel_apuestas: PanelApuestas
var _hint_maquina := ""
var _cinematica: CinematicaJefe
var _peleas_jefe := 0  # cuenta las peleas de jefe: la que espera a su presentación sabe si sigue siendo ella

@onready var _mundo: Node2D = $Mundo
@onready var _sala: Sala = $Mundo/Sala
@onready var _recogibles: Node2D = $Mundo/Recogibles
@onready var _horda: Horda = $Mundo/Horda
@onready var _ataques: Ataques = $Mundo/Ataques
@onready var _efectos: Node2D = $Mundo/Efectos
@onready var _motor: MotorCartas = $Motor
@onready var _barra: BarraCartas = $UI/Barra
@onready var _hud: Hud = $UI/Hud
@onready var _selector: Selector = $UI/Selector
@onready var _pantalla: Pantalla = $UI/Pantalla
@onready var _fundido: ColorRect = $UI/Fundido
@onready var _aviso: Label = $UI/Aviso
@onready var _menu: Menu = $UI/Menu
@onready var _cartel: Label = $UI/Cartel
@onready var _cartel_sub: Label = $UI/CartelSub


func _ready() -> void:
	jugador = $Mundo/Player
	jugadores.append(jugador)
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	_motor.process_mode = Node.PROCESS_MODE_PAUSABLE
	_horda.jugador = jugador
	_horda.jugadores = jugadores
	_ataques.jugadores = jugadores
	_horda.ataques = _ataques
	_horda.sala = _sala
	_ataques.horda = _horda
	_ataques.jugador = jugador
	jugador.sala = _sala
	jugador.horda = _horda
	jugador.ataques = _ataques
	_motor.ataques = _ataques
	_hud.horda = _horda
	_hud.barra = _barra
	_cartel.add_theme_font_override("font", Juego.fuente_grande)
	_cartel.add_theme_font_size_override("font_size", 16)
	_crear_segunda_fila()
	_crear_jugo()
	_horda.enemigo_muerto.connect(_al_morir_enemigo)
	_horda.rango_muerto.connect(_al_morir_rango)
	_horda.danio_hecho.connect(_texto_danio)
	_ataques.explosion_hecha.connect(sacudir.bind(2.0))
	jugador.golpeado.connect(_al_golpear_jugador.bind(jugador))
	_selector.elegida.connect(_al_elegir_carta)
	_selector.saltada.connect(_cerrar_selector)
	_pantalla.aceptada.connect(_al_cerrar_final)
	_pantalla.seguir_infinito.connect(_seguir_infinito)
	_pantalla.otra_mano.connect(_otra_mano)
	_menu.continuar.connect(_reanudar)
	_menu.ir_a_portada.connect(_ir_al_menu)
	_crear_pantallas_extra()
	_cinematica = CinematicaJefe.new()
	add_child(_cinematica)
	Input.joy_connection_changed.connect(_al_cambiar_mando)
	get_tree().paused = true
	_menu.abrir_principal()
	Sonido.musica("menu")


func _crear_pantallas_extra() -> void:
	_sonido = Sonido.new()
	add_child(_sonido)
	_subtitulos = Subtitulos.new()
	$UI.add_child(_subtitulos)
	$UI.move_child(_subtitulos, _pantalla.get_index())  # debajo de la pantalla final y del menú
	_seleccion = Seleccion.new()
	_coleccion = Coleccion.new()
	_panel = PanelEvento.new()
	_tactiles = ControlesTactiles.new()
	_tactiles.principal = self
	get_tree().quit_on_go_back = false
	_logros = PantallaLogros.new()
	_reto = PantallaReto.new()
	_online = Online.new()
	add_child(_online)
	_plataforma = Plataforma.new()
	add_child(_plataforma)
	_plataforma.superposicion.connect(_al_cambiar_superposicion)
	_reto.online = _online
	_crear_online()
	_rotulo = RotuloDueno.new()
	$UI.add_child(_rotulo)
	$UI.move_child(_rotulo, _cartel.get_index())
	_epilogo = Epilogo.new()
	_epilogo.terminado.connect(func() -> void: _pantalla.mostrar_final(true, true))
	for pantalla in [_epilogo, _tactiles, _panel, _seleccion, _coleccion, _logros, _reto, _sala_online]:
		$UI.add_child(pantalla)
	$UI.move_child(_tactiles, _menu.get_index())
	_menu.jugar.connect(_seleccion.abrir)
	_menu.ver_coleccion.connect(_coleccion.abrir)
	_seleccion.elegido.connect(_al_elegir_personaje)
	_seleccion.atras.connect(_al_volver_de_seleccion)
	_coleccion.atras.connect(_menu.abrir_principal)
	_panel.cerrado.connect(_al_cerrar_evento)
	_menu.ver_logros.connect(_logros.abrir)
	_menu.ver_reto.connect(_reto.abrir)
	_menu.reanudar.connect(continuar_partida)
	_logros.atras.connect(_menu.abrir_principal)
	_reto.atras.connect(_menu.abrir_principal)
	_reto.jugar_reto.connect(empezar_reto)
	Juego.logro_obtenido.connect(_hud.avisar_logro)
	Juego.transformacion_obtenida.connect(_al_transformarse)
	Juego.a_un_paso.connect(_al_quedar_a_un_paso)
	# La sala de apuestas: su panel va encima de todo, como el de los eventos.
	_panel_apuestas = PanelApuestas.new()
	$UI.add_child(_panel_apuestas)
	_panel_apuestas.cerrado.connect(_al_cerrar_apuestas)
	_panel_apuestas.jugada.connect(_guardar_punto)
	_crear_letrero_coop()


## La sensación de cada golpe y las mecánicas nuevas (voltereta, órdago, mesas, fiebre).
func _crear_jugo() -> void:
	_jugo = Jugo.new()
	_mundo.add_child(_jugo)
	_jugo.preparar(_mundo, $UI, jugador)
	_ataques.disparo.connect(_jugo.al_disparar)
	_ataques.impacto.connect(_jugo.al_impactar)
	_ataques.explosion_en.connect(_jugo.al_explotar)
	jugador.voltereta.connect(_jugo.al_rodar.bind(jugador))
	jugador.por_los_pelos.connect(_al_rozar_bala)
	jugador.roce.connect(_al_rozar_sin_rodar)
	jugador.porrazo.connect(_al_dar_porrazo)
	Juego.mano_lista.connect(_al_tener_mano_lista)
	_sala.mesa_volcada.connect(_al_volcar_mesa)
	_sala.mesa_rota.connect(_al_romper_mesa)
	_sala.mesa_golpeada.connect(_al_golpear_mesa)
	Juego.fiebre_cambiada.connect(_al_cambiar_fiebre)
	Juego.desatado_cambiado.connect(_al_desatar)
	_crear_crono()


## El cronómetro de la propina: pequeño, abajo a la derecha, solo mientras se puede cobrar.
func _crear_crono() -> void:
	_crono = Label.new()
	_crono.position = Vector2(536, 289)
	_crono.size = Vector2(100, 10)
	_crono.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_crono.add_theme_color_override("font_color", COLOR_CRITICO)
	_crono.add_theme_color_override("font_outline_color", Color8(20, 16, 30))
	_crono.add_theme_constant_override("outline_size", 2)
	_crono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crono.visible = false
	$UI.add_child(_crono)
	$UI.move_child(_crono, _cartel.get_index())


func _ir_al_menu() -> void:
	var al_vestibulo := _pareja.al_ir_al_menu()  # con la sala online abierta se vuelve a ella
	_recoger_partida()
	if al_vestibulo:
		_menu.cerrar()
		_sala_online.abrir_en_sala()
	else:
		_menu.abrir_principal()
	Sonido.musica("menu")


## Nada luchando: ni enemigos, ni balas, ni filas de cartas disparando, ni crono.
func _parar_combate() -> void:
	en_combate = false
	if _cinematica != null:
		_cinematica.saltar()  # si queda una presentación a medias, no se queda tapando el final o el menú
	_por_nacer.clear()
	_crono.visible = false
	_parar_filas()
	_horda.limpiar()
	_ataques.limpiar()


## Lo que deja una partida al salir de ella: nada en la sala, nada en marcha y todo parado.
func _recoger_partida() -> void:
	_jugo.limpiar()
	_subtitulos.limpiar()
	_pantalla.visible = false
	_parar_combate()
	_selector.cerrar()
	_quitar_sustituir()
	_carta_pendiente = ""
	_hud.jefe_espejo = []
	_letrero_coop.visible = false
	# Un evento o una máquina a medias (en el invitado, el dibujo del anfitrión) no se queda
	# pintado encima del menú o del vestíbulo, y los paneles vuelven a funcionar en local.
	_panel.visible = false
	_panel_apuestas.visible = false
	_pareja.soltar_paneles()
	if not Juego.coop:
		_configurar_filas()
	get_tree().paused = true


func _al_cerrar_final() -> void:
	var era_reto: bool = Juego.diario and not Red.espejo
	_ir_al_menu()
	if era_reto:
		_menu.cerrar()
		_reto.abrir()


## OTRA MANO: la misma partida (personaje, mesa y modo) desde cero, sin pasar por el menú.
func _otra_mano() -> void:
	if _esperar_al_anfitrion():
		return
	var personaje: String = Juego.personaje
	var mesa: int = Juego.mesa
	var extremo: bool = Juego.extremo and not Juego.imposible
	var imposible: bool = Juego.imposible
	var desfile: bool = Juego.desfile
	if not Juego.coop:
		_coop_cfg = {}  # se acabó en solitario: la otra mano también
	_ir_al_menu()
	_menu.cerrar()
	empezar_partida(personaje, mesa, extremo, imposible, desfile)


## Tras ganar se sigue bajando con todo lo que llevabas.
func _seguir_infinito() -> void:
	if _esperar_al_anfitrion():
		return
	Juego.empezar_infinito()
	get_tree().paused = false
	Sonido.musica("piso")
	_bajar_piso()
	_aviso.text = Idioma.t("MODO INFINITO: CADA PISO ES PEOR QUE EL ANTERIOR.")


func _reanudar() -> void:
	_letrero_coop.visible = false
	get_tree().paused = false
	_pareja.avisar_pausa(false)


## Cada evento pasa por el mando: así se sabe si lo último que se ha tocado es el mando
## (las ayudas enseñan sus botones) o el teclado y el ratón.
func _input(evento: InputEvent) -> void:
	Mando.observar(evento)
	if Juego.tactil and Mando.activo and Mando.es_mando(evento):
		Juego.tactil = false  # un mando conectado al móvil: fuera los botones de la pantalla
	if not _espera_j2.is_empty():
		_mirar_espera_j2(evento)
		return
	if not get_tree().paused and _rotulo.evento(evento):
		get_viewport().set_input_as_handled()
		return
	if Juego.coop:
		_filtrar_panel(evento)


func _al_cambiar_mando(dispositivo: int, conectado: bool) -> void:
	if not conectado:
		Mando.olvidar(dispositivo)
		_mando_perdido(dispositivo)


## El botón "atrás" de Android hace de Esc.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		quizas_pausar()


func empezar_reto() -> void:
	# La semilla sale de la fecha (UTC): todo el mundo juega la misma mazmorra ese día.
	# El primer intento del día puntúa; los demás son de práctica.
	var fecha := Juego.fecha_hoy()
	var puntuable := Progreso.reto_puntuable(fecha)
	if puntuable:
		Progreso.empezar_reto_puntuable(fecha)
	Juego.nueva_partida_reto(fecha, puntuable)
	Juego.revisar_logros()
	_arrancar()
	if not puntuable:
		_aviso.text = Idioma.t("PRÁCTICA: ESTE INTENTO NO PUNTÚA")


func empezar_partida(personaje := "", mesa := -1, extremo := false, imposible := false, desfile := false) -> void:
	Juego.nueva_partida(0, personaje, mesa, extremo, false, imposible, desfile)
	if not _coop_cfg.is_empty():
		Juego.activar_coop(String(_coop_cfg.personaje2))
	_arrancar()


## Desde la selección de personaje: con el J2 unido, la partida es cooperativa.
func _al_elegir_personaje(personaje: String, mesa: int, extremo: bool, imposible: bool, desfile := false) -> void:
	_coop_cfg = _pareja.config_coop() if _pareja.anfitrion() else _seleccion.config_coop()
	empezar_partida(personaje, mesa, extremo, imposible, desfile)


func continuar_partida() -> void:
	var datos := Guardado.cargar()
	if datos.is_empty():
		_ir_al_menu()
		return
	Juego.restaurar(datos.juego)
	# Un reto guardado de otro día se puede acabar, pero ya no puntúa.
	var reto_caducado: bool = Juego.diario and Juego.fecha_reto != Juego.fecha_hoy()
	if reto_caducado:
		Juego.reto_puntuable = false
	salas = datos.salas
	_salas_limpiadas = datos.salas_limpiadas
	_prob_carta = datos.prob_carta
	_hud.salas = salas
	_pintar_piso()
	if Juego.coop:
		# Era cooperativa: el J2 tiene que volver a unirse (o se sigue en solitario).
		_empezar_espera_j2(datos, reto_caducado)
		return
	_seguir_continuar(datos, reto_caducado)


func _seguir_continuar(datos: Dictionary, reto_caducado: bool) -> void:
	_preparar_jugadores()
	retenir()
	Sonido.musica("piso")
	get_tree().paused = false
	entrar_sala(datos.pos, Vector2i.ZERO)
	if reto_caducado:
		_aviso.text = Idioma.t("RETO DE OTRO DÍA: YA NO PUNTÚA")


func _guardar_punto() -> void:
	if Red.espejo:
		return  # la partida es del anfitrión: el invitado no guarda nada
	Guardado.guardar({"juego": Juego.volcar(), "salas": salas, "salas_limpiadas": _salas_limpiadas,
		"prob_carta": _prob_carta, "pos": actual.pos})


func _pintar_piso() -> void:
	_sala.modulate = TINTE_PISO[clampi(Juego.piso - 1, 0, TINTE_PISO.size() - 1)]


## Cada jugador lleva el color de su última transformación (la de su inventario).
func _tenir(j: Node2D) -> void:
	var lista := Juego.transformaciones_de(j.indice)
	if not lista.is_empty() and ObjetosDB.TRANSFORMACIONES.has(lista[-1]):
		_tintar_con(j, lista[-1])


func _tintar_con(j: Node2D, id: String) -> void:
	j.tintar(Color.html(ObjetosDB.TRANSFORMACIONES[id].color).lerp(Color.WHITE, 0.45))


func _arrancar() -> void:
	_sala_online.cerrar()  # OTRA MANO online pasa por el vestíbulo: que no se quede encima
	_preparar_jugadores()
	_pareja.al_arrancar()
	Sonido.musica("piso")
	_prob_carta = 0.55
	_generar_piso()
	get_tree().paused = false
	_saludar()


## Al empezar, el Dueño saluda. A las 5, 10 y 20 partidas, en vez de saludar cuenta una pista de
## su historia (una por partida, y solo en las de verdad: ni en el reto ni en el desfile).
func _saludar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var pista := 0
	if not Juego.diario and not Juego.desfile:
		pista = FrasesDB.pista_pendiente(Progreso.partidas, Progreso.vistos.get("pistas", []))
	if pista > 0:
		_decir(FrasesDB.ids_pista(pista))
		Progreso.vistos["pistas"] = (Progreso.vistos.get("pistas", []) as Array) + [pista]
		Progreso.guardar()
		return
	var id := FrasesDB.elegir_bienvenida(FrasesDB.contexto_bienvenida(), Progreso.vistos.get("bienvenidas", []), rng)
	if id == "":
		return
	_decir([id])
	if Progreso.ver("bienvenidas", id):
		Progreso.guardar()


## Al caer un jefe, el Dueño comenta.
func _comentar_jefe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var id := FrasesDB.elegir_tras_jefe(Juego.jefe_del_piso(), Progreso.vistos.get("tras_jefe", []), rng)
	if id == "":
		return
	_decir([id])
	if Progreso.ver("tras_jefe", id):
		Progreso.guardar()


func _decir(ids: Array) -> void:
	_rotulo.decir(ids)
	Pareja.evento([Pareja.DUENO, ids])  # el invitado lo ve en su idioma


func _generar_piso() -> void:
	_salas_limpiadas = 0
	if Juego.diario:
		# La fecha del reto, no la de ahora: si pasas la medianoche jugando, sigue siendo tu reto.
		Juego.azar.seed = Juego.semilla_de("reto:%s:%d" % [Juego.fecha_reto, Juego.piso])
	if Juego.desfile:
		salas = GeneradorMazmorra.solo_jefe(Juego.azar, Juego.ronda == 0)
		_hud.salas = salas
		_pintar_piso()
		entrar_sala(GeneradorMazmorra.INICIO, Vector2i.ZERO)
		return
	salas = GeneradorMazmorra.generar(Juego.azar, mini(12 + Juego.piso, 15))
	_quitar_tienda_si_extremo()
	_quitar_apuestas_si_extremo()
	_repartir_eventos()
	_hud.salas = salas
	_pintar_piso()
	entrar_sala(GeneradorMazmorra.INICIO, Vector2i.ZERO)
	mostrar_cartel(Idioma.t("PISO %d") % Juego.piso,
			Idioma.t("AL FONDO TE ESPERA %s") % Idioma.t(Jefe.NOMBRES[Juego.jefe_del_piso()]))


## En modo extremo la tienda se convierte en una sala de combate más.
## En el imposible, también el tesoro.
func _quitar_tienda_si_extremo() -> void:
	if not Juego.extremo:
		return
	for c in salas:
		if salas[c].tipo == TIPO.TIENDA or (Juego.imposible and salas[c].tipo == TIPO.TESORO):
			salas[c].tipo = TIPO.NORMAL
			salas[c].limpia = false


## En extremo e imposible no hay sala de apuestas: ahí no hay tienda (ni tesoro) a propósito,
## y una máquina que reparte corazones, objetos y montones de monedas rompería esa escasez.
## Vuelve a ser la sala de combate que era.
func _quitar_apuestas_si_extremo() -> void:
	if not Juego.extremo:
		return
	for c in salas:
		if salas[c].tipo == TIPO.APUESTAS:
			salas[c].tipo = TIPO.NORMAL
			salas[c].limpia = false


func _repartir_eventos() -> void:
	# Con un solo corazón no tienen sentido ni la barra ni vender vida.
	var tipos: Array = (["trileros", "doble_nada", "mendigo", "caja_fuerte"] if Juego.extremo
			else PanelEvento.TIPOS.duplicate())
	for c in salas:
		if salas[c].tipo == TIPO.EVENTO:
			salas[c]["evento"] = tipos.pop_at(Juego.azar.randi() % tipos.size())


func mostrar_cartel(titulo: String, subtitulo: String) -> void:
	Pareja.evento([Pareja.CARTEL, titulo, subtitulo])
	_cartel.text = titulo
	_cartel_sub.text = subtitulo
	if _cartel_tween != null:
		_cartel_tween.kill()
	_cartel.modulate.a = 1.0
	_cartel_sub.modulate.a = 1.0
	_cartel_tween = create_tween()
	_cartel_tween.tween_interval(1.3)  # antes 1,8 s: que no tape la pelea
	_cartel_tween.tween_property(_cartel, "modulate:a", 0.0, 0.3)
	_cartel_tween.parallel().tween_property(_cartel_sub, "modulate:a", 0.0, 0.3)


func entrar_sala(c: Vector2i, venimos: Vector2i) -> void:
	_pareja.antes_de_cambiar_sala()
	actual = salas[c]
	actual.visitada = true
	_hud.posicion_actual = c
	_horda.limpiar()
	_ataques.limpiar()
	_jugo.limpiar()
	_por_nacer.clear()
	_propina_t = 0.0
	_crono.visible = false
	_cadena = 0
	_lenta_hecha = false
	_hint_mesa = ""
	for r in _recogibles.get_children():
		r.queue_free()
	for f in _efectos.get_children():
		f.queue_free()
	_ajustar_mesas()
	_sala.construir(actual, salas)
	_soltar_panel()
	for j in jugadores:
		if j.caido:
			_levantar(j, VIDA_AL_LIMPIAR)
	_colocar_jugador(venimos)
	_hint_tienda = ""
	_hint_maquina = ""
	_aviso.text = ""
	poner_info(0, {})
	poner_info(1, {})
	_articulo_mostrado = ["", ""]
	for j in jugadores:
		j.seguro_listo = Juego.stat("seguro", j.indice) > 0.0
		if Juego.coop:
			j.mostrar_etiqueta()
	_sin_golpes = true
	_ordago_en_sala = false
	if _jugo.has_method("al_entrar_sala"):
		_jugo.al_entrar_sala(actual.tipo, Juego.piso)
	match actual.tipo:
		TIPO.NORMAL:
			if not actual.limpia:
				_empezar_combate()
		TIPO.JEFE:
			if not actual.limpia:
				_empezar_jefe()
			else:
				_crear_salida_jefe()
				_robar_al_jefe()
		TIPO.INICIO:
			if Juego.desfile:
				_crear_antesala()
		TIPO.TESORO:
			_crear_cofre()
			_crear_premio_tesoro()
		TIPO.TIENDA:
			_crear_tienda()
		TIPO.EVENTO:
			_crear_evento()
		TIPO.APUESTAS:
			_crear_apuestas()
	_guardar_punto()
	_pareja.al_entrar_sala(venimos)


func _colocar_jugador(venimos: Vector2i) -> void:
	jugador.velocity = Vector2.ZERO
	match venimos:
		Vector2i.UP: jugador.position = Vector2(320, 272)
		Vector2i.DOWN: jugador.position = Vector2(320, 50)
		Vector2i.LEFT: jugador.position = Vector2(606, 160)
		Vector2i.RIGHT: jugador.position = Vector2(34, 160)
		_: jugador.position = Vector2(320, 250) if Juego.desfile else Sala.CENTRO  # el jefe, arriba
	if jugador2 != null:
		# El J2 entra al lado del J1, hacia dentro de la sala.
		jugador2.velocity = Vector2.ZERO
		var lado := (Vector2(18, 0) if venimos == Vector2i.UP or venimos == Vector2i.DOWN or venimos == Vector2i.ZERO
				else Vector2(0, 18))
		jugador2.position = (jugador.position + lado).clamp(Sala.INTERIOR.position + Vector2(10, 10),
				Sala.INTERIOR.end - Vector2(10, 10))


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	Juego.tiempo_partida += delta
	if Red.espejo:
		return  # el invitado no lleva la partida: la ve
	Juego.enfriar_fiebre(delta)
	if Juego.coop:
		_actualizar_reanimacion(delta)
	if en_combate:
		_contar_sangria(delta)
		_actualizar_combate(delta)
	else:
		_mirar_puertas()
	_cadena_t -= delta
	if _limite_avisado and not Juego.al_limite():
		_limite_avisado = false
	_actualizar_hint_tienda()
	_actualizar_hint_mesa()
	_actualizar_hint_maquina()


# ------------------------------------------------------------ combate
func _empezar_combate() -> void:
	en_combate = true
	_rotulo.callar()
	_sala.poner_puertas(false)
	Sonido.tocar("puerta_cierra")
	# Todo el plan sale de la semilla de la sala: la misma sala trae lo mismo, pase lo que pase antes.
	var rng := Juego.azar_para(int(actual.semilla), "oleadas")
	_plan = Director.aplicar_contrato(Director.plan_sala(rng, _salas_limpiadas, Juego.piso, Juego.presion_sala()),
			Juego.contrato)
	_oleadas = _planificar_oleadas(rng)
	_oleadas_total = _oleadas.size()
	_oleada_base = 0
	_sala_bajas = 0
	_golpes_sala = 0
	_sala_previstos = 0
	for grupo in _oleadas:
		_sala_previstos += grupo.size()
	Juego.progreso_sala = 0.0
	Juego.balas_sala = float(_plan.balas)
	if _plan.regla != "":
		var regla: Dictionary = Director.REGLAS[_plan.regla]
		mostrar_cartel(Idioma.t(regla.nombre), Idioma.t(regla.desc))
	_oleada_t = PRIMERA_OLEADA
	_sala_t = 0.0
	_cierre_t = 0.0
	Juego.cierre = 0.0
	_propina_t = PROPINA_BASE + PROPINA_POR_OLEADA * _oleadas_total
	if Juego.clausula("propina"):
		_propina_t *= 0.6
	_arrancar_filas()


func _planificar_oleadas(rng: RandomNumberGenerator) -> Array:
	var bruto := (11 + _salas_limpiadas * 3 + (Juego.piso - 1) * 10 + Juego.pisos_extra() * 6) * PRESUPUESTO_EXTRA
	var presupuesto := mini(roundi(bruto * float(_plan.get("presupuesto", 1.0))), PRESUPUESTO_MAX)
	if Juego.mesa >= 2:
		presupuesto = int(presupuesto * 1.3)
	if Juego.coop:
		presupuesto = int(presupuesto * COOP_PRESUPUESTO)
	# Cada sala tiene un enemigo de la casa, que sale el triple: así no se parecen entre sí.
	_favorito = ""
	_favorito = String(_elegir_enemigo(presupuesto, rng)[0])
	var oleadas: Array = []
	_elites = []
	# El rango de cada enemigo (normal, raro o élite) se decide aquí, con el azar de la sala.
	var prob := Enemigo.prob_rangos(Juego.piso, Juego.mesa, Juego.pisos_extra(),
			float(_plan.get("elites", 1.0)) * (COOP_ELITES if Juego.coop else 1.0))
	var puede_raro: bool = Juego.piso >= 2 or _salas_limpiadas >= 1
	var puede_elite: bool = Juego.piso >= 2 or _salas_limpiadas >= 3
	for parte_oleada in Director.repartir(presupuesto, _plan.get("reparto", [0.3, 0.3, 0.4])):
		var parte: int = parte_oleada
		var grupo: Array = []
		var elites: Array = []
		while parte > 0:
			var elegido: Array = _elegir_enemigo(parte, rng)
			grupo.append(elegido[0])
			elites.append(Enemigo.tirar_rango(rng, elegido[0], prob, puede_raro, puede_elite))
			parte -= int(elegido[1])
		oleadas.append(grupo)
		_elites.append(elites)
	return oleadas


func _elegir_enemigo(presupuesto: int, rng: RandomNumberGenerator) -> Array:
	var validos: Array = []
	var suma := 0.0
	for fila in CATALOGO:
		if int(fila[1]) <= presupuesto and Juego.piso >= fila[2] and (Juego.piso > 1 or _salas_limpiadas >= fila[3]):
			validos.append(fila)
			suma += _peso(fila)
	var tirada := rng.randf() * suma
	for fila in validos:
		tirada -= _peso(fila)
		if tirada <= 0.0:
			return fila
	return CATALOGO[0]


func _peso(fila: Array) -> float:
	return float(fila[4]) * (3.0 if fila[0] == _favorito else 1.0)


func _actualizar_combate(delta: float) -> void:
	_oleada_t -= delta
	_nacer_pendientes(delta)
	_contar_propina(delta)
	var vivos := _horda.enemigos.size() + _por_nacer.size()
	if _sala_previstos > 0:
		Juego.progreso_sala = clampf(float(_sala_bajas) / _sala_previstos, 0.0, 1.0)
	# La siguiente entra cuando has matado el porcentaje que pide el perfil de la sala.
	var matado := 1.0 - float(vivos) / maxf(_oleada_base, 1.0)
	var toca: bool = matado >= float(_plan.get("umbral", 0.6)) and _oleada_t <= ENTRE_OLEADAS - OLEADA_MINIMO
	if not _oleadas.is_empty() and (_oleada_t <= 0.0 or toca):
		_soltar_oleada(_oleadas.pop_front(), _elites.pop_front() if not _elites.is_empty() else [])
		_oleada_t = ENTRE_OLEADAS
		_oleada_base = _horda.enemigos.size() + _por_nacer.size()
		return
	_contar_cierre(delta)
	if _oleadas.is_empty() and vivos == 0:
		_terminar_combate()
	elif (_oleadas.is_empty() and _por_nacer.is_empty() and vivos <= (COOP_ULTIMOS if Juego.coop else ULTIMOS)
			and _horda.jefe == null):
		for e in _horda.enemigos:
			e.desesperar()


## Una sala no puede eternizarse: con todo ya dentro, pasado un rato la casa se cansa y
## cada segundo duele más todo lo que les des. Los jefes van a su ritmo.
func _contar_cierre(delta: float) -> void:
	if not _oleadas.is_empty() or not _por_nacer.is_empty() or _horda.jefe != null:
		return
	var antes := _cierre_t
	_cierre_t += delta
	if _cierre_t < CIERRE_ESPERA:
		return
	if antes < CIERRE_ESPERA:
		mostrar_cartel(Idioma.t("HORA DE CERRAR"), Idioma.t("LA CASA SE CANSA: CADA SEGUNDO AGUANTAN MENOS"))
		Sonido.tocar("aviso", 0.7)
	Juego.cierre += CIERRE_RITMO * delta


## La oleada no sale de golpe: primero se marca en el suelo dónde va a nacer cada uno.
func _soltar_oleada(grupo: Array, elites: Array = []) -> void:
	var azar := Juego.azar_combate  # dónde nacen depende de dónde estés: azar de la pelea
	# hardcore: por piso, antes 0,8
	var mult := (1.3 + (Juego.piso - 1) * 1.1 + _salas_limpiadas * 0.08) * VIDA_ENEMIGOS
	if Juego.mesa >= 1:
		mult *= 1.25
	if Juego.clausula("plomo"):
		mult *= 1.25
	mult *= pow(1.22, Juego.pisos_extra()) * float(_plan.get("vida", 1.0))
	if Juego.coop:
		mult *= COOP_VIDA_ENEMIGOS
	var numero := _oleadas_total - _oleadas.size()
	if _jugo.has_method("oleada"):
		_jugo.oleada(numero, _oleadas_total)
	if numero > 1:
		Sonido.tocar("oleada")
	Sonido.tocar("aviso", randf_range(0.95, 1.1), -4.0)
	var hueco := MAX_ENEMIGOS - _horda.enemigos.size() - _por_nacer.size()
	var aviso := AVISO_NACER + (AVISO_PRIMERA if numero == 1 else 0.0) + (AVISO_EXTREMO if Juego.extremo else 0.0)
	for i in mini(grupo.size(), maxi(hueco, 0)):
		var p := _punto_de_nacimiento(azar)
		var espera := aviso + i * ESCALONADO_NACER
		var rango: Array = elites[i] if i < elites.size() else [0, []]
		if _jugo.has_method("aviso_nacimiento"):
			_jugo.aviso_nacimiento(p, espera)
		_por_nacer.append([espera, grupo[i], p, mult, rango[0], rango[1]])


func _nacer_pendientes(delta: float) -> void:
	var i := _por_nacer.size() - 1
	while i >= 0:
		var pendiente: Array = _por_nacer[i]
		pendiente[0] -= delta
		if pendiente[0] <= 0.0:
			_por_nacer.remove_at(i)
			var e := _horda.crear(pendiente[1], pendiente[2], pendiente[3])
			e.vel *= float(_plan.get("vel", 1.0))
			if Juego.stat_equipo("campana") > 0.0:
				e.aturdir(CAMPANA_SEG)
			if int(pendiente[4]) > 0:
				e.hacer_rango(int(pendiente[4]), pendiente[5])
				e.golpes_al_nacer = _golpes_sala
		i -= 1


## Cerca del jugador (entre 70 y 175 píxeles; 95 en extremo), pero nunca encima: así no hay paseos vacíos.
func _punto_de_nacimiento(azar: RandomNumberGenerator) -> Vector2:
	var zona := Sala.INTERIOR.grow(-14.0)
	var centro: Vector2 = jugador.position
	if Juego.coop:
		# Cerca de uno o del otro, a suertes (entre los que sigan en pie).
		var vivos := _horda.vivos()
		centro = vivos[azar.randi() % vivos.size()].position
	var cerca := NACER_CERCA_EXTREMO if Juego.extremo else NACER_CERCA
	var p := Vector2.ZERO
	for _i in 30:
		p = centro + Vector2.RIGHT.rotated(azar.randf() * TAU) * azar.randf_range(cerca, NACER_LEJOS)
		if zona.has_point(p):
			return p
	# Arrinconado: cualquier sitio de la sala que no esté encima.
	for _i in 30:
		p = Vector2(azar.randf_range(zona.position.x, zona.end.x), azar.randf_range(zona.position.y, zona.end.y))
		if p.distance_to(centro) > cerca:
			break
	return p


## La propina por rapidez: el reloj corre mientras dura la pelea de una sala normal.
func _contar_propina(delta: float) -> void:
	_sala_t += delta
	if _propina_t <= 0.0 or actual.get("tipo") != TIPO.NORMAL:
		_crono.visible = false
		return
	var queda := _propina_t - _sala_t
	_crono.visible = queda > 0.0
	if queda > 0.0:
		_crono.text = Idioma.t("PROPINA %d") % ceili(queda)
		_crono.modulate.a = 0.55 if queda > 3.0 else 0.9


func _cobrar_propina() -> void:
	_crono.visible = false
	if _propina_t <= 0.0 or _sala_t > _propina_t or actual.get("tipo") != TIPO.NORMAL:
		return
	# Más rápido aún, el doble.
	var monedas := (1 + Juego.piso) * (2 if _sala_t <= _propina_t * PROPINA_DOBLE else 1)
	_propina_t = 0.0
	Progreso.sumar("propinas", 1)
	Sonido.tocar("moneda", 1.3)
	# Cada uno cobra la suya, con su propia propina extra.
	for i in _indices_botin():
		var suyas := roundi(monedas * (1.0 + Juego.stat("propina_extra", i)))
		Juego.ganar_oro(suyas, i)
		Progreso.sumar("monedas", suyas)
		_jugo.texto(jugadores[i].position + Vector2(0, -26), Idioma.t("¡PROPINA! +%d") % suyas, COLOR_CRITICO, true)


# ------------------------------------------------------------ el Bote
## La sala está limpia: el Bote sube y sale en el suelo. Ni la emboscada ni el último jefe cuentan.
func _subir_bote() -> void:
	var tipo: int = actual.get("tipo", -1)
	if tipo != TIPO.NORMAL and tipo != TIPO.JEFE:
		return
	if tipo == TIPO.JEFE and Juego.piso >= Juego.PISOS_TOTALES and not Juego.infinito:
		return
	if Juego.desfile:
		return  # el desfile tiene sus propios premios
	var lleno := Juego.bote >= Bote.MAX
	Juego.poner_bote(Juego.bote + 1)
	_crear_bote()
	if int(Progreso.contadores.get("botes", 0)) == 0:
		# Hasta que cobras el primero de tu vida, el Dueño te explica el trato.
		mostrar_cartel(Idioma.t("EL BOTE"),
				Idioma.t("QUÉDATE ENCIMA Y LO COBRAS. O SIGUE: SUBE CON CADA SALA Y BAJA CON CADA GOLPE"))
	elif Juego.bote == Bote.MAX and not lleno:
		mostrar_cartel(Idioma.t("¡BOTE LLENO!"), Idioma.t("YA NO SUBE MÁS: UN GOLPE Y LO PIERDES"))
		Sonido.tocar("premio_gordo")
	else:
		Sonido.tocar("moneda", 0.7 + 0.12 * Juego.bote)


func _crear_bote() -> void:
	var r := _crear_recogible(Recogible.Clase.BOTE, "res://assets/objetos/bote.png",
			Bote.sitio(Sala.CENTRO, _sala.solidos + _sala.cajas_mesas))
	r.hframes = Bote.MAX
	r.frame = Juego.bote - 1
	_letrero_bote(r, "%d/%d %s" % [Juego.bote, Bote.MAX, Bote.nombre(Juego.bote)], 11.0, COLOR_CRITICO)
	if Juego.bote < Bote.MAX:
		_letrero_bote(r, Idioma.t("SI SIGUES: %s") % Bote.nombre(Juego.bote + 1), 20.0, Color8(168, 154, 142))


func _letrero_bote(r: Node2D, texto: String, y: float, color: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color8(20, 16, 30))
	l.add_theme_constant_override("outline_size", 2)
	l.position = Vector2(roundf(-Juego.fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5), y)
	r.add_child(l)


func _cartas_puestas(i: int) -> int:
	return Juego.cartas_de(i).filter(func(id): return id != "").size()


## Cada golpe baja el Bote un peldaño.
func _perder_bote(quien: Node2D) -> void:
	if Juego.bote <= 0:
		return
	if Juego.bote >= Bote.AVARICIA:
		Juego.marcar_logro("avaricia")
	Juego.poner_bote(Juego.bote - 1)
	_jugo.texto(quien.position + Vector2(0, -34), Idioma.t("BOTE %d/%d") % [Juego.bote, Bote.MAX], COLOR_LIMITE)


## Se cobra: las monedas a medias y lo demás, uno para cada uno. Cartas y objeto salen en el sitio.
func _cobrar_bote(r: Recogible) -> void:
	var nivel := Juego.bote
	if nivel <= 0 or r.is_queued_for_deletion():
		return
	r.queue_free()
	Juego.poner_bote(0)
	var premio := Bote.premio(nivel, Juego.piso)
	var quienes := _indices_botin()
	var dados: Array = []
	for i in quienes:
		var monedas := Bote.parte(int(premio.monedas), quienes.size())
		Juego.ganar_oro(monedas, i)
		Progreso.sumar("monedas", monedas)
		_jugo.texto(jugadores[i].position + Vector2(0, -26), Idioma.t("¡BOTE! +%d") % monedas, COLOR_CRITICO, true)
		if premio.has("cura") and Juego.vida_de(i) > 0:
			Juego.curar(int(premio.cura), i)
		var p := r.position + (Vector2(-18 + 36 * i, 0) if quienes.size() > 1 else Vector2.ZERO)
		if premio.has("cartas"):
			var carta := _crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(), p)
			carta.datos = {"cuantas": premio.cartas, "suerte": premio.suerte, "etiqueta": "bote"}
			if quienes.size() > 1:
				_dar_dueno(carta, i)
		elif premio.has("objeto"):
			var id := Juego.robar_objeto(dados, Juego.azar_para(int(actual.semilla), "bote" + _sufijo(i)))
			if id != "":
				dados.append(id)
				_crear_objeto_suelo(id, p, i if quienes.size() > 1 else -1, true)
	if premio.has("ordagos"):
		Juego.ganar_ordagos(int(premio.ordagos))
	Progreso.sumar("botes", 1)
	if nivel >= Bote.MAX:
		Progreso.sumar("plenos", 1)
		Juego.marcar_logro("pleno")
	Juego.revisar_logros()
	Sonido.tocar("premio_gordo" if nivel >= Bote.AVARICIA else "comprar")
	_jugo.onda(r.position)
	if nivel >= Bote.AVARICIA:
		_jugo.destello(Color(1, 0.85, 0.4, 0.3), 0.3)
	_guardar_punto()


func _empezar_jefe() -> void:
	en_combate = true
	_peleas_jefe += 1
	_rotulo.callar()
	_sala.poner_puertas(false)
	_oleadas = []
	_sala_t = 0.0
	if (Juego.jefe_del_piso() == "dueno" and not Juego.imposible and not Juego.desfile
			and _cartas_puestas(0) <= MANO_VACIA and (not Juego.coop or _cartas_puestas(1) <= MANO_VACIA)):
		Juego.marcar_logro("mano_vacia")  # en el imposible solo hay dos ranuras: no tendría mérito
	var id_jefe: String = Juego.jefe_del_piso()
	var jefe := Jefe.crear(id_jefe)
	jefe.position = Vector2(320, 110)
	var vida_jefe := (1.0 + (Juego.piso - 1) * 0.9) * (1.4 if Juego.mesa >= 4 else 1.0)
	if Juego.clausula("jefes"):
		vida_jefe *= 1.4
	if Juego.desfile:
		vida_jefe *= VIDA_JEFE_DESFILE
	vida_jefe *= VIDA_JEFE_EXTREMO if Juego.extremo else VIDA_JEFE_NORMAL
	vida_jefe *= Juego.refuerzo_jefe()
	if Juego.coop:
		vida_jefe *= COOP_VIDA_JEFE
	jefe.preparar(vida_jefe)
	# El jefe entra en la horda ya, para que todo lo demás pueda contar con él (incluidas
	# las pruebas); la pelea no empieza hasta que terminen la cinemática y el flujo de cine.
	_horda.anadir_jefe(jefe)
	# Datos que se usan después del await: si el jefe muere mientras tanto, se habrá liberado.
	var nombre_jefe: String = jefe.nombre
	var pos_jefe: Vector2 = jefe.position
	var tex_jefe: Texture2D = jefe.texture
	var hf_jefe: int = jefe.hframes
	# Presentación del jefe estilo cómic, sin texto (sirve en todos los idiomas).
	# El cartel con el nombre, el cine y la música se ponen cuando acaba (o cuando se salta).
	if Juego.cinematica_jefe and _cinematica != null and tex_jefe != null:
		var dur: float = CinematicaJefe.DURACION_DESFILE if Juego.desfile else CinematicaJefe.DURACION
		_cinematica.lanzar(id_jefe, tex_jefe, hf_jefe, dur)
		var esta := _peleas_jefe
		if _cinematica.en_curso():
			await _cinematica.terminada
		if not en_combate or esta != _peleas_jefe:
			# Mientras tanto se salió de la sala (el final del juego, el menú) o empezó otra pelea.
			return
	mostrar_cartel(Idioma.t(nombre_jefe),
			Idioma.t("JEFE %d/%d") % [Juego.ronda, Juego.orden_jefes.size()] if Juego.desfile else "")
	# La entrada del jefe, de cine: franjas, la cámara se le acerca y el tiempo se frena.
	_jugo.cine(1.7, pos_jefe, 0.09)
	_jugo.camara_lenta(0.7, 0.4)
	_jugo.destello(Color(1, 0.9, 0.8, 0.25), 0.35)
	sacudir(5.0)
	Sonido.tocar("jefe_aparece")
	Sonido.musica("jefe")
	_arrancar_filas()


func _terminar_combate() -> void:
	en_combate = false
	_parar_filas()
	actual.limpia = true
	Juego.progreso_sala = -1.0
	Juego.balas_sala = 1.0
	Juego.cierre = 0.0
	_cierre_t = 0.0
	# El que estaba fuera de juego vuelve con medio corazón.
	for j in jugadores:
		if j.caido:
			_levantar(j, VIDA_AL_LIMPIAR)
	if actual.get("tipo") == TIPO.NORMAL and not Juego.diario:
		Juego.presion = Director.ajustar(Juego.presion, _golpes_sala, _propina_t > 0.0 and _sala_t <= _propina_t)
	_cobrar_propina()
	_subir_bote()
	if Juego.nivel_fiebre() >= 3:
		Juego.marcar_logro("rojo_vivo")
	_sala.poner_puertas(true)
	Sonido.tocar("puerta_abre")
	for r in _recogibles.get_children():
		if r.clase == Recogible.Clase.MONEDA:
			r.iman = true
	if _sin_golpes:
		Juego.racha += 1
		Juego.estado_cambiado.emit()
	Juego.revisar_logros()
	Progreso.guardar()
	for i in _indices_botin():
		if Juego.stat("monedas_sala", i) > 0.0:
			Juego.ganar_oro(int(Juego.stat("monedas_sala", i)), i)
	if actual.tipo == TIPO.JEFE:
		if Juego.desfile:
			_crear_respiro()
		else:
			_crear_salida_jefe(true)
		_robar_al_jefe(true)
		_comentar_jefe()
		Sonido.musica("piso")
		return
	if actual.tipo == TIPO.APUESTAS:
		actual["emboscada"] = false
		return  # la emboscada era un castigo: ni cuenta como sala ni deja carta
	_salas_limpiadas += 1
	if Juego.azar_para(int(actual.semilla), "carta").randf() < _prob_carta:
		_prob_carta = 0.4
		if Juego.coop and jugadores.size() > 1:
			# Una carta para cada uno, con su propia oferta.
			for i in _indices_botin():
				var carta := _crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(),
						Sala.CENTRO + Vector2(-18 if i == 0 else 18, 0))
				_dar_dueno(carta, i)
		else:
			_crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(), Sala.CENTRO)
	else:
		_prob_carta += 0.25


func _al_morir_enemigo(posicion: Vector2, oro_prob: float, tipo: String, monedas: int, elite := false) -> void:
	Progreso.sumar("enemigos", 1)
	if tipo != "jefe":
		_sala_bajas += 1
	if elite:
		for i in _indices_botin():  # el Collar cura solo a quien lo lleva (y sigue en pie)
			if Juego.stat("elite_cura", i) > 0.0 and Juego.vida_de(i) > 0:
				Juego.curar(1, i)
	for _i in monedas:
		_soltar_moneda(posicion)
	if Juego.azar_combate.randf() < oro_prob:
		_soltar_moneda(posicion)
	if tipo == "jefe":
		sacudir(8.0)
		if not Juego.desfile:  # ahí cura el respiro
			Juego.curar_equipo(1)  # hardcore: un jefe ya solo devuelve medio corazón
		Sonido.tocar("jefe_muere")
		if not Juego.desfile:  # trece jefes por partida abrirían la colección entera de una vez
			Juego.novedades += Progreso.al_vencer_jefe(Juego.jefe_del_piso(), Juego.azar_combate)
		# Los jefes relámpago: _sala_t cuenta desde que entra el jefe.
		if Juego.jefe_del_piso() == "pez" and _sala_t < PEZ_VOLADOR:
			Juego.marcar_logro("pez_volador")
		if Juego.jefe_del_piso() == "dueno" and _sala_t < CASA_PIERDE:
			Juego.marcar_logro("casa_pierde")
		if _sin_golpes:
			Juego.marcar_logro("sin_tocar")
		if not _ordago_en_sala:
			Juego.marcar_logro("sin_despeinarse")
		for i in 16:
			_soltar_moneda(posicion)
		# El golpe final al jefe, a cámara lenta: lo único que de verdad para el juego.
		_jugo.camara_lenta(1.1, 0.22)
		_jugo.destello(Color(1, 1, 1, 0.4), 0.3)
		_jugo.cine(1.8, posicion, 0.1)
	Juego.subir_fiebre(Juego.FIEBRE_POR_JEFE if tipo == "jefe" else Juego.FIEBRE_POR_BAJA)
	Juego.alargar_desatado()
	for j in jugadores:
		j.remate()
	_efecto_muerte(posicion, tipo == "jefe")
	_jugo.trozos(posicion, 20 if tipo == "jefe" else (9 if ENEMIGOS_GORDOS.has(tipo) else 5),
			1.6 if tipo == "jefe" else 1.0)
	# Las bajas normales no paran nada; los gordos, un pelín; los élite, un remate.
	if elite:
		_jugo.parar(0.035)
		sacudir(3.0)
	elif ENEMIGOS_GORDOS.has(tipo):
		_jugo.parar(0.02)
		sacudir(2.0)
	# Remate (uno por baja, aunque coincidan): jefe, élite, cadena o la última de la sala.
	var cadena := _mirar_cadena()
	var ultima := _mirar_ultima_baja(tipo)
	if tipo == "jefe" or elite or cadena or ultima:
		_remate(posicion)


## Un raro o un élite que cae: cuenta para los logros y el élite suelta su botín.
func _al_morir_rango(e: Enemigo) -> void:
	if e.rango == Enemigo.Rango.RARO:
		Progreso.sumar("raros", 1)
		return
	Progreso.sumar("elites", 1)
	if e.golpes_al_nacer >= 0 and e.golpes_al_nacer == _golpes_sala:
		Juego.marcar_logro("elite_limpio")
	var tirada := Juego.azar.randf()
	if tirada < BOTIN_ELITE_CARTA:
		var carta := _crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(), e.position)
		if Juego.coop and jugadores.size() > 1:
			_dar_dueno(carta, _siguiente_dueno())  # la carta de élite, por turnos
	elif tirada < BOTIN_ELITE_CARTA + BOTIN_ELITE_CORAZON:
		var corazon := _crear_recogible(Recogible.Clase.CORAZON, "res://assets/objetos/corazon.png", e.position)
		corazon.hframes = 3


## Muchas bajas casi a la vez: remate. Vuelve a contar desde cero tras cada uno.
func _mirar_cadena() -> bool:
	if _cadena_t <= 0.0:
		_cadena = 0
	_cadena += 1
	_cadena_t = CADENA_VENTANA
	if _cadena >= CADENA_REMATE:
		_cadena = 0
		return true
	return false


## Una baja especial (la última de la sala, un élite, una cadena): efecto gordo y sonido.
func _remate(posicion: Vector2) -> void:
	if _jugo.has_method("remate"):
		_jugo.remate(posicion)
	Sonido.tocar("remate", randf_range(0.95, 1.08))


## La última baja de la sala va a cámara lenta: el remate se saborea (breve, que hay prisa).
func _mirar_ultima_baja(tipo: String) -> bool:
	if (_lenta_hecha or not en_combate or not _oleadas.is_empty() or not _por_nacer.is_empty() or tipo == "jefe"
			or tipo == "ficha_grande"):
		return false
	if actual.get("tipo") == TIPO.JEFE:
		return false
	for e in _horda.enemigos:
		if not e.muerto:
			return false
	_lenta_hecha = true
	_jugo.camara_lenta(0.4, 0.35)
	sacudir(4.0)
	return true


## En pareja cada moneda de enemigo es de uno (por turnos) y vuela hacia él. A la Heredera no le
## caen; al Borracho, a veces, dos.
func _soltar_moneda(posicion: Vector2, dueno := -1) -> void:
	if dueno < 0 and COOP_MONEDAS_REPARTIDAS and Juego.coop and jugadores.size() > 1:
		dueno = _siguiente_dueno()
	var de := maxi(dueno, 0)
	if Juego.stat("sin_oro_bajas", de) > 0.0:
		return
	var extra := Juego.stat("oro_bajas", de)
	for _i in 2 if extra > 0.0 and Juego.azar_combate.randf() < extra else 1:
		var m := _crear_recogible(Recogible.Clase.MONEDA, "res://assets/objetos/moneda.png", posicion)
		m.hframes = 4
		if dueno >= 0 and Juego.coop:
			_dar_dueno(m, dueno)


## El Borracho: en plena pelea, una moneda cada tanto (a cero ya no hay nada que beber).
func _contar_sangria(delta: float) -> void:
	for j in jugadores:
		var cada := Juego.stat("sangria", j.indice)
		if cada <= 0.0 or j.caido:
			continue
		_sangria_t[j.indice] += delta
		if _sangria_t[j.indice] < cada:
			continue
		_sangria_t[j.indice] = 0.0
		if Juego.gastar_oro(1, j.indice):
			_jugo.texto(j.position + Vector2(0, -18), "-1", COLOR_LIMITE)


## La Crupier le roba su carta al jefe: queda en el suelo, para quien la ha robado. Si se va sin
## cogerla, ahí sigue al volver (como el premio del jefe).
func _robar_al_jefe(recien_ganado := false) -> void:
	var id := CartasDB.carta_de_jefe(Juego.jefe_del_piso())
	if id == "":
		return
	for i in _indices_botin():
		if Juego.stat("roba_jefe", i) <= 0.0:
			continue
		if recien_ganado:
			actual[Juego.clave("robada_cogida", i)] = false
		elif actual.get(Juego.clave("robada_cogida", i), true):
			continue
		var carta := _crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(),
				Sala.CENTRO + Vector2(-22 if i == 0 else 22, 34))
		carta.datos = {"fija": id}
		if Juego.coop:
			_dar_dueno(carta, i)


func _al_tener_mano_lista(i: int) -> void:
	if i < jugadores.size():
		Sonido.tocar("fiebre", 1.4)
		_jugo.texto(jugadores[i].position + Vector2(0, -24), Idioma.t("MANO DOBLE"), COLOR_CRITICO, true)


func _al_dar_porrazo(posicion: Vector2) -> void:
	Sonido.tocar("mesa", randf_range(0.7, 0.8))
	_jugo.polvo(posicion, 10)
	sacudir(3.0)


func _efecto_muerte(posicion: Vector2, grande: bool) -> void:
	var fx := Sprite2D.new()
	fx.texture = load("res://assets/efectos/explosion.png")
	fx.hframes = 6
	fx.position = posicion
	fx.scale = Vector2.ONE * (2.0 if grande else 0.35)
	_efectos.add_child(fx)
	var tw := fx.create_tween()
	tw.tween_property(fx, "frame", 5, 0.5 if grande else 0.2)
	tw.tween_callback(fx.queue_free)


## Los números los pinta el jugo, sin crear nodos. Los golpes dobles salen más grandes.
func _texto_danio(posicion: Vector2, cantidad: float, color: Color) -> void:
	var critico := color.is_equal_approx(COLOR_CRITICO) or _jugo.fue_critico(posicion)
	_jugo.numero_dano(posicion, cantidad, color, critico)


func _al_golpear_jugador(quien: Node2D = null) -> void:
	if quien == null:
		quien = jugador
	if actual.get("tipo") == TIPO.APUESTAS:
		Juego.ultima_causa["apuestas"] = true
	_perder_bote(quien)
	_sin_golpes = false  # cooperativo: los logros "sin que te toquen" son de equipo
	_golpes_sala += 1
	Juego.golpes += 1
	var vida: int = Juego.vida_de(quien.indice) if Juego.coop else Juego.vida
	var todos_fuera := vida <= 0 and (not Juego.coop or _vivos_salvo(quien) == 0)
	_jugo.golpe_jugador()
	if todos_fuera:
		_jugo.cine(2.5, quien.position, 0.1)
	sacudir(6.0)
	_jugo.destello(Color(0.84, 0.24, 0.31, 0.45), 0.2)
	_jugo.parar(0.08, true)  # antes 0,1: se nota, pero no corta el ritmo
	if quien.remoto:
		Pareja.evento([Pareja.VIBRAR, Mando.VIBRAR_GOLPE])  # online: vibra el suyo, allí
	elif not Juego.coop or quien.entrada == Mando.TODO:
		Mando.vibrar(Mando.VIBRAR_GOLPE)
	elif quien.entrada >= 0:
		Mando.vibrar(Mando.VIBRAR_GOLPE, quien.entrada)  # vibra el mando de quien recibe
	if Juego.coop:
		# Un golpe al que está reanimando corta la reanimación.
		for j in jugadores:
			j.reanimar = 0.0
	if todos_fuera:
		_perder()
		return
	if vida <= 0:
		_caer(quien)
		return
	# Al límite: corres más y la fiebre sube antes. Se avisa una vez cada vez que entras.
	if Juego.al_limite() and not _limite_avisado:
		_limite_avisado = true
		_jugo.texto(quien.position + Vector2(0, -24), Idioma.t("¡AL LÍMITE!"), COLOR_LIMITE, true)


## La sacudida la lleva el jugo; aquí se queda el nombre de siempre.
func sacudir(fuerza: float, direccion := Vector2.ZERO) -> void:
	_jugo.sacudir(fuerza, direccion)


# ------------------------------------------------------------ voltereta, órdago, mesas y fiebre
## Q o F (o el botón táctil): borra las balas enemigas y aparta a todos. Solo en combate.
func lanzar_ordago(quien: Node2D = null) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_ACCION, "ordago"])  # el invitado lo pide; lo lanza el anfitrión
		return
	if quien == null:
		quien = jugador
	if get_tree().paused or not en_combate or quien.caido:
		return
	if not Juego.gastar_ordago():
		_jugo.texto(quien.position + Vector2(0, -18), Idioma.t("SIN ÓRDAGOS"), Color8(168, 154, 142))
		return
	_ordago_en_sala = true
	var centro: Vector2 = quien.position
	_ataques.borrar_balas_enemigas()
	_horda.empujar_todos(centro, ORDAGO_EMPUJE, ORDAGO_ATURDIR)
	# Pitillera de Plata: además hace daño a todos.
	if Juego.stat("ordago_dano", quien.indice) > 0.0:
		var dano := (10.0 + (Juego.piso - 1) * 8.0) * Juego.stat("ordago_dano", quien.indice)
		for e in _horda.enemigos.duplicate():
			if e.activo():
				_horda.danar(e, dano, Vector2.ZERO, COLOR_FIEBRE, quien.indice)
	for j in jugadores:  # la reserva es de los dos, y el respiro también
		j.proteger(ORDAGO_RESPIRO)
	Sonido.tocar("ordago")
	_jugo.onda(centro)
	_jugo.destello(Color(1, 1, 1, 0.35), 0.25)
	_jugo.parar(0.05, true)
	sacudir(8.0)
	if quien.remoto:
		Pareja.evento([Pareja.VIBRAR, Mando.VIBRAR_ORDAGO])
	elif not Juego.coop or quien.entrada == Mando.TODO:
		Mando.vibrar(Mando.VIBRAR_ORDAGO)
	elif quien.entrada >= 0:
		Mando.vibrar(Mando.VIBRAR_ORDAGO, quien.entrada)


func _al_rozar_bala(quien: Node2D = null) -> void:
	Progreso.sumar("por_los_pelos", 1)
	_jugo.texto((quien if quien != null else jugador).position + Vector2(0, -16), Idioma.t("¡POR LOS PELOS!"))


## Una bala te ha pasado rozando sin rodar: la fiebre ya la ha subido el jugador.
func _al_rozar_sin_rodar(posicion: Vector2) -> void:
	Progreso.sumar("roces", 1)
	if _jugo.has_method("roce"):
		_jugo.roce(posicion)


func _al_cambiar_fiebre(nivel: int) -> void:
	if nivel <= 0 or not en_combate or Juego.desatado:
		return
	Sonido.tocar("fiebre", 1.0 + 0.12 * nivel)
	_jugo.texto(jugador.position + Vector2(0, -22), Idioma.t("FIEBRE %d") % nivel, COLOR_FIEBRE, true)


## Desatado: un golpe de efecto al empezar (sin parar casi nada: es para correr).
func _al_desatar(activo: bool) -> void:
	if not activo:
		return
	Progreso.sumar("desatados", 1)
	Sonido.tocar("desatado")
	_jugo.texto(jugador.position + Vector2(0, -26), Idioma.t("¡DESATADO!"), COLOR_FIEBRE, true)
	_jugo.destello(Color(0.94, 0.5, 0.24, 0.3), 0.25)
	_jugo.parar(0.04, true)
	sacudir(5.0)


func _al_volcar_mesa(posicion: Vector2, direccion: Vector2) -> void:
	if Red.espejo:  # la he volcado yo, aquí: que el anfitrión la vuelque de verdad
		for i in _sala.mesas.size():
			if _sala.mesas[i].centro == posicion:
				_pareja.pedir([Pareja.I_VOLCAR, i, direccion])
	Progreso.sumar("mesas", 1)
	Juego.mesas_volcadas += 1
	Sonido.tocar("mesa", randf_range(0.9, 1.1))
	_jugo.polvo(posicion + direccion * 8.0, 6, -direccion)
	sacudir(3.0, direccion)


func _al_romper_mesa(posicion: Vector2) -> void:
	Sonido.tocar("mesa_rota")
	_jugo.polvo(posicion, 8)
	sacudir(2.0)


func _al_golpear_mesa(posicion: Vector2) -> void:
	_jugo.chispas(posicion, Vector2.ZERO, false)


## Lo que depende de la partida y la mesa necesita para hacer daño y aguantar.
func _ajustar_mesas() -> void:
	_sala.refuerzo_mesas = Juego.stat_equipo("mesas")
	_sala.dano_mesas = 6.0 + (Juego.piso - 1) * 5.0


## La ayuda de volcar la mesa cuando tienes una de pie al lado (con teclado o mando; en el móvil, rodando).
func _actualizar_hint_mesa() -> void:
	if Juego.tactil or _sala.mesas.is_empty():
		return
	var cerca := false
	for j in jugadores:
		if not j.caido and _sala.mesa_cerca(j.position, 12.0) != null:
			cerca = true
	if cerca and _hint_mesa == "" and _aviso.text == "":
		_hint_mesa = Idioma.t("%s: VOLCAR LA MESA") % _tecla_interactuar()
		_aviso.text = _hint_mesa
	elif not cerca and _hint_mesa != "":
		if _aviso.text == _hint_mesa:
			_aviso.text = ""
		_hint_mesa = ""


# ------------------------------------------------------------ puertas
func _mirar_puertas() -> void:
	if _cambiando_sala:
		return
	# En cooperativo, cualquiera de los dos que llegue a una puerta abierta se lleva al otro.
	for j in jugadores:
		if not j.caido and _mirar_puerta(j.position):
			return


func _mirar_puerta(p: Vector2) -> bool:
	var d := Vector2i.ZERO
	if p.y < 18.0:
		d = Vector2i.UP
	elif p.y > 298.0:
		d = Vector2i.DOWN
	elif p.x < 8.0:
		d = Vector2i.LEFT
	elif p.x > 632.0:
		d = Vector2i.RIGHT
	if d != Vector2i.ZERO and _sala.puerta_abierta(d):
		_cruzar_puerta(d)
		return true
	return false


func _cruzar_puerta(d: Vector2i) -> void:
	_cambiando_sala = true
	var destino: Vector2i = actual.pos + d
	# Fundido casi instantáneo (antes 0,09 + 0,12 s): de una pelea a la siguiente.
	# El fundido es solo aspecto: el cambio de sala lo marca un temporizador del árbol, que corre
	# siempre (en pausa y en cámara lenta). Nada de la partida espera a que acabe una animación.
	var ida := create_tween().set_ignore_time_scale()
	ida.tween_property(_fundido, "color:a", 1.0, FUNDIDO_IDA)
	await get_tree().create_timer(FUNDIDO_IDA, true, false, true).timeout
	ida.kill()
	entrar_sala(destino, d)
	var vuelta := create_tween()
	vuelta.tween_property(_fundido, "color:a", 0.0, 0.07)
	_cambiando_sala = false


# ------------------------------------------------------------ objetos y salas especiales
func _crear_recogible(clase: int, ruta: String, posicion: Vector2) -> Recogible:
	var r := Recogible.new()
	r.texture = load(ruta)
	r.position = posicion
	r.iniciar(clase, self)
	_recogibles.call_deferred("add_child", r)
	return r


## Entre jefe y jefe del desfile: dos corazones y, en el suelo, una carta (de tres) o uno de dos
## objetos. Coger una cosa retira las demás. En pareja, un lado para cada uno. Tras el último, solo
## la salida.
func _crear_respiro() -> void:
	_crear_recogible(Recogible.Clase.TRAMPILLA, "res://assets/objetos/trampilla.png", Sala.CENTRO)
	if Juego.ronda >= Juego.orden_jefes.size():
		return
	Juego.curar_equipo(CURA_DESFILE)
	_poner_respiro(1)
	mostrar_cartel(Idioma.t("RESPIRO"), Idioma.t("COGE UNA COSA: LA CARTA O UNO DE LOS OBJETOS."))


## Antes del primer jefe: una carta y un objeto, los dos. Con solo las cartas iniciales no se llega.
func _crear_antesala() -> void:
	_crear_recogible(Recogible.Clase.TRAMPILLA, "res://assets/objetos/trampilla.png", Sala.CENTRO)
	_poner_respiro(2)
	mostrar_cartel(Idioma.t("DESFILE DE JEFES"), Idioma.t("INVITA LA CASA: UNA CARTA Y UN OBJETO."))


## Lo que se elige. Con grupo_objetos 1, la carta y los objetos van juntos: coger uno retira los demás.
func _poner_respiro(grupo_objetos: int) -> void:
	var vistos: Array = []
	for i in _indices_botin():
		var x := -80.0 if i == 0 else 80.0
		var carta := _crear_recogible(Recogible.Clase.CARTA, Progreso.ruta_dorso(), Sala.CENTRO + Vector2(x, -22))
		carta.datos = {"cuantas": 3, "suerte": 0.8, "etiqueta": "respiro", "respiro": 1}
		if Juego.coop:
			_dar_dueno(carta, i)
		for k in 2:
			var id := Juego.robar_objeto(vistos,
					Juego.azar_para(int(actual.semilla), "respiro%d%s" % [k, Juego.sufijo(i)]))
			if id != "":
				vistos.append(id)
				var o := _crear_objeto_suelo(id, Sala.CENTRO + Vector2(x, 34 + 56 * k), i if Juego.coop else -1)
				o.datos["respiro"] = grupo_objetos


## Has cogido algo del respiro: lo demás que era para ti, fuera.
func _cerrar_respiro(cogido: Recogible) -> void:
	for r in _recogibles.get_children():
		if (r != cogido and int(r.datos.get("respiro", 0)) == int(cogido.datos.respiro)
				and int(r.datos.get("dueno", -1)) == int(cogido.datos.get("dueno", -1))):
			r.queue_free()


func _crear_salida_jefe(recien_ganado := false) -> void:
	_crear_recogible(Recogible.Clase.TRAMPILLA, "res://assets/objetos/trampilla.png", Sala.CENTRO)
	# Un premio para cada uno (en pareja, a un lado y al otro de la trampilla).
	for i in _indices_botin():
		if recien_ganado or not actual.get(Juego.clave("premio_cogido", i), true):
			var id := _premio_de(i)
			if id != "":
				_crear_objeto_suelo(id, Sala.CENTRO + Vector2(-80 if i == 0 else 80, 0), i if Juego.coop else -1)


## El objeto del premio de ese jugador en esta sala (se decide una vez y se guarda). El del J2
## no repite el del J1.
func _premio_de(i: int) -> String:
	var id: String = actual.get(Juego.clave("premio", i), "")
	if id == "":
		var excluir: Array = []
		if i == 1 and String(actual.get("premio", "")) != "":
			excluir.append(String(actual.premio))
		id = Juego.robar_objeto(excluir, Juego.azar_para(int(actual.semilla), "premio" + Juego.sufijo(i)))
		actual[Juego.clave("premio", i)] = id
		actual[Juego.clave("premio_cogido", i)] = false
	return id


func _crear_evento() -> void:
	var r := _crear_recogible(Recogible.Clase.EVENTO, "res://assets/personajes/npc.png", Sala.CENTRO)
	r.hframes = 6
	r.frame = PanelEvento.TIPOS.find(actual.evento)
	r.scale = Vector2(2, 2)


func _al_cerrar_evento(carta: String) -> void:
	actual[Juego.clave("evento_hecho")] = true  # el titular es quien lo abrió
	get_tree().paused = false
	if carta != "":
		_dar_carta(carta)


# ------------------------------------------------------------ sala de apuestas
## La tragaperras y la ruleta. Si una tirada trajo una emboscada y se cerró el juego en
## mitad de la pelea, al volver a entrar empieza otra vez: recargar no la evita.
func _crear_apuestas() -> void:
	for maquina in Sala.MAQUINAS:
		var ruta := ("res://assets/objetos/tragaperras.png" if maquina == "tragaperras"
				else "res://assets/objetos/mesa_ruleta.png")
		var r := _crear_recogible(Recogible.Clase.MAQUINA, ruta, Sala.MAQUINAS[maquina])
		r.datos = {"maquina": maquina}
	_entregar_carta_apuestas.call_deferred()
	if not actual.limpia:
		_empezar_emboscada()


## La máquina que tienes al lado (para E y el botón táctil), o null.
## En cooperativo, la que tiene al lado ese jugador (sin decir quién, cualquiera de los dos).
func maquina_a_mano(quien: Node2D = null) -> Recogible:
	if actual.get("tipo") != TIPO.APUESTAS or en_combate or get_tree().paused or Red.espejo:
		return null
	for r in _recogibles.get_children():
		if not r.is_queued_for_deletion() and r.clase == Recogible.Clase.MAQUINA and _toca(r, quien):
			return r
	return null


func jugar_maquina(r: Recogible, quien: Node2D = null) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_ACCION, "interactuar"])
		return
	if r == null or _panel_apuestas.visible or en_combate:
		return
	_tomar_panel(quien if quien != null else r.quien_toca())
	_hint_maquina = ""
	_aviso.text = ""
	get_tree().paused = true
	Sonido.tocar("clic")
	_panel_apuestas.abrir(String(r.datos.maquina), actual)


func _al_cerrar_apuestas() -> void:
	get_tree().paused = false
	_entregar_carta_apuestas()
	if actual.get("emboscada", false) and not actual.limpia:
		_empezar_emboscada()
	_guardar_punto()


## La carta que ganaste con la fila llena: ahora eliges qué cambiar.
func _entregar_carta_apuestas() -> void:
	if _panel_apuestas.visible:
		return
	# Una pendiente por jugador; si la de uno exige elegir qué cambiar, la otra espera.
	for i in _indices_botin():
		var k := Juego.clave("carta_pendiente", i)
		var carta := String(actual.get(k, ""))
		if carta == "":
			continue
		actual[k] = ""
		if Juego.coop and i < jugadores.size():
			_tomar_panel(jugadores[i])
		_dar_carta(carta, i)
		return


## Tres pistolas en la tragaperras: los matones de la casa. Una pelea corta (dos oleadas
## como mucho) y sin propina; mientras dura, las máquinas no se pueden usar.
func _empezar_emboscada() -> void:
	_empezar_combate()
	_oleadas = _oleadas.slice(0, 2)
	_oleadas_total = _oleadas.size()
	_sala_previstos = 0
	for grupo in _oleadas:
		_sala_previstos += grupo.size()
	_propina_t = 0.0
	mostrar_cartel(Idioma.t("¡EMBOSCADA!"), Idioma.t("LOS MATONES DE LA CASA VIENEN A COBRAR"))


func _actualizar_hint_maquina() -> void:
	if actual.get("tipo") != TIPO.APUESTAS:
		return
	var r := maquina_a_mano()
	var texto := ""
	if r != null and not Juego.tactil:
		var ayuda := "%s: JUGAR A LA TRAGAPERRAS" if r.datos.maquina == "tragaperras" else "%s: JUGAR A LA RULETA"
		texto = Idioma.t(ayuda) % _tecla_interactuar()
	if texto == _hint_maquina:
		return
	if _aviso.text == _hint_maquina:
		_aviso.text = texto
	_hint_maquina = texto


func _crear_cofre() -> void:
	if Juego.coop and jugadores.size() > 1:
		for i in _indices_botin():
			var cofre := _crear_recogible(Recogible.Clase.COFRE, "res://assets/objetos/cofre.png",
					Sala.CENTRO + Vector2(-76 + 32 * i, 0))
			cofre.hframes = 2
			cofre.frame = 1 if actual.get(_clave_cofre(i), false) else 0
			_dar_dueno(cofre, i)
		return
	var c := _crear_recogible(Recogible.Clase.COFRE, "res://assets/objetos/cofre.png", Sala.CENTRO + Vector2(-46, 0))
	c.hframes = 2
	c.frame = 1 if actual.cofre_abierto else 0


## Lo suelto en pareja que es de uno solo: lleva su dueño y se tiñe de su color.
func _dar_dueno(r: Recogible, i: int) -> void:
	r.datos["dueno"] = i
	if i >= jugadores.size():
		return
	var color: Color = jugadores[i].color_jugador()
	# Solo el dibujo propio (la moneda, el pedestal): el icono y el precio conservan su color.
	r.self_modulate = Color.WHITE.lerp(color, 0.55 if r.clase == Recogible.Clase.MONEDA else 0.3)
	if r.clase == Recogible.Clase.MONEDA:
		return
	var letra := Label.new()
	letra.text = Idioma.t("J1") if i == 0 else Idioma.t("J2")
	letra.add_theme_color_override("font_color", color)
	letra.add_theme_color_override("font_outline_color", Color8(20, 16, 30))
	letra.add_theme_constant_override("outline_size", 2)
	letra.position = POS_DUENO.get(r.clase, Vector2(-5, 8))
	r.add_child(letra)


## Sufijo de las etiquetas de azar: el J1 (y el solitario) no lo llevan, así que su botín es el de siempre.
func _sufijo(i: int) -> String:
	return Juego.sufijo(i)


func _clave_cofre(i: int) -> String:
	return Juego.clave("cofre_abierto", i)


func _crear_premio_tesoro() -> void:
	for i in _indices_botin():
		if actual.get(Juego.clave("premio_cogido", i), false):
			continue
		var id := _premio_de(i)
		if id != "":
			_crear_objeto_suelo(id, Sala.CENTRO + Vector2(46 + 32 * i, 0), i if Juego.coop else -1)


func _crear_objeto_suelo(id: String, posicion: Vector2, dueno := -1, del_bote := false) -> Recogible:
	var r := _crear_recogible(Recogible.Clase.OBJETO, "res://assets/objetos/pedestal.png", posicion)
	r.datos = {"id": id, "bote": del_bote}
	if dueno >= 0 and Juego.coop:
		_dar_dueno(r, dueno)
	r.offset = Vector2(0, 8)
	_ver_objeto(id)
	if objeto_completa(id, dueno) != "":
		r.add_child(Brillo.new(Vector2(0, -12), 12.0))
	var icono := Sprite2D.new()
	icono.texture = ObjetosDB.textura(id)
	icono.scale = Vector2(2, 2)
	icono.position = Vector2(0, -12)
	r.add_child(icono)
	return r


func _crear_tienda() -> void:
	if actual.tienda.is_empty():
		_llenar_tienda()
	_pintar_tienda()


func _llenar_tienda() -> void:
	var ya_ofrecidos: Array = []
	# En pareja la tienda es entera para cada uno (cartas, objeto, corazón, ranura, órdago y
	# barajar), con sus precios; en solitario, la de siempre.
	for i in _indices_botin():
		var rng := Juego.azar_para(int(actual.semilla), "tienda" + _sufijo(i))
		var suyo := {"dueno": i} if Juego.coop else {}
		for id in Juego.robar_cartas(3, 0.0, rng, i):
			actual.tienda.append({"id": id,
					"precio": Juego.precio_final(CartasDB.PRECIO_RAREZA[CartasDB.CARTAS[id].rareza], i)}.merged(suyo))
		var objeto := Juego.robar_objeto(ya_ofrecidos, rng)
		if objeto != "":
			ya_ofrecidos.append(objeto)
			actual.tienda.append({"id": PREFIJO_OBJETO + objeto,
					"precio": Juego.precio_final(ObjetosDB.PRECIO, i)}.merged(suyo))
		if not Juego.clausula("sin_cura"):
			actual.tienda.append({"id": ARTICULO_CORAZON, "precio": Juego.precio_final(PRECIO_CORAZON, i)}.merged(suyo))
		actual.tienda.append({"id": ARTICULO_RANURA, "precio": Juego.precio_final(PRECIO_RANURA, i)}.merged(suyo))
		actual.tienda.append({"id": ARTICULO_ORDAGO, "precio": Juego.precio_final(PRECIO_ORDAGO, i)}.merged(suyo))
		actual.tienda.append({"id": ARTICULO_REBARAJAR, "precio": PRECIO_REBARAJAR}.merged(suyo))


## En pareja: la tienda de cada uno en su mitad (J1 a la izquierda, J2 a la derecha), con las
## cartas y el objeto arriba y lo demás debajo. Las tiendas antiguas (artículos sin dueño)
## se pintan en una fila común más abajo.
func _pintar_tienda() -> void:
	var total: int = actual.tienda.size()
	var grupos := {}
	if Juego.coop:
		for i in total:
			var dueno := int(actual.tienda[i].get("dueno", -1))
			var id: String = actual.tienda[i].id
			var arriba := CartasDB.CARTAS.has(id) or id.begins_with(PREFIJO_OBJETO)
			var clave := Vector2i(dueno, 0 if arriba or dueno < 0 else 1)
			if not grupos.has(clave):
				grupos[clave] = []
			grupos[clave].append(i)
	for i in total:
		var articulo: Dictionary = actual.tienda[i]
		if articulo.get("vendido", false):
			continue
		var dueno := -1
		var p := Vector2(320 + (i - (total - 1) * 0.5) * 72.0, 136)
		if Juego.coop:
			dueno = int(articulo.get("dueno", -1))
			var id: String = articulo.id
			var arriba := CartasDB.CARTAS.has(id) or id.begins_with(PREFIJO_OBJETO)
			var fila: Array = grupos[Vector2i(dueno, 0 if arriba or dueno < 0 else 1)]
			var k := fila.find(i)
			if dueno >= 0:
				p = Vector2((160.0 + 320.0 * dueno) + (k - (fila.size() - 1) * 0.5) * 64.0, 112 if arriba else 196)
			else:
				p = Vector2(320 + (k - (fila.size() - 1) * 0.5) * 72.0, 250)
		var r := _crear_recogible(Recogible.Clase.ARTICULO, "res://assets/objetos/pedestal.png", p)
		r.datos = articulo
		if Juego.coop and dueno >= 0:
			_dar_dueno(r, dueno)
		r.offset = Vector2(0, 8)
		r.add_child(_icono_articulo(String(articulo.id), dueno))
		r.add_child(_etiqueta_precio(int(articulo.precio),
				jugadores[dueno].color_jugador() if Juego.coop and dueno >= 0 else Color8(247, 198, 74)))


func _icono_articulo(id: String, dueno := -1) -> Sprite2D:
	var icono := Sprite2D.new()
	icono.position = Vector2(0, -22)
	if id.begins_with(PREFIJO_OBJETO):
		icono.texture = ObjetosDB.textura(id.trim_prefix(PREFIJO_OBJETO))
		icono.scale = Vector2(2, 2)
		icono.position = Vector2(0, -12)
		_ver_objeto(id.trim_prefix(PREFIJO_OBJETO))
		if objeto_completa(id.trim_prefix(PREFIJO_OBJETO), dueno) != "":
			icono.add_child(Brillo.new(Vector2.ZERO, 6.0))
		return icono
	match id:
		ARTICULO_CORAZON:
			icono.texture = load("res://assets/objetos/corazon.png")
			icono.hframes = 3
			icono.scale = Vector2(2, 2)
			icono.position = Vector2(0, -12)
		ARTICULO_RANURA:
			icono.texture = load("res://assets/cartas/_cerrada.png")
		ARTICULO_REBARAJAR:
			icono.texture = load("res://assets/objetos/rebarajar.png")
			icono.position = Vector2(0, -12)
		ARTICULO_ORDAGO:
			icono.texture = Jugo.textura("res://assets/objetos/ordago.png")
			icono.scale = Vector2(2, 2)
			icono.position = Vector2(0, -12)
		_:
			icono.texture = CartasDB.textura(id)
	return icono


## El precio: el número y al lado la moneda.
func _etiqueta_precio(cantidad: int, color := Color8(247, 198, 74)) -> Node2D:
	var grupo := Node2D.new()
	grupo.position = Vector2(0, 19)
	var numero := Label.new()
	numero.text = str(cantidad)
	numero.add_theme_color_override("font_color", color)
	var ancho: float = Juego.fuente.get_string_size(numero.text).x
	var total := ancho + 2.0 + 8.0
	numero.position = Vector2(-total * 0.5, 0)
	grupo.add_child(numero)
	var moneda := Sprite2D.new()
	moneda.texture = load("res://assets/objetos/moneda.png")
	moneda.hframes = 4
	moneda.centered = false
	moneda.position = Vector2(-total * 0.5 + ancho + 2.0, 1)
	grupo.add_child(moneda)
	return grupo


func _actualizar_hint_tienda() -> void:
	if actual.get("tipo") != TIPO.TIENDA:
		return
	for i in _indices_botin():
		var quien: Node2D = jugadores[i] if Juego.coop else null
		var articulo := _articulo_cerca(quien)
		if articulo == null:
			if _articulo_mostrado[i] != "":
				_articulo_mostrado[i] = ""
				poner_info(i, {})
				if _articulo_mostrado.all(func(a): return a == ""):
					_aviso.text = ""
			continue
		var id: String = articulo.datos.id
		if id != _articulo_mostrado[i]:
			_articulo_mostrado[i] = id
			_aviso.text = "" if Juego.tactil else Idioma.t("%s: COMPRAR") % _tecla_interactuar()
			poner_info(i, _info_articulo(id))


func _articulo_cerca(quien: Node2D = null) -> Recogible:
	for r in _recogibles.get_children():
		if r.is_queued_for_deletion():
			continue
		if r.clase == Recogible.Clase.ARTICULO and _toca(r, quien):
			return r
	return null


## ¿Toca ese jugador el recogible? Sin decir cuál, cualquiera de los que sigan en pie.
func _toca(r: Recogible, quien: Node2D) -> bool:
	if quien == null:
		return r.tocando()
	if Juego.coop and r.datos.has("dueno") and int(r.datos.dueno) != quien.indice:
		return false
	return not quien.caido and r.position.distance_to(quien.position) <= Recogible.RADIO[r.clase]


func _info_articulo(id: String) -> Dictionary:
	var info := {"origen": "tienda"}
	if id.begins_with(PREFIJO_OBJETO):
		var objeto := id.trim_prefix(PREFIJO_OBJETO)
		info["nombre"] = ObjetosDB.nombre(objeto)
		info["desc"] = ObjetosDB.descripcion(objeto)
		return info
	match id:
		ARTICULO_CORAZON:
			info["nombre"] = Idioma.t("Corazón")
			info["desc"] = Idioma.t("Recuperas un corazón.")
		ARTICULO_RANURA:
			info["nombre"] = Idioma.t("Ranura Extra")
			info["desc"] = Idioma.t("Una ranura más en la fila de cartas.")
		ARTICULO_REBARAJAR:
			info["nombre"] = Idioma.t("Volver a Barajar")
			info["desc"] = Idioma.t("Cambia las cartas de la tienda. Cada vez cuesta más.")
		ARTICULO_ORDAGO:
			info["nombre"] = Idioma.t("Órdago")
			info["desc"] = Idioma.t("Uno más para la reserva: borra todas las balas enemigas y aparta a todos.")
		_:
			info["nombre"] = CartasDB.nombre(id)
			info["desc"] = CartasDB.descripcion(id)
	return info


func _unhandled_input(evento: InputEvent) -> void:
	var del_mando: String = Mando.accion(evento)  # Start pausa, Y interactúa, X o LB órdago
	if ((evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE)
			or del_mando == "pausa"):
		quizas_pausar()
		return
	if get_tree().paused:
		return
	if Juego.coop:
		_acciones_coop(evento, del_mando)
		return
	match del_mando:
		"interactuar":
			_interactuar()
			return
		"ordago":
			lanzar_ordago()
			return
	if not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	if Teclas.es("interactuar", evento.physical_keycode):
		_interactuar()
	elif Teclas.es("ordago", evento.physical_keycode):
		lanzar_ordago()


## Lo que hay que pulsar para interactuar, para las ayudas: el botón del mando si es lo último
## que se ha tocado; si no, la tecla elegida (la E del J1 si el teclado está repartido).
func _tecla_interactuar() -> String:
	if Mando.activo:
		return Mando.nombre("interactuar")
	if Juego.coop and not jugadores.is_empty() and jugadores[0].entrada == Mando.TECLADO_IZQ:
		return "E"
	return Teclas.nombre("interactuar")


## La E (o el botón de interactuar del mando): comprar lo que tienes delante o volcar una mesa.
func _interactuar(quien: Node2D = null) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_ACCION, "interactuar"])  # comprar, jugar o volcar: lo decide el anfitrión
		return
	if quien != null and quien.caido:
		return
	var articulo := _articulo_cerca(quien)
	var maquina := maquina_a_mano(quien)
	if maquina != null:
		jugar_maquina(maquina, quien)
	elif articulo != null:
		comprar(articulo, quien)
	else:
		_sala.volcar_cerca((quien if quien != null else jugador).position, 12.0, _horda)


## Sin tipo: en el invitado no hay artículos de verdad, solo el aviso del anfitrión de que
## tiene algo al lado (y entonces vale cualquier cosa que no sea null).
func articulo_a_mano():
	if Red.espejo:
		return self if a_mano_espejo else null
	if actual.get("tipo") != TIPO.TIENDA:
		return null
	return _articulo_cerca()


## Online: ¿tiene ese jugador algo que comprar o a lo que jugar al lado? (para su botón táctil)
func algo_a_mano(quien: Node2D) -> bool:
	if quien == null or get_tree().paused:
		return false
	return (actual.get("tipo") == TIPO.TIENDA and _articulo_cerca(quien) != null) or maquina_a_mano(quien) != null


## Esc no hace nada mientras eliges carta o estás en una pantalla de fin de partida.
func quizas_pausar() -> void:
	if get_tree().paused and not _pareja.pausa_prestada():
		return
	if _cinematica != null and _cinematica.en_curso():
		_cinematica.saltar()
	get_tree().paused = true
	_menu.abrir_pausa()
	_pareja.avisar_pausa(true)


## La superposición de Steam tapa el juego: se pausa como con Esc (si ya estaba parado, nada).
func _al_cambiar_superposicion(activa: bool) -> void:
	if activa:
		quizas_pausar()


## Algo de este ordenador tiene la partida parada: el menú, un panel, el final...
func algo_pausa() -> bool:
	return _menu.visible or _panel_abierto() or _pantalla.visible or not _espera_j2.is_empty()


func panel_a_la_vista() -> bool:
	return _panel_abierto()


## El jugador de este ordenador (en el invitado de una partida online, el J2).
func mio() -> Node2D:
	return jugador2 if Red.espejo and jugador2 != null else jugador


func poner_letrero(texto: String) -> void:
	_letrero_coop.text = texto
	_letrero_coop.visible = texto != ""


func retenir() -> void:
	for j in jugadores:
		_tenir(j)


func comprar(r, quien: Node2D = null) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_ACCION, "interactuar"])
		return
	if quien == null:
		quien = r.quien_toca() if Juego.coop else jugador
	if quien == null:
		quien = jugador
	var i: int = quien.indice if Juego.coop else 0
	if Juego.coop and r.datos.has("dueno") and int(r.datos.dueno) != i:
		return  # el pedestal es del otro
	var id: String = r.datos.id
	var motivo := _motivo_para_no_vender(id, i)
	if motivo == "" and not Juego.gastar_oro(int(r.datos.precio), i):
		motivo = Idioma.t("NO TE LLEGA")
	if motivo != "":
		_aviso.text = motivo
		return
	Sonido.tocar("comprar")
	if id == ARTICULO_REBARAJAR:
		_rebarajar(r, i)
		return
	r.datos["vendido"] = true
	r.queue_free()
	_tomar_panel(quien)  # si la carta no cabe, elige quien la ha comprado
	_articulo_mostrado[i] = ""
	_aviso.text = ""
	poner_info(i, {})
	if id.begins_with(PREFIJO_OBJETO):
		_recoger_objeto(id.trim_prefix(PREFIJO_OBJETO), i)
		return
	match id:
		ARTICULO_CORAZON: Juego.curar(2, i)  # para quien lo compra
		ARTICULO_RANURA: Juego.anadir_ranura(i)
		ARTICULO_ORDAGO: Juego.ganar_ordagos(1)
		_: _dar_carta(id, i)


## Por qué el jugador i no puede llevarse ese artículo aunque tenga dinero ("" si puede).
func _motivo_para_no_vender(id: String, i: int) -> String:
	var motivo := ""
	if id == ARTICULO_CORAZON and Juego.vida_de(i) >= Juego.vida_max_de(i):
		motivo = Idioma.t("YA TIENES LA VIDA LLENA")
	elif id == ARTICULO_RANURA and Juego.cartas_de(i).size() >= Juego.ranuras_tope():
		motivo = Idioma.t("NO CABEN MÁS RANURAS")
	elif CartasDB.CARTAS.has(id) and Juego.carta_al_tope(id, -1, i):
		motivo = Idioma.t("YA NO CABEN MÁS DE ESA CARTA")
	elif id == ARTICULO_REBARAJAR and not _quedan_cartas_por_rebarajar(i):
		motivo = Idioma.t("NO QUEDAN CARTAS QUE REBARAJAR")
	return motivo


## En la tienda queda alguna carta sin vender que el jugador i pueda rebarajar (en pareja, solo las suyas).
func _quedan_cartas_por_rebarajar(i: int) -> bool:
	for a in actual.tienda:
		if (CartasDB.CARTAS.has(a.id) and not a.get("vendido", false)
				and (not Juego.coop or int(a.get("dueno", i)) == i)):
			return true
	return false


func _rebarajar(r: Recogible, quien := 0) -> void:
	r.datos["precio"] = int(r.datos.precio) + 3
	# Cada vez que rebarajas sale la siguiente tanda de esa tienda: la misma para todos.
	# En pareja cada uno lleva su cuenta y solo cambian las cartas del que paga.
	var clave := "rebarajadas" + ("1" if Juego.coop and quien == 1 else "")
	var veces := int(actual.get(clave, 0)) + 1
	actual[clave] = veces
	var nuevas := Juego.robar_cartas(3, 0.0,
			Juego.azar_para(int(actual.semilla), "rebarajar%d" % veces + _sufijo(quien)), quien)
	var i := 0
	for articulo in actual.tienda:
		if Juego.coop and int(articulo.get("dueno", quien)) != quien:
			continue
		if i < nuevas.size() and CartasDB.CARTAS.has(articulo.id) and not articulo.get("vendido", false):
			articulo["id"] = nuevas[i]
			articulo["precio"] = Juego.precio_final(CartasDB.PRECIO_RAREZA[CartasDB.CARTAS[nuevas[i]].rareza], quien)
			i += 1
	for hijo in _recogibles.get_children():
		if hijo.clase == Recogible.Clase.ARTICULO:
			hijo.queue_free()
	_articulo_mostrado = ["", ""]
	_pintar_tienda()


func _recoger_objeto(id: String, i := -1) -> void:
	# Primero el cartel del objeto: si completa un conjunto, el de la transformación lo pisa.
	mostrar_cartel(ObjetosDB.nombre(id), ObjetosDB.descripcion(id))
	Sonido.tocar("objeto")
	Juego.dar_objeto(id, i)
	_ajustar_mesas()


## Te falta una pieza para una transformación (ya conocida, o llevas 10 partidas).
func _al_quedar_a_un_paso(id: String) -> void:
	_hud.avisar_paso(id)
	Sonido.tocar("mult", 1.4, -4.0)


func _al_transformarse(id: String) -> void:
	var datos: Dictionary = ObjetosDB.TRANSFORMACIONES[id]
	mostrar_cartel(Idioma.t(datos.nombre).to_upper(), Idioma.t(datos.desc))
	Sonido.tocar("transformacion")
	if not jugadores.is_empty():
		_tintar_con(jugadores[mini(Juego.dueno_transformacion(id), jugadores.size() - 1)], id)


func recogido(r: Recogible, quien: Node2D = null) -> void:
	# Lo de la sala que acabas de dejar se borra al final del fotograma: ya no se coge.
	if r.is_queued_for_deletion():
		return
	if quien == null:
		quien = jugador
	var i: int = quien.indice if Juego.coop else 0
	if Juego.coop and r.datos.has("dueno") and int(r.datos.dueno) != i:
		return  # es del otro
	if int(r.datos.get("respiro", 0)) > 0:
		_cerrar_respiro(r)
	match r.clase:
		Recogible.Clase.MONEDA:
			var valor := 1 + int(Juego.stat("moneda_extra", i))
			Juego.ganar_oro(valor, i)
			Progreso.sumar("monedas", valor)
			Sonido.tocar("moneda", randf_range(0.95, 1.2), -6.0)
			r.queue_free()
		Recogible.Clase.CORAZON:
			# El medio corazón que suelta un élite: si vas lleno, se queda en el suelo.
			if Juego.vida_de(i) >= Juego.vida_max_de(i):
				return
			r.queue_free()
			Juego.curar(1, i)  # para quien lo coge
			Sonido.tocar("objeto", 1.2)
		Recogible.Clase.CARTA:
			r.queue_free()
			_tomar_panel(quien)
			Sonido.tocar("carta_coger")
			if r.datos.has("fija"):  # la que la Crupier le ha robado al jefe
				actual[Juego.clave("robada_cogida", i)] = true
				abrir_selector([String(r.datos.fija)], Idioma.t("CARTA ROBADA AL JEFE"))
				return
			# La del Bote ofrece más y mejores; la de siempre, dos.
			abrir_selector(Juego.robar_cartas(int(r.datos.get("cuantas", 2)), float(r.datos.get("suerte", 0.0)),
					Juego.azar_para(int(actual.semilla), String(r.datos.get("etiqueta", "eleccion")) + _sufijo(i)), i),
					Idioma.t("ELIGE UNA CARTA"))
		Recogible.Clase.EVENTO:
			if actual.get(Juego.clave("evento_hecho", i), false) or _panel.visible:
				return
			_tomar_panel(quien)
			get_tree().paused = true
			_panel.abrir(actual.evento, Juego.azar_para(int(actual.semilla), "evento" + _sufijo(i)))
		Recogible.Clase.COFRE:
			if actual.get(_clave_cofre(i), false):
				return
			actual[_clave_cofre(i)] = true
			_tomar_panel(quien)
			r.frame = 1
			Sonido.tocar("carta_coger")
			abrir_selector(Juego.robar_cartas(3, 1.5, Juego.azar_para(int(actual.semilla), "cofre" + _sufijo(i)), i),
					Idioma.t("¡TESORO!"))
		Recogible.Clase.OBJETO:
			if not r.datos.get("bote", false):  # el del Bote no gasta el premio del jefe
				actual[Juego.clave("premio_cogido", i)] = true
			r.queue_free()
			_recoger_objeto(String(r.datos.id), i)
		Recogible.Clase.BOTE:
			_cobrar_bote(r)
		Recogible.Clase.TRAMPILLA:
			r.queue_free()
			_bajar_piso()


## El desfile no baja pisos: pasa al jefe siguiente, o gana si ya no quedan.
func _siguiente_jefe() -> void:
	if Juego.ronda >= Juego.orden_jefes.size():
		_ganar()
		return
	Juego.poner_ronda(Juego.ronda + 1)
	Juego.rellenar_ordagos()
	for i in _indices_botin():
		Juego.ganar_oro(int(Juego.oro_de(i) * Juego.stat("intereses", i)), i)
	Sonido.tocar("bajar")
	_generar_piso()


func _bajar_piso() -> void:
	if Juego.desfile:
		_siguiente_jefe()
		return
	if Juego.golpes == Juego.golpes_piso:
		Juego.marcar_logro("golpe_perfecto")
	Juego.golpes_piso = Juego.golpes
	if Juego.piso >= Juego.PISOS_TOTALES and not Juego.infinito:
		Juego.golpes_piso = -1  # si sigue en el infinito, este piso ya está contado
		_ganar()
		return
	Juego.piso += 1
	Juego.rellenar_ordagos()
	for i in _indices_botin():
		Juego.ganar_oro(int(Juego.oro_de(i) * Juego.stat("intereses", i)), i)
	Sonido.tocar("bajar")
	var aviso_deuda := Juego.cobrar_deuda()
	_generar_piso()
	Sonido.musica("piso")  # cada piso tiene su pista (Sonido.VARIANTES)
	if aviso_deuda != "":
		_aviso.text = aviso_deuda


func abrir_selector(ids: Array, titulo: String) -> void:
	get_tree().paused = true
	_selector.abrir(ids, titulo)


func _al_elegir_carta(id: String) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_ELEGIR, id])  # la carta la da el anfitrión, y él cierra el selector
		return
	Sonido.tocar("carta_coger")
	_selector.cerrar()
	_dar_carta(id)
	if not sustituyendo():
		get_tree().paused = false


## La carta es de ese jugador (sin decirlo, del titular). Si no cabe, elige qué cambiar.
func _dar_carta(id: String, i := -1) -> void:
	if Juego.carta_al_tope(id, -1, i):  # la tercera copia no entra: te la compran
		Juego.ganar_oro(Apuestas.CARTA_SOBRANTE, i)
		Sonido.tocar("comprar")
		_aviso.text = Idioma.t("YA LLEVAS LAS QUE CABEN DE ESA: TE LA COMPRAN POR %d.") % Apuestas.CARTA_SOBRANTE
		return
	if Juego.anadir_carta(id, i):
		return
	get_tree().paused = true
	_carta_pendiente = id
	_poner_sustituir(i)


func _al_sustituir(ranura: int) -> void:
	if Red.espejo:
		_pareja.pedir([Pareja.I_SUSTITUIR, ranura])
		return
	var i: int = _sustituyendo if _sustituyendo >= 0 else Juego.titular
	if Juego.dejaria_sin_ataques(ranura, _carta_pendiente, i):
		_aviso.text = Idioma.t("NECESITAS AL MENOS UNA CARTA DE ATAQUE")
		return
	if Juego.carta_al_tope(_carta_pendiente, ranura, i):
		_aviso.text = Idioma.t("YA NO CABEN MÁS DE ESA CARTA")
		return
	_aviso.text = ""
	Juego.sustituir_carta(ranura, _carta_pendiente, i)
	_cerrar_selector()


func _cerrar_selector() -> void:
	if Red.espejo:  # saltar la carta o no cambiar ninguna: también lo decide el anfitrión
		_pareja.pedir([Pareja.I_SUSTITUIR, -1] if sustituyendo() else [Pareja.I_ELEGIR, ""])
		return
	_selector.cerrar()
	_quitar_sustituir()
	_carta_pendiente = ""
	get_tree().paused = false
	if Juego.coop and actual.get("tipo") == TIPO.APUESTAS:
		_entregar_carta_apuestas.call_deferred()  # la carta pendiente del otro, si la hay


func _perder() -> void:
	Sonido.tocar("derrota")
	_acabar(false)


func _ganar() -> void:
	if not Juego.desfile:  # el desfile lleva su propia cuenta
		Juego.novedades += Progreso.al_ganar(Juego.mesa, Juego.extremo, Juego.personaje, Juego.calor())
	_acabar(true)


func _acabar(gano: bool) -> void:
	_parar_combate()
	_jugo.limpiar()
	get_tree().paused = true
	Sonido.musica("")
	Guardado.borrar()
	# Las derrotas seguidas (para el Dueño): ganar las borra; morir en el infinito no cuenta.
	if Juego.desfile:
		pass
	elif gano:
		Progreso.contadores["derrotas_seguidas"] = 0
	elif not Juego.infinito:
		Progreso.sumar("derrotas_seguidas", 1)
	if Juego.desfile:
		Progreso.registrar_desfile(Juego.personaje, Juego.resumen_desfile(gano))
	elif Juego.infinito:
		Progreso.registrar_infinito(Juego.piso)
	else:
		Juego.novedades += Progreso.al_terminar_partida()
	Juego.revisar_logros(gano and not Juego.desfile)  # los de ganar piden una partida de verdad
	if Juego.diario:
		var resumen := Juego.resumen_reto(gano)
		if Juego.reto_puntuable:
			Progreso.registrar_reto_puntuable(resumen)
			_online.enviar_reto(resumen)
		else:
			Progreso.registrar_practica(Juego.fecha_reto, int(resumen.puntos))
	_pareja.al_acabar(gano)
	_rotulo.callar()
	if gano and not Juego.desfile and FrasesDB.pistas_completas(Progreso.vistos.get("pistas", [])):
		_epilogo.mostrar(FrasesDB.ids_final())  # y al acabar, el marcador
		return
	_pantalla.mostrar_final(gano)


# ------------------------------------------------------------ pistas de transformación
## La transformación que completa ese objeto si lo coges, si se puede dar la pista; o "".
func objeto_completa(id: String, i := -1) -> String:
	var t := ObjetosDB.completa(id, Juego.objetos_de(i), Juego.transformaciones_de(i))
	return t if t != "" and ObjetosDB.pista_permitida(t) else ""


## Un objeto que se te ofrece (tienda, tesoro, premio) cuenta como pieza vista en la colección.
func _ver_objeto(id: String) -> void:
	if Progreso.ver("objetos", id):
		Progreso.guardar()


## Un halo suave que late detrás de un objeto que completaría una transformación.
## "centro" y "radio" van en el espacio del padre (el icono puede estar escalado).
class Brillo extends Node2D:
	var centro := Vector2.ZERO
	var radio := 10.0
	var _t := 0.0

	func _init(en: Vector2 = Vector2.ZERO, r: float = 10.0) -> void:
		centro = en
		radio = r
		show_behind_parent = true

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulso := 0.5 + 0.5 * sin(_t * 4.0)
		for i in 3:
			draw_circle(centro, radio * (1.0 + i * 0.4 + pulso * 0.3),
					Color(0.97, 0.78, 0.29, (0.24 - i * 0.07) * (0.6 + 0.4 * pulso)))


# ------------------------------------------------------------ cooperativo local
## Un letrero encima de todo (también del menú de pausa): esperar al J2 o el mando perdido.
func _crear_letrero_coop() -> void:
	_letrero_coop = Label.new()
	_letrero_coop.position = Vector2(0, 140)
	_letrero_coop.size = Vector2(640, 44)
	_letrero_coop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letrero_coop.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letrero_coop.add_theme_color_override("font_color", Color8(247, 236, 210))
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.08, 0.06, 0.12, 0.94)
	fondo.border_color = Color8(111, 195, 232)
	fondo.set_border_width_all(1)
	_letrero_coop.add_theme_stylebox_override("normal", fondo)
	_letrero_coop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letrero_coop.visible = false
	$UI.add_child(_letrero_coop)


## Pone a cada jugador en su sitio según la partida: uno solo (como siempre) o dos.
func _preparar_jugadores() -> void:
	if Juego.coop and jugador2 == null:
		_crear_j2()
	elif not Juego.coop and jugador2 != null:
		jugadores.erase(jugador2)
		jugador2.queue_free()
		jugador2 = null
		_jugo.poner_segundo(null)
	jugador.indice = 0
	jugador.en_coop = Juego.coop
	jugador.entrada = int(_coop_cfg.get("entrada1", Mando.TECLADO)) if Juego.coop else Mando.TODO
	jugador.tambien_teclado = false
	# Los dos cuerpos no chocan entre sí (sí con las paredes): así no se tapan una puerta.
	jugador.collision_layer = 0 if Juego.coop else 1
	if jugador2 != null:
		jugador2.indice = 1
		jugador2.en_coop = true
		jugador2.entrada = int(_coop_cfg.get("entrada2", Mando.TECLADO_DER))
		jugador2.collision_layer = 0
		jugador.tambien_teclado = jugador.entrada >= 0 and not Mando.es_teclado(jugador2.entrada)
	for j in jugadores:
		# Cooperativo online: al del otro ordenador no lo mueve nada de aquí.
		j.remoto = Juego.coop and j.entrada == Mando.REMOTO
		j.remoto_manda = j.remoto and not Red.espejo
		j.remoto_pos = j.position
		j.remoto_dir = Vector2.ZERO
		j.nombre_online = _nombre_online(j)
		if j.caido:
			j.levantar()
		j.caido = false
		j.reanimar = 0.0
		j.aplicar_personaje()
		j.queue_redraw()
	_configurar_filas()


## Online, encima de cada jugador sale su nombre (si lo tiene) en vez de "J1"/"J2".
func _nombre_online(j: Node2D) -> String:
	if not _red.en_pareja() or not Juego.coop:
		return ""
	return _red.companero if j.remoto else _online.nombre


func _crear_j2() -> void:
	jugador2 = load("res://scenes/player.tscn").instantiate()
	jugador2.name = "Player2"
	_mundo.add_child(jugador2)
	_mundo.move_child(jugador2, jugador.get_index() + 1)
	jugador2.sala = _sala
	jugador2.horda = _horda
	jugador2.ataques = _ataques
	jugador2.golpeado.connect(_al_golpear_jugador.bind(jugador2))
	jugador2.voltereta.connect(_jugo.al_rodar.bind(jugador2))
	jugador2.por_los_pelos.connect(_al_rozar_bala.bind(jugador2))
	jugador2.roce.connect(_al_rozar_sin_rodar)
	jugador2.porrazo.connect(_al_dar_porrazo)
	jugadores.append(jugador2)
	_jugo.poner_segundo(jugador2)


## Cuántos siguen en pie, sin contar a ese.
func _vivos_salvo(quien: Node2D) -> int:
	var n := 0
	for j in jugadores:
		if j != quien and not j.caido:
			n += 1
	return n


## Fuera de juego: se queda en el suelo hasta que el otro lo levante o se limpie la sala.
func _caer(quien: Node2D) -> void:
	quien.caer()
	Sonido.tocar("perder")
	_jugo.texto(quien.position + Vector2(0, -26),
			Idioma.t("¡%s FUERA DE JUEGO!")
			% (quien.nombre_online if quien.nombre_online != "" else Idioma.t("J1") if quien.indice == 0
			else Idioma.t("J2")), COLOR_LIMITE, true)


func _levantar(quien: Node2D, vida: int) -> void:
	var i: int = quien.indice
	Juego.poner_vida(i, clampi(vida, 1, Juego.vida_max_de(i)), Juego.vida_max_de(i))
	quien.levantar()
	_tenir(quien)


## Quedarse al lado del caído llena su barra; un golpe la corta y alejarse la vacía poco a poco.
func _actualizar_reanimacion(delta: float) -> void:
	for j in jugadores:
		if not j.caido:
			continue
		var al_lado := false
		for otro in jugadores:
			if otro != j and not otro.caido and otro.position.distance_to(j.position) <= REANIMAR_RADIO:
				al_lado = true
		if al_lado:
			j.reanimar += delta / REANIMAR_SEG
		else:
			j.reanimar = maxf(j.reanimar - delta / REANIMAR_SEG, 0.0)
		if j.reanimar >= 1.0:
			_levantar(j, REANIMAR_VIDA)
			Progreso.sumar("reanimaciones", 1)
			Sonido.tocar("objeto", 1.2)
			_jugo.texto(j.position + Vector2(0, -24), Idioma.t("¡REANIMADO!"), Color8(108, 207, 148), true)


## Adónde vuelan las monedas: la de un dueño, hacia él; si no, al jugador en pie más cercano.
func objetivo_moneda(pos: Vector2, dueno := -1) -> Node2D:
	if dueno >= 0 and Juego.coop and dueno < jugadores.size():
		return jugadores[dueno]
	return _horda.objetivo_para(pos)


## Los índices de quienes se reparten el botín: [0] en solitario, [0, 1] en pareja.
func _indices_botin() -> Array:
	return [0, 1] if Juego.coop and jugadores.size() > 1 else [0]


## A quién le toca lo siguiente que se reparte por turnos (monedas, carta de élite).
func _siguiente_dueno() -> int:
	var d := _turno_botin
	_turno_botin = 1 - _turno_botin
	return d


## Las dos filas de cartas: cada una con su motor. La del J2 solo se ve (y suena) en pareja.
func _crear_segunda_fila() -> void:
	_motor.indice = 0
	_motor2 = MotorCartas.new()
	_motor2.name = "Motor2"
	_motor2.indice = 1
	_motor2.ataques = _ataques
	_motor2.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_motor2)
	_barra.indice = 0
	_barra2 = BarraCartas.new()
	_barra2.name = "Barra2"
	_barra2.indice = 1
	_barra2.visible = false
	_barra2.con_sonido = false
	$UI.add_child(_barra2)
	$UI.move_child(_barra2, _barra.get_index() + 1)
	_barra.conectar_motor(_motor)
	_barra2.conectar_motor(_motor2)
	for b in [_barra, _barra2]:
		b.es_del_dueno = _es_del_dueno
		b.sustitucion_elegida.connect(_al_sustituir)
		b.sustitucion_cancelada.connect(_cerrar_selector)
	_hud.barra_de = barra_de


## La barra que enseña la fila de ese jugador en este ordenador (null si no la enseña).
func barra_de(i: int) -> BarraCartas:
	if _barra.compacta:
		return _barra2 if i == 1 else _barra
	return _barra if i == _barra.indice else null


## ¿Hay una carta pendiente de colocar (en cualquiera de las dos filas)?
func sustituyendo() -> bool:
	return _sustituyendo >= 0 or _barra.modo_sustituir or _barra2.modo_sustituir


## A quién le toca cambiar carta: pone su fila en modo sustituir.
func _poner_sustituir(i: int) -> void:
	var q: int = i if i >= 0 else Juego.titular
	_sustituyendo = q if Juego.coop else -1
	var b := barra_de(q)
	if b != null:
		b.modo_sustituir = true


func _quitar_sustituir() -> void:
	_sustituyendo = -1
	_barra.modo_sustituir = false
	_barra2.modo_sustituir = false


## Lo que señala ese jugador fuera de su fila (tienda, objetos): sale en su barra.
func poner_info(i: int, info: Dictionary) -> void:
	_info[i] = info
	var b := barra_de(i)
	if b != null:
		b.info_externa = info


## Cooperativo local: dos barras de media pantalla (J1 a la izquierda, J2 a la derecha). En
## solitario y en online, una sola barra a pantalla completa con la fila de este ordenador.
func _configurar_filas() -> void:
	var local: bool = Juego.coop and jugadores.size() > 1 and not _red.en_pareja()
	if local:
		_barra.indice = 0  # el índice antes que compacta: de él depende su sitio
		_barra.compacta = true
		_barra2.indice = 1
		_barra2.compacta = true
		_barra2.visible = true
		_barra.acepta_mando = _mando_de_fila.bind(0)
		_barra2.acepta_mando = _mando_de_fila.bind(1)
	else:
		_barra.indice = mio().indice if Juego.coop else 0
		_barra.compacta = false
		_barra2.visible = false
		_barra.acepta_mando = Callable()
		_barra2.acepta_mando = func(_ev: InputEvent) -> bool: return false  # oculta: no ordena


## ¿Es este evento de mando del jugador de esa fila?
func _mando_de_fila(evento: InputEvent, i: int) -> bool:
	var j := _jugador_de_evento(evento)
	return j != null and j.indice == i


func _arrancar_filas() -> void:
	_barra.en_combate = true
	_barra2.en_combate = true
	_motor.activo = true
	_motor2.activo = Juego.coop and jugador2 != null


func _parar_filas() -> void:
	_barra.en_combate = false
	_barra2.en_combate = false
	_motor.parar()
	_motor2.parar()
	_barra.parar_animacion()
	_barra2.parar_animacion()


## El que abre un panel (carta, cofre, evento, apuestas, sustituir) lo maneja hasta cerrarlo:
## lo que pulse el otro mientras tanto no cuenta. Y es el "titular" de las vidas del panel.
func _tomar_panel(quien: Node2D) -> void:
	if not Juego.coop or quien == null:
		return
	_dueno_panel = quien
	Juego.titular = quien.indice


func _soltar_panel() -> void:
	_dueno_panel = null
	Juego.titular = 0


func _panel_abierto() -> bool:
	return _selector.visible or sustituyendo() or _panel.visible or _panel_apuestas.visible


func _filtrar_panel(evento: InputEvent) -> void:
	if not _panel_abierto():
		if _dueno_panel != null and not Red.espejo:  # en el invitado, el dueño lo dice el anfitrión
			_soltar_panel()
		return
	if _dueno_panel == null or _menu.visible:
		return
	if not (evento is InputEventKey or evento is InputEventMouse or Mando.es_mando(evento)):
		return
	if _jugador_de_evento(evento) != _dueno_panel:
		get_viewport().set_input_as_handled()


## Lo mismo para la fila de cartas (qué carta cambiar), que lee el mando antes que main:
## sin cooperativo o sin dueño, cualquiera; si no, solo lo del que tiene el panel.
func _es_del_dueno(evento: InputEvent) -> bool:
	return not Juego.coop or _dueno_panel == null or _jugador_de_evento(evento) == _dueno_panel


## De qué jugador es un evento (en cooperativo): el de su mando o su trozo de teclado.
func _jugador_de_evento(evento: InputEvent) -> Node2D:
	for j in jugadores:
		if Mando.es_de(j.entrada, evento):
			return j
	if evento is InputEventKey or evento is InputEventMouse:
		for j in jugadores:
			if j.tambien_teclado:
				return j
	return null


## Interactuar y el órdago, cada uno con lo suyo. J2 con el teclado compartido: Fin (o Supr,
## o el 0 del teclado numérico) interactúa y Mayús derecha lanza el órdago.
func _acciones_coop(evento: InputEvent, del_mando: String) -> void:
	var quien := _jugador_de_evento(evento)
	if quien == null:
		return
	match del_mando:
		"interactuar":
			_interactuar(quien)
			return
		"ordago":
			lanzar_ordago(quien)
			return
	if not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	var k: Key = evento.physical_keycode
	if quien.entrada == Mando.TECLADO_DER:
		if Mando.J2_INTERACTUAR.has(k):
			_interactuar(quien)
		elif k == KEY_SHIFT and evento.location == KEY_LOCATION_RIGHT:
			lanzar_ordago(quien)
		return
	# El J1 del teclado repartido, las de siempre; con el teclado entero, las que haya elegido.
	var repartido: bool = quien.entrada == Mando.TECLADO_IZQ
	if (k == KEY_E) if repartido else Teclas.es("interactuar", k):
		_interactuar(quien)
	elif (k in [KEY_Q, KEY_F]) if repartido else Teclas.es("ordago", k):
		lanzar_ordago(quien)


## Un mando de la partida cooperativa se ha desconectado: pausa y aviso.
func _mando_perdido(disp: int) -> void:
	if not Juego.coop or not _espera_j2.is_empty():
		return
	for j in jugadores:
		if j.entrada != disp:
			continue
		if not get_tree().paused:
			quizas_pausar()
		_letrero_coop.text = (Idioma.t("MANDO DEL J1 DESCONECTADO") if j.indice == 0
				else Idioma.t("MANDO DEL J2 DESCONECTADO")) \
				+ "\n" + Idioma.t("VUELVE A CONECTARLO Y SIGUE")
		_letrero_coop.visible = true
		return


## Al continuar una partida cooperativa: el J2 pulsa en su mando (o en el teclado) para volver.
## Si el J1 acepta sin él, se sigue en solitario.
func _empezar_espera_j2(datos: Dictionary, reto_caducado: bool) -> void:
	var e1 := Mando.dispositivo if Mando.activo else Mando.TECLADO
	_espera_j2 = {"datos": datos, "caducado": reto_caducado, "entrada1": e1}
	if Juego.tactil and Input.get_connected_joypads().is_empty():
		_terminar_espera_j2({})  # en el móvil sin mandos no hay cooperativo
		return
	var solo := ((Idioma.t("%s: SEGUIR EN SOLITARIO") % Mando.nombre("aceptar")) if e1 >= 0
			else Idioma.t("ENTER: SEGUIR EN SOLITARIO"))
	var unirse := Idioma.t("J2: PULSA %s EN OTRO MANDO O EL 5 PARA UNIRTE") % Mando.nombre("pausa")
	_letrero_coop.text = Idioma.t("PARTIDA COOPERATIVA") + "\n" + unirse + "\n" + solo
	_letrero_coop.visible = true
	get_tree().paused = true


func _mirar_espera_j2(evento: InputEvent) -> void:
	var e1: int = _espera_j2.entrada1
	var cfg := {}
	var pulsado: bool = (evento is InputEventJoypadButton or evento is InputEventKey) and evento.pressed \
			and not (evento is InputEventKey and evento.echo)
	if not pulsado:
		return
	get_viewport().set_input_as_handled()
	# Como en la selección: START en otro mando, o el 5 (o Ctrl derecho) para unirse; lo demás es del J1.
	if evento is InputEventJoypadButton and evento.device != e1 and Mando.PAUSA.has(evento.button_index):
		cfg = {"entrada1": e1, "entrada2": evento.device}
	elif evento is InputEventKey and (evento.physical_keycode in [KEY_5, KEY_KP_5]
			or (evento.physical_keycode == KEY_CTRL and evento.location == KEY_LOCATION_RIGHT)):
		if e1 >= 0:
			cfg = {"entrada1": e1, "entrada2": Mando.TECLADO}
		else:
			cfg = {"entrada1": Mando.TECLADO_IZQ, "entrada2": Mando.TECLADO_DER}
	elif Mando.tecla(evento) in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_terminar_espera_j2({})
		return
	else:
		if evento is InputEventJoypadButton:
			_espera_j2.entrada1 = evento.device  # el J1 ha cogido el mando
		elif evento is InputEventKey:
			_espera_j2.entrada1 = Mando.TECLADO
		return
	cfg["personaje2"] = Juego.personaje2
	_terminar_espera_j2(cfg)


func _terminar_espera_j2(cfg: Dictionary) -> void:
	var datos: Dictionary = _espera_j2.datos
	var caducado: bool = _espera_j2.caducado
	_espera_j2 = {}
	_letrero_coop.visible = false
	_coop_cfg = cfg
	if cfg.is_empty():
		Juego.quitar_coop()
	_seguir_continuar(datos, caducado)
	if cfg.is_empty():
		_aviso.text = Idioma.t("EL J2 NO HA VUELTO: SIGUES EN SOLITARIO")


# ------------------------------------------------------------ cooperativo online
## El cable (Red), la partida (Pareja) y el vestíbulo. Sin relé en online.cfg, sección
## [multijugador], no se ve nada de esto ni se abre ninguna conexión.
func _crear_online() -> void:
	_red = Red.new()
	add_child(_red)
	_pareja = Pareja.new()
	_pareja.red = _red
	_pareja.p = self
	add_child(_pareja)
	_pareja.conectar_motor(_motor2, 1)
	_pareja.cerrada.connect(_al_cerrarse_la_sala)
	_pareja.sala_cambiada.connect(_al_cambiar_sala_online)
	_sala_online = PantallaSala.new()
	_sala_online.red = _red
	_sala_online.pareja = _pareja
	_sala_online.online = _online
	_sala_online.atras.connect(_menu.abrir_principal)
	_sala_online.empezar.connect(_elegir_para_online)
	_menu.con_online = _red.disponible()
	_menu.ver_online.connect(_sala_online.abrir)


## El anfitrión, con el invitado ya en la sala: la selección de siempre, con el J2 puesto.
func _elegir_para_online() -> void:
	_seleccion.abrir_online(_pareja.personaje_invitado, _red.companero)


func _al_volver_de_seleccion() -> void:
	if _red.en_sala():
		_sala_online.abrir_en_sala()
	else:
		_menu.abrir_principal()


## El invitado cambia de personaje, o se va, mientras el anfitrión elige.
func _al_cambiar_sala_online() -> void:
	if not _seleccion.visible or not _seleccion.es_online():
		return
	if _red.en_pareja():
		_seleccion.abrir_online(_pareja.personaje_invitado, _red.companero, true)
	else:
		_seleccion.cerrar_online()
		if _red.en_sala():
			_sala_online.abrir_en_sala()
		else:
			_menu.abrir_principal()


## Invitado: el anfitrión se ha ido (o se ha perdido la conexión del todo).
func _al_cerrarse_la_sala(motivo: String, jugaba: bool) -> void:
	if jugaba:
		_recoger_partida()
		Sonido.musica("menu")
	if jugaba or _sala_online.visible:
		_menu.cerrar()
		_sala_online.abrir_con_aviso(motivo)


## Invitado: en la pantalla final solo se puede esperar o irse; repetir lo decide el anfitrión.
func _esperar_al_anfitrion() -> bool:
	if not Red.espejo:
		return false
	_pantalla.visible = true
	_aviso.text = Idioma.t("ESO LO DECIDE EL ANFITRIÓN")
	return true


## Invitado: empieza (o sigue, tras un corte) la partida que lleva el anfitrión.
func empezar_espejo(seguia: bool) -> void:
	_coop_cfg = {"personaje2": Juego.personaje2, "entrada1": Mando.REMOTO, "entrada2": Mando.TODO}
	_preparar_jugadores()
	if not jugador2.voltereta.is_connected(_pareja.al_rodar_yo):
		jugador2.voltereta.connect(_pareja.al_rodar_yo)  # mi voltereta, para que la vea el anfitrión
	retenir()
	for pantalla in [_menu, _sala_online, _seleccion, _coleccion, _logros, _reto, _pantalla, _panel, _panel_apuestas]:
		pantalla.visible = false
	_selector.cerrar()
	_quitar_sustituir()
	_carta_pendiente = ""
	_hud.jefe_espejo = []
	_dueno_panel = null
	a_mano_espejo = false
	_aviso.text = ""
	if not seguia:
		Sonido.musica("piso")
	get_tree().paused = false


## Invitado: la sala en la que acaba de entrar el anfitrión, construida aquí igual.
func entrar_sala_espejo(nuevas: Dictionary, pos: Vector2i, p1: Vector2, p2: Vector2) -> void:
	salas = nuevas
	actual = salas[pos]
	_hud.salas = salas
	_hud.posicion_actual = pos
	_pantalla.visible = false
	_horda.limpiar()
	_ataques.limpiar()
	_jugo.limpiar()
	_hud.jefe_espejo = []
	_pintar_piso()
	_ajustar_mesas()
	_sala.construir(actual, salas)
	for j in jugadores:
		j.velocity = Vector2.ZERO
		j.position = p1 if j.indice == 0 else p2
		j.remoto_pos = j.position
		j.mostrar_etiqueta()
	_jugo.al_entrar_sala(int(actual.tipo), Juego.piso)
	_fundido.color.a = 1.0
	create_tween().tween_property(_fundido, "color:a", 0.0, 0.07)


## Invitado: se acabó la partida. Las victorias y las partidas jugadas también cuentan aquí
## (una vez: "contar" es false si este final ya había llegado antes de un corte).
func acabar_espejo(gano: bool, contar := true) -> void:
	_selector.cerrar()
	_quitar_sustituir()
	_parar_filas()
	_panel.visible = false
	_panel_apuestas.visible = false
	_crono.visible = false
	_horda.limpiar()
	_ataques.limpiar()
	_jugo.limpiar()
	_pareja.espejo.vaciar()
	_hud.jefe_espejo = []
	Sonido.musica("")
	Juego.novedades = []
	if Juego.desfile:
		contar = false  # ni suma partidas ni victorias
	if gano and contar and not Juego.infinito:
		Juego.novedades += Progreso.al_ganar(Juego.mesa, Juego.extremo, Juego.personaje2, 0)
	if contar and not Juego.infinito:
		Juego.novedades += Progreso.al_terminar_partida()
	get_tree().paused = true
	_aviso.text = ""
	_rotulo.callar()
	_pantalla.mostrar_final(gano)


## Invitado: el anfitrión ha vuelto al vestíbulo (la sala sigue abierta).
func volver_al_vestibulo() -> void:
	_recoger_partida()
	_panel.visible = false
	_panel_apuestas.visible = false
	_menu.cerrar()
	_sala_online.abrir_en_sala()
	Sonido.musica("menu")


## Anfitrión: el invitado se ha ido con la partida en marcha. Se sigue con un solo jugador.
func seguir_en_solitario() -> void:
	if jugador2 == null:
		return
	if _dueno_panel == jugador2:
		_dueno_panel = jugador  # lo que hubiera abierto lo termina el que queda
		Juego.titular = 0
	var vida := Juego.vida
	var sustituyendo_j2 := _sustituyendo == 1
	Juego.quitar_coop()
	_coop_cfg = {}
	_preparar_jugadores()
	if vida <= 0:  # estaba fuera de juego: vuelve como al limpiar la sala
		Juego.poner_vida(0, VIDA_AL_LIMPIAR, Juego.vida_max)
		jugador.proteger(1.2)
	retenir()
	if sustituyendo_j2:
		_poner_sustituir(0)  # la carta que elegía el que se fue la termina el que queda
	if not _pantalla.visible:
		_aviso.text = Idioma.t("TU COMPAÑERO SE HA IDO: SIGUES EN SOLITARIO")
