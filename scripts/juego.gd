# gdlint: ignore=max-public-methods
# gdlint: disable=max-file-lines
# Excepciones de gdlint: Juego es el autoload con todo el estado de la partida y la fachada que usan
# los demás scripts. Partirlo es deuda técnica anotada en docs/tecnico/arquitectura.md.
extends Node
## Estado de la partida. Es un autoload: vive mientras dura el juego.

signal estado_cambiado
signal cartas_cambiadas
signal transformacion_obtenida(id: String)
signal logro_obtenido(id: String)
signal fiebre_cambiada(nivel: int)
signal desatado_cambiado(activo: bool)
## Te falta una pieza para esa transformación (ya filtrado por ObjetosDB.pista_permitida).
signal a_un_paso(id: String)
## El Tahúr (ese jugador) tiene lista la mano doble.
signal mano_lista(i: int)

const VIDA_INICIAL := 8
const SACUDIDA_SUAVE := 0.4  # lo que queda de temblores, empujones y zooms con la sacudida suave
const RANURAS_INICIALES := 5
const RANURAS_MAX := 8
const RANURAS_IMPOSIBLE := 2
const COPIAS_MAX := 2  # de una misma carta en la fila
const PISOS_TOTALES := 5
const RUTA_AJUSTES := "user://ajustes.cfg"
const JEFES_CASINO := ["tragaperras", "ruleta", "baccarat", "blackjack", "dados", "revolver", "bingo", "trilero",
		"cajero", "coctelero", "poker"]

# Multiplicador extra de vida de los jefes en cada piso.
const REFUERZO_JEFE := [1.0, 1.5, 2.2, 3.0, 4.0]
const OBJETOS_PROHIBIDOS_EXTREMO := ["herradura", "seguro", "chaleco", "trofeo_caza"]

const STATS_BASE := {
	"crit": 0.0, "suerte": 0.0, "velocidad": 0.0, "invulnerable": 0.0, "bala_lenta": 0.0, "puro": 0.0,
	"ciclo": 0.0, "descuento": 0.0, "monedas_sala": 0.0, "iman": 0.0, "intereses": 0.0,
	"doble_ciclo": 0.0, "seguro": 0.0, "dano_global": 0.0, "crit_mult": 0.0, "moneda_extra": 0.0,
	"tambaleo": 0.0, "golpe_monedas": 0.0, "quema_global": 0.0,
	"voltereta_rapida": 0.0, "ordago_extra": 0.0, "ordago_dano": 0.0, "voltereta_dano": 0.0,
	"fiebre_dura": 0.0, "voltereta_bala": 0.0, "mesas": 0.0, "retroceso": 0.0,
	"chaleco": 0.0, "espuelas": 0.0, "propina_extra": 0.0, "elite_cura": 0.0, "dano_gordos": 0.0,
	"roce_extra": 0.0, "campana": 0.0, "espejo": 0.0,
	# Las reglas propias de los personajes (ver PersonajesDB).
	"racha_doble": 0.0, "sangria": 0.0, "oro_bajas": 0.0, "roba_jefe": 0.0, "sin_oro_bajas": 0.0, "vida_monedas": 0.0,
	"voltereta_lenta": 0.0, "voltereta_golpe": 0.0, "copia_extra": 0.0, "repetidas_mudas": 0.0,
}

const DEUDA_SALDADA := 120
const RETOS_HABITUAL := 7
# Órdagos: los "limpia-pantallas". Se rellenan al bajar de piso.
const ORDAGOS_BASE := 2
# Fiebre: las bajas seguidas la suben; cada nivel acelera el ciclo de cartas.
# Sube antes y se enfría antes que en la ronda 1 (0,14 / 2,5 s / 0,9 / 12 %): se vive en el filo.
const FIEBRE_MAX := 3.0
const FIEBRE_POR_BAJA := 0.2  # cinco bajas por nivel
const FIEBRE_POR_JEFE := 1.0
const FIEBRE_POR_PELOS := 0.35  # rozar una bala rodando
const FIEBRE_POR_ROCE := 0.22  # una bala que te pasa rozando SIN rodar: más riesgo, más premio
const FIEBRE_ESPERA := 1.1  # segundos sin matar antes de que empiece a bajar
const FIEBRE_CAIDA := 1.2  # niveles por segundo, cuando ya baja
const FIEBRE_ACELERA := 0.15  # +15 % de velocidad de ciclo por nivel
const FIEBRE_AL_LIMITE := 1.5  # con un corazón o menos la fiebre sube un 50 % más deprisa
const VOLTERETA_RECIENTE := 2.0  # lo que cuenta como "acabas de rodar" para las cartas
# Desatado: aguantar la fiebre al máximo un momento suelta unos segundos de frenesí.
const DESATADO_CARGA := 0.8  # segundos seguidos al máximo para que salte
const DESATADO_SEG := 5.0
const DESATADO_POR_BAJA := 0.3  # cada baja mientras dura lo alarga (hasta DESATADO_SEG)
const DESATADO_CICLO := 1.5  # las cartas, aún más rápidas
const DESATADO_VELOCIDAD := 1.2  # y el jugador también
const VELOCIDAD_AL_LIMITE := 1.15

# Puntos del reto diario. Fórmula fija (el servidor la recalcula igual, ver servidor/esquema.sql):
#   1000 por piso superado (5 si ganas) + 5000 por ganar + 2 por baja + 1 por moneda ganada
#   - 100 por golpe recibido + al ganar, 3 por cada segundo por debajo de 25 minutos.
#   Nunca baja de 0.
const PUNTOS_PISO := 1000
const PUNTOS_VICTORIA := 5000
const PUNTOS_BAJA := 2
const PUNTOS_MONEDA := 1
const PUNTOS_GOLPE := 100
const PUNTOS_SEGUNDO := 3
const SEGUNDOS_BONO := 1500

# ---------------------------------------------------------------- desfile de jefes
const PUNTOS_JEFE := 1000
const SEGUNDOS_DESFILE := 1800
const PISOS_DESFILE := 3  # doce recompensas no dan para más: con el piso 5 los jefes se eternizan

# ---------------------------------------------------------------- guardado
const CAMPOS_PARTIDA := ["vida", "vida_max", "oro", "piso", "enemigos_eliminados", "racha", "personaje", "mesa",
		"extremo",
	"diario", "imposible", "infinito", "deuda", "orden_jefes", "cartas", "objetos", "stats", "transformaciones",
	"novedades", "tiempo_partida",
	"mejor_combo", "oro_total", "ordagos", "presion", "fecha_reto", "reto_puntuable", "golpes", "contrato",
	"coop", "personaje2", "vida2", "vida_max2",
	"cartas2", "objetos2", "stats2", "oro2", "transformaciones2", "deudor", "bote",
	"pagado", "mesas_volcadas", "golpes_piso", "desfile", "ronda"]

var vida := VIDA_INICIAL
var vida_max := VIDA_INICIAL
var oro := 0
var piso := 1
var enemigos_eliminados := 0
var racha := 0
var personaje := "tahur"
var mesa := 0
var deuda := 0
var extremo := false
var diario := false
var imposible := false
var infinito := false
## El desfile de jefes: los trece seguidos, en su propio modo. "ronda" es el jefe por el que vas (1-13);
## en la antesala, 0. El piso va detrás (1-3), y con él todo lo que crece con el piso, como en una
## partida normal.
var desfile := false
var ronda := 1
var transformaciones: Array = []
## Las cláusulas del Contrato de la Casa de esta partida (ver PersonajesDB.CLAUSULAS).
var contrato: Array = []
var novedades: Array = []  # lo desbloqueado en esta partida
var tiempo_partida := 0.0
var mejor_combo := 0.0
var oro_total := 0
var orden_jefes: Array = []
var cartas: Array = []
var objetos: Array = []
var stats: Dictionary = STATS_BASE.duplicate()
var azar := RandomNumberGenerator.new()
## El azar de dentro de la pelea (combos, botín, dónde nace cada uno). Va aparte para que
## lo que pase en un combate no descoloque las tiradas de la mazmorra (mapas, tiendas, oleadas).
var azar_combate := RandomNumberGenerator.new()
## Reto diario: la fecha (UTC) de la mazmorra que se juega, si cuenta para la marca
## y los golpes recibidos, que restan puntos.
var fecha_reto := ""
var reto_puntuable := false
var golpes := 0
var ordagos := ORDAGOS_BASE
## La presión del Director: sube si limpias salas sin que te toquen y baja si te dan.
var presion := Director.PRESION_INICIAL
## Solo para pintar: qué parte de la sala llevas matada (-1 fuera de una pelea de oleadas)
## y lo que acelera las balas la regla de la sala.
var progreso_sala := -1.0
var balas_sala := 1.0
## "Hora de cerrar": si la última oleada se eterniza, lo que aumenta el daño que reciben (0: nada).
var cierre := 0.0
## El Bote (ver bote.gd): salas limpias seguidas menos golpes, de 0 a Bote.MAX.
var bote := 0
## El Tahúr: las bajas seguidas sin recibir un golpe, de cada jugador. Al llegar a su cifra, la
## siguiente mano va doble y vuelven a cero. Siempre se cambia el Array entero, nunca por dentro.
var bajas_limpias: Array = [0, 0]
## Para los logros secretos: lo pagado al prestamista, las mesas volcadas y los golpes al empezar el piso.
var pagado := 0
var mesas_volcadas := 0
var golpes_piso := 0
var fiebre := 0.0  # de 0 a 3: el nivel es la parte entera
var ultima_voltereta := -100.0  # tiempo_partida de la última voltereta
var desatado := false  # lo lee todo el mundo; solo lo cambia este archivo
var en_combate := false  # lo mantiene main.gd: hay pelea en la sala
## Lo último que te hizo daño, para que el Dueño lo comente al final:
## {"tipo": "jefe"/"enemigo"/"bala", "id": ..., "rango": 0-2, "apuestas": true si fue en esa sala}.
var ultima_causa: Dictionary = {}

var fuente: Font
var fuente_grande: Font

# Ajustes que se recuerdan entre partidas.
var pantalla_completa := false
var sacudida := true
## Sacudida suave (accesibilidad): temblores, empujones y zooms más pequeños, fogonazos más tenues.
var sacudida_suave := false
## Subtítulos de los sonidos que avisan de algo (accesibilidad).
var subtitulos := false
var numeros_dano := true
var volumen_musica := 0.6
var volumen_efectos := 0.8
var desglose_ciclo := true  # la cuenta de cada carta encima de la fila ("+5", "x2")
var cinematica_jefe := true  # la presentación del jefe al entrar a su sala

# Pantallas táctiles
var tactil := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
var direccion_tactil := Vector2.ZERO

# ---------------------------------------------------------------- cooperativo
## Dos jugadores en la misma sala. Cada uno tiene lo suyo: corazones (vida y vida_max el J1,
## vida2 y vida_max2 el J2), fila de cartas, objetos, estadísticas, oro y transformaciones (el J1
## en cartas, objetos, stats, oro y transformaciones de siempre; el J2 en los campos con "2").
## Es común la Fiebre, los órdagos, la racha, el piso, la presión y los totales de la partida.
## La deuda es de uno solo (el deudor). En solitario, todo lo del J2 está vacío y cualquier
## "i" cae en el J1.
var coop := false
var personaje2 := ""
var vida2 := 0
var vida_max2 := 0
var cartas2: Array = []
var objetos2: Array = []
var stats2: Dictionary = STATS_BASE.duplicate()
var oro2 := 0
var transformaciones2: Array = []
## Quién pidió el préstamo (0 el J1, 1 el J2).
var deudor := 0
## Quién maneja lo que se abra (tienda, evento, apuestas): 0 el J1, 1 el J2. Lo pone main.
var titular := 0

var _fiebre_espera := 0.0
var _al_maximo_t := 0.0  # lo que lleva la fiebre al máximo, para el desatado
var _desatado_t := 0.0
var _ultima_voltereta2 := -100.0  # no se guarda


func _ready() -> void:
	fuente = load("res://assets/fuente/pixel.fnt")
	fuente_grande = load("res://assets/fuente/pixel2.fnt")
	var tema := ThemeDB.get_default_theme()
	tema.default_font = fuente
	tema.default_font_size = 8
	ThemeDB.fallback_font = fuente
	ThemeDB.fallback_font_size = 8
	cargar_ajustes()
	# Las pruebas sueltas (godot -s res://tests/…) apagan la presentación: muchas suponen que
	# _empezar_jefe() es síncrono. En el juego de verdad no se puede apagar: siempre sale.
	if OS.get_cmdline_args().has("-s"):
		cinematica_jefe = false
	Progreso.cargar()
	nueva_partida()


func cargar_ajustes() -> void:
	var cfg := ConfigFile.new()
	var hay := cfg.load(RUTA_AJUSTES) == OK
	var por_defecto := OS.get_locale_language() if Idioma.IDIOMAS.has(OS.get_locale_language()) else "en"
	var idioma: String = cfg.get_value("ajustes", "idioma", por_defecto) if hay else por_defecto
	Idioma.actual = idioma if Idioma.IDIOMAS.has(idioma) else "es"
	if hay:
		sacudida = cfg.get_value("ajustes", "sacudida", true)
		sacudida_suave = cfg.get_value("ajustes", "sacudida_suave", false)
		subtitulos = cfg.get_value("ajustes", "subtitulos", false)
		numeros_dano = cfg.get_value("ajustes", "numeros_dano", true)
		pantalla_completa = cfg.get_value("ajustes", "pantalla_completa", false)
		volumen_musica = cfg.get_value("ajustes", "volumen_musica", 0.6)
		volumen_efectos = cfg.get_value("ajustes", "volumen_efectos", 0.8)
		Mando.vibracion = cfg.get_value("ajustes", "vibracion", true)
		desglose_ciclo = cfg.get_value("ajustes", "desglose_ciclo", true)
	Teclas.cargar(cfg)  # sin ajustes.cfg, las de fábrica
	_aplicar_pantalla()


## Cuánto se mueve la pantalla: 1 normal, SACUDIDA_SUAVE en suave y 0 sin sacudida.
func escala_sacudida() -> float:
	if not sacudida:
		return 0.0
	return SACUDIDA_SUAVE if sacudida_suave else 1.0


## La sacudida de Opciones, en orden: SÍ, SUAVE, NO (y vuelta a SÍ).
func siguiente_sacudida() -> void:
	if sacudida and not sacudida_suave:
		sacudida_suave = true
	elif sacudida:
		sacudida = false
		sacudida_suave = false
	else:
		sacudida = true
	guardar_ajustes()


func guardar_ajustes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ajustes", "idioma", Idioma.actual)
	cfg.set_value("ajustes", "sacudida", sacudida)
	cfg.set_value("ajustes", "sacudida_suave", sacudida_suave)
	cfg.set_value("ajustes", "subtitulos", subtitulos)
	cfg.set_value("ajustes", "numeros_dano", numeros_dano)
	cfg.set_value("ajustes", "pantalla_completa", pantalla_completa)
	cfg.set_value("ajustes", "volumen_musica", volumen_musica)
	cfg.set_value("ajustes", "volumen_efectos", volumen_efectos)
	cfg.set_value("ajustes", "vibracion", Mando.vibracion)
	cfg.set_value("ajustes", "desglose_ciclo", desglose_ciclo)
	Teclas.guardar(cfg)
	cfg.save(RUTA_AJUSTES)


func cambiar_volumenes(musica: float, efectos: float) -> void:
	volumen_musica = clampf(musica, 0.0, 1.0)
	volumen_efectos = clampf(efectos, 0.0, 1.0)
	Sonido.aplicar_volumenes(volumen_musica, volumen_efectos)
	guardar_ajustes()


func cambiar_idioma(codigo: String) -> void:
	Idioma.actual = codigo
	guardar_ajustes()


func cambiar_pantalla_completa(activar: bool) -> void:
	pantalla_completa = activar
	_aplicar_pantalla()
	guardar_ajustes()


func _aplicar_pantalla() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED)


func nueva_partida(semilla := 0, id_personaje := "", id_mesa := -1, modo_extremo := false, reto_diario := false,
		modo_imposible := false, modo_desfile := false) -> void:
	# El imposible es un extremo con aún menos sitio para las cartas.
	extremo = modo_extremo or modo_imposible
	imposible = modo_imposible
	infinito = false
	desfile = modo_desfile
	ronda = 0 if desfile else 1
	diario = reto_diario
	if id_personaje != "":
		personaje = id_personaje
	if id_mesa >= 0:
		mesa = id_mesa
	if desfile:
		mesa = 0  # siempre la misma: así los récords se pueden comparar
	if semilla == 0:
		azar.randomize()
	else:
		azar.seed = semilla
	azar_combate.randomize()
	if not reto_diario:
		fecha_reto = ""
		reto_puntuable = false
	golpes = 0
	ultima_causa = {}
	_sin_coop()
	var datos: Dictionary = PersonajesDB.PERSONAJES[personaje]
	# El contrato firmado en la selección; ni el reto, ni el extremo, ni el imposible lo llevan.
	contrato = ([] if reto_diario or extremo or desfile or not Progreso.contrato_disponible(personaje)
			else Progreso.contrato(personaje))
	# En modo extremo hay un solo corazón, y un golpe se lo lleva entero.
	vida_max = 2 if extremo else int(datos.vida) - (2 if mesa >= 4 else 0)
	if clausula("corazon"):
		vida_max = maxi(vida_max - 2, 2)
	vida = vida_max
	oro = int(datos.oro)
	piso = 1
	racha = 0
	deuda = 0
	transformaciones = []
	novedades = []
	tiempo_partida = 0.0
	mejor_combo = 0.0
	oro_total = 0
	enemigos_eliminados = 0
	ordagos = ORDAGOS_BASE
	bote = 0
	bajas_limpias = [0, 0]
	pagado = 0
	mesas_volcadas = 0
	golpes_piso = 0
	presion = Director.PRESION_INICIAL
	progreso_sala = -1.0
	balas_sala = 1.0
	_reiniciar_ritmo()
	cartas = _fila_inicial(datos)
	objetos = []
	stats = STATS_BASE.duplicate()
	_sumar_efecto(datos.efecto, stats)
	# El primer jefe es siempre el pez; los demás cambian de orden en cada partida.
	var resto: Array = JEFES_CASINO.duplicate()
	for i in range(resto.size() - 1, 0, -1):
		var j := azar.randi_range(0, i)
		var t = resto[i]
		resto[i] = resto[j]
		resto[j] = t
	# El pez abre y el Dueño cierra, siempre; en medio, tres al azar.
	if desfile:
		resto.insert(azar.randi_range(0, resto.size()), "pez")
		orden_jefes = resto + ["dueno"]
	else:
		orden_jefes = ["pez"] + resto.slice(0, PISOS_TOTALES - 2) + ["dueno"]
	cartas_cambiadas.emit()
	estado_cambiado.emit()


## La fila con la que empieza un personaje: sus cartas y las ranuras que le tocan.
func _fila_inicial(datos: Dictionary) -> Array:
	var fila: Array = datos.cartas.duplicate()
	var ranuras_iniciales := RANURAS_IMPOSIBLE if imposible else int(datos.get("ranuras", RANURAS_INICIALES))
	if clausula("ranura"):
		ranuras_iniciales = maxi(ranuras_iniciales - 1, fila.size())
	while fila.size() < ranuras_iniciales:
		fila.append("")
	return fila


## La fecha del reto es la de UTC: así cambia a la vez en todo el mundo.
func fecha_hoy() -> String:
	return Time.get_date_string_from_system(true)


## El reto diario de una fecha: el Tahúr en la Mesa Verde, sin extremo, y la mazmorra sale de la fecha.
func nueva_partida_reto(fecha: String, puntuable: bool) -> void:
	nueva_partida(semilla_de("reto:" + fecha), "tahur", 1, false, true)
	fecha_reto = fecha
	reto_puntuable = puntuable


## Una semilla estable a partir de un texto: la misma en cualquier máquina y versión de Godot
## (String.hash es djb2). Nunca 0, que para nueva_partida significa "al azar".
static func semilla_de(texto: String) -> int:
	var h := texto.hash()
	return h if h != 0 else 1


## Un azar propio para una cosa concreta de una sala (su plan, su tienda, su cofre...).
## Sale de la semilla de la sala, así que no depende del orden en que pasen las cosas.
static func azar_para(semilla: int, etiqueta: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = semilla_de("%d:%s" % [semilla, etiqueta])
	return r


## La presión con la que se planea una sala. En el reto diario es fija: todo el mundo
## se encuentra las mismas oleadas, juegue como juegue.
func presion_sala() -> float:
	return Director.PRESION_INICIAL if diario else presion


## Qué cartas y objetos pueden salir. En el reto diario, solo los de partida para todos:
## lo que tengas desbloqueado no cambia lo que encuentras.
func carta_en_bolsa(id: String) -> bool:
	if CartasDB.es_de_jefe(id):
		return false
	if diario:
		return CartasDB.CARTAS[id].rareza == 0 or Progreso.RARAS_INICIALES.has(id)
	return Progreso.carta_libre(id)


func objeto_en_bolsa(id: String) -> bool:
	if diario:
		return Progreso.OBJETOS_INICIALES.has(id)
	return Progreso.objeto_libre(id)


static func calcular_puntos(pisos: int, gano: bool, segundos: int, bajas: int, monedas: int,
		golpes_recibidos: int) -> int:
	var total := pisos * PUNTOS_PISO + bajas * PUNTOS_BAJA + monedas * PUNTOS_MONEDA - golpes_recibidos * PUNTOS_GOLPE
	if gano:
		total += PUNTOS_VICTORIA + maxi(SEGUNDOS_BONO - segundos, 0) * PUNTOS_SEGUNDO
	return maxi(total, 0)


## Pisos superados: los anteriores al que estás, o los cinco si ganas.
func pisos_superados(gano: bool) -> int:
	return PISOS_TOTALES if gano else piso - 1


func puntos_reto(gano: bool) -> int:
	return calcular_puntos(pisos_superados(gano), gano, int(tiempo_partida), enemigos_eliminados, oro_total, golpes)


## Todo lo que se guarda (y se envía a la tabla mundial) de un reto terminado.
func resumen_reto(gano: bool) -> Dictionary:
	return {
		"fecha": fecha_reto, "modo": "diario", "puntos": puntos_reto(gano), "piso": piso,
		"pisos": pisos_superados(gano), "gano": gano, "tiempo": int(tiempo_partida),
		"bajas": enemigos_eliminados, "monedas": oro_total, "golpes": golpes,
		# El mayor daño de un ciclo de la fila de cartas (mejor_combo = Combo.resolver().total).
		"mejor_mano": clampi(roundi(mejor_combo), 0, 10000000),
	}


## Pasar al jefe siguiente. El piso va de 1 a 3 mientras la ronda va de 1 a 13.
func poner_ronda(n: int) -> void:
	ronda = clampi(n, 1, orden_jefes.size())
	piso = 1 + (ronda - 1) * PISOS_DESFILE / orden_jefes.size()
	estado_cambiado.emit()


func jefes_caidos(gano: bool) -> int:
	return ronda if gano else maxi(ronda - 1, 0)


## 1000 por jefe, menos 100 por golpe recibido, y al ganar 5000 más 5 por cada segundo por debajo
## de media hora. Nunca baja de 0.
func puntos_desfile(gano: bool) -> int:
	var total := jefes_caidos(gano) * PUNTOS_JEFE - golpes * PUNTOS_GOLPE
	if gano:
		total += PUNTOS_VICTORIA + maxi(SEGUNDOS_DESFILE - int(tiempo_partida), 0) * 5
	return maxi(total, 0)


func resumen_desfile(gano: bool) -> Dictionary:
	return {"puntos": puntos_desfile(gano), "jefes": jefes_caidos(gano), "gano": gano,
		"tiempo": int(tiempo_partida), "golpes": golpes}


func volcar() -> Dictionary:
	var datos := {"azar_seed": azar.seed, "azar_state": azar.state}
	for campo in CAMPOS_PARTIDA:
		datos[campo] = get(campo)
	return datos


func restaurar(datos: Dictionary) -> void:
	# Las partidas guardadas antes de que existieran los órdagos empiezan con los de siempre.
	ordagos = ORDAGOS_BASE
	pagado = 0
	mesas_volcadas = 1  # de una guardada antes no se sabe: no cuenta como limpia
	golpes_piso = -1
	bote = 0  # las de antes del Bote empiezan sin él
	desfile = false
	ronda = 1
	bajas_limpias = [0, 0]
	contrato = []  # las guardadas antes del Contrato de la Casa no traen ninguno
	_sin_coop()  # ni las de antes del cooperativo traen segundo jugador
	_reiniciar_ritmo()
	for campo in CAMPOS_PARTIDA:
		if datos.has(campo):
			set(campo, datos[campo])
	azar.seed = datos.azar_seed
	azar.state = datos.azar_state
	# Una partida cooperativa de antes de los inventarios propios: el J2 empieza con su kit.
	if coop and not datos.has("cartas2"):
		_iniciar_perfil2(personaje2)
	cartas_cambiadas.emit()
	estado_cambiado.emit()


# ---------------------------------------------------------------- logros
func marcar_logro(id: String) -> void:
	if not Progreso.logros.has(id):
		Progreso.logros.append(id)
		Progreso.guardar()
		novedades.append({"tipo": "logro", "id": id})
		logro_obtenido.emit(id)


func revisar_logros(gano := false) -> void:
	var c: Dictionary = Progreso.contadores
	var e := int(c.get("enemigos", 0))
	Progreso.contadores["combo"] = maxi(int(c.get("combo", 0)), roundi(mejor_combo))
	var combo := int(Progreso.contadores["combo"])
	var condiciones := {
		"primera_sangre": e >= 1, "cien": e >= 100, "mil": e >= 1000, "cinco_mil": e >= 5000,
		"pez": Progreso.jefes_vencidos.has("pez"),
		"tres_jefes": Progreso.jefes_vencidos.size() >= 3,
		"todos_jefes": Progreso.jefes_vencidos.size() >= PersonajesDB.JEFES.size(),
		"combo_100": combo >= 100, "combo_1000": combo >= 1000, "combo_5000": combo >= 5000,
		"rico": oro_total >= 500, "objetos": maxi(objetos.size(), objetos2.size()) >= 10,
		"transformacion": not Progreso.transformaciones.is_empty(),
		"todas_transf": Progreso.transformaciones.size() >= ObjetosDB.TRANSFORMACIONES.size(),
		"fila_llena": _fila_llena(cartas) or _fila_llena(cartas2),
		"ganar": Progreso.victorias >= 1, "tres_victorias": Progreso.victorias >= 3,
		"todos_ganan": Progreso.personajes_ganadores.size() >= 4,
		"afeitado": int(c.get("por_los_pelos", 0)) >= 50,
		"mal_perdedor": int(c.get("mesas", 0)) >= 20,
		"roces": int(c.get("roces", 0)) >= 100,
		"desatado": int(c.get("desatados", 0)) >= 25,
		"servicio": int(c.get("propinas", 0)) >= 25,
		"sin_huellas": gano and mesas_volcadas == 0,
		"ultimo_baile": gano and not extremo and vida <= 2 and (not coop or vida2 <= 2),
		"amigos_intimos": int(c.get("reanimaciones", 0)) >= 10,
		"cliente_habitual": Progreso.racha_viva(fecha_hoy()) >= RETOS_HABITUAL,
		"botes": int(c.get("botes", 0)) >= 20,
		"cazador_raros": int(c.get("raros", 0)) >= 50,
		"mesa_oro": gano and mesa >= 4, "extremo": gano and extremo,
		"reto": diario,
		"cartas": Progreso.cartas_libres() >= CartasDB.baraja().size(),
	}
	for id in condiciones:
		if condiciones[id]:
			marcar_logro(id)


func _fila_llena(fila: Array) -> bool:
	return fila.size() == RANURAS_MAX and not fila.has("")


func jefe_del_piso() -> String:
	if desfile:
		return orden_jefes[clampi(ronda - 1, 0, orden_jefes.size() - 1)]
	# En el modo infinito la lista crece: cada cinco pisos vuelve el Dueño.
	while infinito and orden_jefes.size() < piso:
		orden_jefes.append("dueno" if orden_jefes.size() % PISOS_TOTALES == PISOS_TOTALES - 1 else _jefe_infinito())
	return orden_jefes[clampi(piso - 1, 0, orden_jefes.size() - 1)]


## "i": la fila de qué jugador (sin decirlo, el titular). Monedas, vida, daño global y voltereta
## son del dueño de la fila; racha, fiebre y órdagos, del equipo.
func contexto_combo(con_azar := false, i := -1) -> Dictionary:
	var q := _quien(i)
	var ctx := {"monedas": oro_de(q), "racha": racha, "vida": vida_de(q), "dano_global": stat("dano_global", q),
		"fiebre": nivel_fiebre(), "voltereta": rodo_hace_poco(q), "ordagos": ordagos,
		"mano_doble": mano_doble(q), "repetidas_mudas": stat("repetidas_mudas", q) > 0.0}
	if con_azar:
		ctx["azar"] = azar_combate
	return ctx


# ---------------------------------------------------------------- reglas de los personajes
## Una baja que se apunta a ese jugador (-1: nadie en concreto, y cuenta para los dos).
func anotar_baja(dueno: int) -> void:
	var nuevas := bajas_limpias.duplicate()
	for q in jugadores_n():
		var meta := int(stat("racha_doble", q))
		if meta <= 0 or (coop and dueno >= 0 and dueno != q) or int(nuevas[q]) >= meta:
			continue
		nuevas[q] = int(nuevas[q]) + 1
		if int(nuevas[q]) >= meta:
			mano_lista.emit(q)
	if nuevas != bajas_limpias:
		bajas_limpias = nuevas
		estado_cambiado.emit()


## La siguiente mano del Tahúr va doble.
func mano_doble(i := -1) -> bool:
	var meta := int(stat("racha_doble", i))
	return meta > 0 and int(bajas_limpias[_quien(i)]) >= meta


## Se ha jugado la mano doble, o le han dado: a contar desde cero.
func reiniciar_bajas(i := -1) -> void:
	var q := _quien(i)
	if int(bajas_limpias[q]) == 0:
		return
	var nuevas := bajas_limpias.duplicate()
	nuevas[q] = 0
	bajas_limpias = nuevas
	estado_cambiado.emit()


## El Borracho sin una moneda: las cartas, un 10 % más lentas.
func sediento(i := -1) -> bool:
	return stat("sangria", i) > 0.0 and oro_de(i) <= 0


func copias_max(i := -1) -> int:
	return COPIAS_MAX + int(stat("copia_extra", i))


# ---------------------------------------------------------------- fiebre, voltereta y órdagos
func _reiniciar_ritmo() -> void:
	fiebre = 0.0
	_fiebre_espera = 0.0
	ultima_voltereta = -100.0
	_ultima_voltereta2 = -100.0
	_al_maximo_t = 0.0
	_poner_desatado(false)
	en_combate = false
	cierre = 0.0


func nivel_fiebre() -> int:
	return clampi(floori(fiebre), 0, int(FIEBRE_MAX))


## Lo que acelera el ciclo de cartas: 1.0 sin fiebre, 1.45 al máximo y x1.5 desatado.
func factor_fiebre() -> float:
	return (1.0 + FIEBRE_ACELERA * nivel_fiebre()) * (DESATADO_CICLO if desatado else 1.0)


## Te queda un corazón o menos. En extremo siempre es así, y por eso no cuenta.
## En cooperativo, sin decir quién: si alguno de los dos que siguen en pie lo está.
func al_limite(i := -1) -> bool:
	if extremo:
		return false
	if i < 0 and coop:
		return al_limite(0) or al_limite(1)
	var v := vida_de(maxi(i, 0))
	return v > 0 and v <= 2


## Lo que queda de desatado, de 1.0 (recién empezado) a 0.0.
func desatado_resto() -> float:
	return clampf(_desatado_t / DESATADO_SEG, 0.0, 1.0) if desatado else 0.0


## Lo que multiplica la velocidad del jugador ahora mismo (al límite, desatado).
func factor_velocidad(i := -1) -> float:
	return (VELOCIDAD_AL_LIMITE if al_limite(i) else 1.0) * (DESATADO_VELOCIDAD if desatado else 1.0)


## Cuánto aprieta la partida ahora mismo, de 0.0 a 1.0: para la música y los efectos.
func intensidad() -> float:
	var valor := 0.45 * fiebre / FIEBRE_MAX
	if en_combate:
		valor += 0.3
	if al_limite():
		valor += 0.2
	if desatado:
		valor = maxf(valor, 0.85 + 0.15 * desatado_resto())
	return clampf(valor, 0.0, 1.0)


func subir_fiebre(cantidad: float) -> void:
	var antes := nivel_fiebre()
	if al_limite():
		cantidad *= FIEBRE_AL_LIMITE
	fiebre = minf(fiebre + cantidad, FIEBRE_MAX)
	_fiebre_espera = FIEBRE_ESPERA * (1.0 + stat_equipo("fiebre_dura"))
	_avisar_fiebre(antes)


## Cada baja mientras estás desatado lo estira un poco: se encadena si sigues matando.
func alargar_desatado() -> void:
	if desatado:
		_desatado_t = minf(_desatado_t + DESATADO_POR_BAJA, DESATADO_SEG)


## Si pasas un rato sin matar, la fiebre se va enfriando. Aquí corre también el desatado.
func enfriar_fiebre(delta: float) -> void:
	_mirar_desatado(delta)
	if fiebre <= 0.0 or desatado:
		return
	_fiebre_espera -= delta
	if _fiebre_espera > 0.0:
		return
	var antes := nivel_fiebre()
	fiebre = maxf(fiebre - FIEBRE_CAIDA / (1.0 + stat_equipo("fiebre_dura")) * delta, 0.0)
	_avisar_fiebre(antes)


## Al máximo un rato seguido: desatado. Al acabar, la fiebre baja un escalón.
func _mirar_desatado(delta: float) -> void:
	if desatado:
		_desatado_t -= delta
		if _desatado_t <= 0.0:
			var antes := nivel_fiebre()
			_poner_desatado(false)
			fiebre = minf(fiebre, FIEBRE_MAX - 1.0)
			_fiebre_espera = FIEBRE_ESPERA
			_avisar_fiebre(antes)
		return
	if fiebre >= FIEBRE_MAX and en_combate:
		_al_maximo_t += delta
		if _al_maximo_t >= DESATADO_CARGA:
			_desatado_t = DESATADO_SEG
			_poner_desatado(true)
	else:
		_al_maximo_t = 0.0


func _poner_desatado(activo: bool) -> void:
	_al_maximo_t = 0.0
	if not activo:
		_desatado_t = 0.0
	if desatado == activo:
		return
	desatado = activo
	desatado_cambiado.emit(activo)
	estado_cambiado.emit()


## Un golpe te la quita entera (y corta el desatado).
func vaciar_fiebre() -> void:
	_poner_desatado(false)
	if fiebre <= 0.0:
		return
	var antes := nivel_fiebre()
	fiebre = 0.0
	_fiebre_espera = 0.0
	_avisar_fiebre(antes)


func _avisar_fiebre(antes: int) -> void:
	if nivel_fiebre() == antes:
		return
	fiebre_cambiada.emit(nivel_fiebre())
	estado_cambiado.emit()  # la barra recalcula la previsión del combo


func rodo_hace_poco(i := -1) -> bool:
	var t := _ultima_voltereta2 if _quien(i) == 1 else ultima_voltereta
	return tiempo_partida - t <= VOLTERETA_RECIENTE


## Anota la voltereta de ese jugador (sin decirlo, el J1).
func marcar_voltereta(i := 0) -> void:
	if _quien(i) == 1:
		_ultima_voltereta2 = tiempo_partida
	else:
		ultima_voltereta = tiempo_partida


func gastar_ordago() -> bool:
	if ordagos <= 0:
		return false
	ordagos -= 1
	estado_cambiado.emit()
	return true


func ganar_ordagos(cuantos: int) -> void:
	ordagos += cuantos
	estado_cambiado.emit()


## Al bajar de piso: vuelves a tener al menos los de base (más los de tus objetos).
func rellenar_ordagos() -> void:
	ordagos = maxi(ordagos, ORDAGOS_BASE + int(stat_equipo("ordago_extra")))
	estado_cambiado.emit()


## ¿Lleva esta partida esa cláusula del Contrato de la Casa?
func clausula(id: String) -> bool:
	return contrato.has(id)


## El calor de la partida: la suma de sus cláusulas.
func calor() -> int:
	return PersonajesDB.calor_de(contrato)


## "i": de qué jugador (0 J1, 1 J2); sin decirlo, el titular (en solitario, siempre J1).
func stat(nombre: String, i := -1) -> float:
	return float(stats_de(i).get(nombre, 0.0))


## Lo que suman los dos (en solitario, solo el J1): para lo que es del equipo.
func stat_equipo(nombre: String) -> float:
	return stat(nombre, 0) + (stat(nombre, 1) if coop else 0.0)


func tiene_objeto(id: String, i := -1) -> bool:
	return objetos_de(i).has(id)


func dar_objeto(id: String, i := -1) -> void:
	var q := _quien(i)
	var mios := objetos_de(q)
	var cerca_antes := ObjetosDB.a_un_paso(mios, transformaciones_de(q))
	mios.append(id)
	if Progreso.ver("objetos", id):
		Progreso.guardar()
	var efecto: Dictionary = ObjetosDB.OBJETOS[id].efecto
	for clave in efecto:
		match String(clave):
			"vida_max":
				var vm := vida_max_de(q) + int(efecto[clave])
				# Al caído no lo levanta un objeto.
				poner_vida(q, vm if (not coop or vida_de(q) > 0) else vida_de(q), vm)
			"ranura":
				anadir_ranura(q)
			"monedas":
				_poner_oro(q, oro_de(q) + int(efecto[clave]))
			"ordagos":
				ordagos += int(efecto[clave])
			_:
				var st := stats_de(q)
				st[clave] = float(st.get(clave, 0.0)) + float(efecto[clave])
	_comprobar_transformaciones(q)
	for t in ObjetosDB.a_un_paso(mios, transformaciones_de(q)):
		if not cerca_antes.has(t) and ObjetosDB.pista_permitida(t):
			a_un_paso.emit(t)
	estado_cambiado.emit()


## Con get: una partida guardada antes de añadir una estadística no la trae.
func _sumar_efecto(efecto: Dictionary, st: Dictionary) -> void:
	for clave in efecto:
		st[clave] = float(st.get(clave, 0.0)) + float(efecto[clave])


func _comprobar_transformaciones(q := 0) -> void:
	var objs := objetos_de(q)
	var trans := transformaciones_de(q)
	for id in ObjetosDB.TRANSFORMACIONES:
		if trans.has(id):
			continue
		var datos: Dictionary = ObjetosDB.TRANSFORMACIONES[id]
		var tengo: int = datos.piezas.filter(func(p): return objs.has(p)).size()
		if tengo >= int(datos.necesarias):
			trans.append(id)
			_sumar_efecto(datos.efecto, stats_de(q))
			novedades += Progreso.anotar_transformacion(id)
			transformacion_obtenida.emit(id)


func vender_corazon() -> void:
	poner_vida(titular, mini(vida_titular(), vida_max_titular() - 2), vida_max_titular() - 2)
	ganar_oro(30)


func pedir_prestamo() -> void:
	deuda = 60
	deudor = _quien(-1)
	ganar_oro(40)


func _jefe_infinito() -> String:
	var candidatos: Array = JEFES_CASINO.filter(func(id): return id != orden_jefes[-1])
	return candidatos[azar.randi() % candidatos.size()]


## Pisos jugados más allá del final normal. Todo el modo infinito escala con esto.
func pisos_extra() -> int:
	return maxi(piso - PISOS_TOTALES, 0) if infinito else 0


func empezar_infinito() -> void:
	infinito = true
	novedades = []


## Multiplicador de la vida de los jefes según el piso: al final vas muy fuerte.
func refuerzo_jefe() -> float:
	# Con solo dos ranuras no llegas a esos daños, así que el imposible no lo lleva.
	if imposible:
		return 1.0
	var base: float = REFUERZO_JEFE[clampi(piso - 1, 0, REFUERZO_JEFE.size() - 1)]
	return base * pow(1.35, pisos_extra())


## Al bajar de piso se paga lo que se debe. Devuelve el texto del cartel, o "".
func cobrar_deuda() -> String:
	if deuda == 0:
		return ""
	var a_pagar := deuda
	deuda = 0
	var q := _quien(deudor)
	if oro_de(q) >= a_pagar:
		_poner_oro(q, oro_de(q) - a_pagar)
		pagado += a_pagar
		if pagado >= DEUDA_SALDADA:
			marcar_logro("deuda_saldada")
		estado_cambiado.emit()
		return Idioma.t("PAGAS TU DEUDA")
	marcar_logro("deudor")
	if coop:  # a medias: medio corazón de cada uno
		vida_max = maxi(vida_max - 1, 2)
		vida = mini(vida, vida_max)
		vida_max2 = maxi(vida_max2 - 1, 2)
		vida2 = mini(vida2, vida_max2)
		estado_cambiado.emit()
		return Idioma.t("EL PRESTAMISTA OS COBRA MEDIO CORAZÓN A CADA UNO")
	vida_max = maxi(vida_max - 2, 2)
	vida = mini(vida, vida_max)
	estado_cambiado.emit()
	return Idioma.t("EL PRESTAMISTA TE COBRA UN CORAZÓN")


## Un objeto que aún no tengas. Devuelve "" si ya los tienes todos.
## Baraja la bolsa entera y da el primero que no tengas: con el mismo azar sale lo mismo
## a todo el mundo, salvo que ya lo lleves (y el azar gastado no depende de lo que lleves).
func robar_objeto(excluir := [], rng: RandomNumberGenerator = null) -> String:
	var tengo := objetos_equipo()
	if rng == null:
		rng = azar
	var bolsa: Array = []
	for id in ObjetosDB.OBJETOS:
		if extremo and OBJETOS_PROHIBIDOS_EXTREMO.has(id):
			continue
		if imposible and id == "ficha_vip":
			continue
		if objeto_en_bolsa(id):
			bolsa.append(id)
	for i in range(bolsa.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = bolsa[i]
		bolsa[i] = bolsa[j]
		bolsa[j] = t
	for id in bolsa:
		if not tengo.has(id) and not excluir.has(id):
			return id
	return ""


func precio_final(base: int, i := -1) -> int:
	var recargo := 1.3 if mesa >= 3 else 1.0
	if clausula("recargo"):
		recargo *= 1.3
	return maxi(1, roundi(base * recargo * (1.0 - minf(stat("descuento", i), 0.8))))


func hay_hueco(i := -1) -> bool:
	return cartas_de(i).has("")


## Cuántas copias de esa carta hay en la fila. "sin": una ranura que no cuenta
## (la que vas a cambiar: cambiar una copia por otra igual no suma).
func copias(id: String, sin := -1, i := -1) -> int:
	var fila := cartas_de(i)
	var n := 0
	for r in fila.size():
		if r != sin and fila[r] == id:
			n += 1
	return n


## Ya llevas todas las copias que caben de esa carta: ni sale ni se puede poner otra.
func carta_al_tope(id: String, sin := -1, i := -1) -> bool:
	return copias(id, sin, i) >= copias_max(i)


func anadir_carta(id: String, i := -1) -> bool:
	var fila := cartas_de(i)
	var r := fila.find("")
	if r == -1:
		return false
	fila[r] = id
	cartas_cambiadas.emit()
	return true


func sustituir_carta(ranura: int, id: String, i := -1) -> void:
	cartas_de(i)[ranura] = id
	cartas_cambiadas.emit()


## Sin ningún ataque en la fila una sala cerrada no se podría terminar nunca.
func dejaria_sin_ataques(ranura: int, id_nueva: String, i := -1) -> bool:
	if CartasDB.CARTAS[id_nueva].tipo == CartasDB.Tipo.ATAQUE:
		return false
	var fila := cartas_de(i)
	for r in fila.size():
		if r != ranura and fila[r] != "" and CartasDB.CARTAS[fila[r]].tipo == CartasDB.Tipo.ATAQUE:
			return false
	return true


func mover_carta(origen: int, destino: int, i := -1) -> void:
	var q := _quien(i)
	if Red.espejo:  # cooperativo online: la fila es del anfitrión; aquí se ve ya y él la confirma
		Red.cola.append([Red.MOVER_CARTA, origen, destino])
	var nueva := fila_con_movimiento(origen, destino, q)
	if q == 1:
		cartas2 = nueva
	else:
		cartas = nueva
	cartas_cambiadas.emit()


## La fila tal como quedaría, sin tocarla: sirve para enseñar el combo mientras arrastras.
func fila_con_movimiento(origen: int, destino: int, i := -1) -> Array:
	var copia := cartas_de(i).duplicate()
	var id: String = copia[origen]
	copia.remove_at(origen)
	copia.insert(destino, id)
	return copia


## Las ranuras que caben como mucho en esta partida.
func ranuras_tope() -> int:
	return RANURAS_IMPOSIBLE if imposible else RANURAS_MAX


func anadir_ranura(i := -1) -> void:
	var fila := cartas_de(i)
	if fila.size() < ranuras_tope():
		fila.append("")
		cartas_cambiadas.emit()


## El oro es de cada uno; oro_total cuenta lo que gana el equipo.
func ganar_oro(cantidad: int, i := -1) -> void:
	_poner_oro(_quien(i), oro_de(i) + cantidad)
	oro_total += cantidad
	estado_cambiado.emit()


## El Bote sube con cada sala limpia, baja con cada golpe y vuelve a cero al cobrarlo.
func poner_bote(nivel: int) -> void:
	bote = clampi(nivel, 0, Bote.MAX)
	estado_cambiado.emit()


func gastar_oro(cantidad: int, i := -1) -> bool:
	if oro_de(i) < cantidad:
		return false
	_poner_oro(_quien(i), oro_de(i) - cantidad)
	estado_cambiado.emit()
	return true


## "i": de qué jugador (0 J1, 1 J2); sin decirlo, el titular (en solitario, siempre J1).
func curar(cantidad: int, i := -1) -> void:
	if i < 0:
		i = titular
	poner_vida(i, mini(vida_de(i) + cantidad, vida_max_de(i)), vida_max_de(i))


func herir(cantidad: int, i := -1) -> void:
	if i < 0:
		i = titular
	poner_vida(i, 0 if extremo else maxi(vida_de(i) - cantidad, 0), vida_max_de(i))
	racha = 0
	reiniciar_bajas(i)
	estado_cambiado.emit()


## Saca cartas distintas entre sí. Con suerte > 0 salen más raras (tesoros).
## Las que ya llevas repetidas hasta el tope no salen: se tiran y se vuelve a sacar,
## así quien no lleva ninguna al tope ve lo mismo que antes con el mismo azar.
func robar_cartas(cuantas: int, suerte := 0.0, rng: RandomNumberGenerator = null, i := -1) -> Array:
	if rng == null:
		rng = azar
	var bolsa: Array = CartasDB.CARTAS.keys().filter(func(id): return carta_en_bolsa(id))
	var elegidas: Array = []
	var suerte_total := suerte + stat("suerte", i)
	while elegidas.size() < cuantas and not bolsa.is_empty():
		var pesos: Array = []
		var suma := 0.0
		for id in bolsa:
			var peso: float = CartasDB.PESO_RAREZA[CartasDB.CARTAS[id].rareza]
			if CartasDB.CARTAS[id].rareza > 0:
				peso *= 1.0 + suerte_total
			suma += peso
			pesos.append(peso)
		var tirada := rng.randf() * suma
		for j in bolsa.size():
			tirada -= pesos[j]
			if tirada <= 0.0 or j == bolsa.size() - 1:
				if not carta_al_tope(bolsa[j], -1, i):
					elegidas.append(bolsa[j])
				bolsa.remove_at(j)
				break
	return elegidas


## 0 o 1: el jugador de ese índice (sin decirlo, el titular). En solitario, siempre 0.
func _quien(i: int) -> int:
	return 0 if not coop else (1 if (titular if i < 0 else i) == 1 else 0)


func jugadores_n() -> int:
	return 2 if coop else 1


func cartas_de(i := -1) -> Array:
	return cartas2 if _quien(i) == 1 else cartas


func objetos_de(i := -1) -> Array:
	return objetos2 if _quien(i) == 1 else objetos


func transformaciones_de(i := -1) -> Array:
	return transformaciones2 if _quien(i) == 1 else transformaciones


func stats_de(i := -1) -> Dictionary:
	return stats2 if _quien(i) == 1 else stats


func oro_de(i := -1) -> int:
	return oro2 if _quien(i) == 1 else oro


func _poner_oro(i: int, v: int) -> void:
	if _quien(i) == 1:
		oro2 = v
	else:
		oro = v


## Los objetos de los dos jugadores (un objeto no puede estar en los dos inventarios).
func objetos_equipo() -> Array:
	return objetos + objetos2 if coop else objetos


## De quién es esa transformación (en solitario, siempre 0).
func dueno_transformacion(id: String) -> int:
	return 1 if coop and transformaciones2.has(id) else 0


## Para las claves de azar y de estado por jugador: "" para el J1, "#1" para el J2.
func sufijo(i := -1) -> String:
	return "#1" if _quien(i) == 1 else ""


func clave(base: String, i := -1) -> String:
	return base + ("1" if _quien(i) == 1 else "")


func _sin_coop() -> void:
	coop = false
	personaje2 = ""
	vida2 = 0
	vida_max2 = 0
	cartas2 = []
	objetos2 = []
	stats2 = STATS_BASE.duplicate()
	oro2 = 0
	transformaciones2 = []
	deudor = 0
	_ultima_voltereta2 = -100.0
	titular = 0


## El kit del J2: su fila, su oro y el efecto de su personaje (mismas reglas que el J1).
func _iniciar_perfil2(id2: String) -> void:
	var datos: Dictionary = PersonajesDB.PERSONAJES[id2]
	cartas2 = _fila_inicial(datos)
	oro2 = int(datos.oro)
	stats2 = STATS_BASE.duplicate()
	_sumar_efecto(datos.efecto, stats2)
	objetos2 = []
	transformaciones2 = []


## Tras nueva_partida: entra el J2 con su personaje (mismas reglas de vida que el J1).
func activar_coop(id2: String) -> void:
	coop = true
	personaje2 = id2 if PersonajesDB.PERSONAJES.has(id2) else personaje
	var datos: Dictionary = PersonajesDB.PERSONAJES[personaje2]
	vida_max2 = 2 if extremo else int(datos.vida) - (2 if mesa >= 4 else 0)
	if clausula("corazon"):
		vida_max2 = maxi(vida_max2 - 2, 2)
	vida2 = vida_max2
	titular = 0
	_iniciar_perfil2(personaje2)
	cartas_cambiadas.emit()
	estado_cambiado.emit()


## Se sigue en solitario (el J2 no ha vuelto a unirse al continuar).
func quitar_coop() -> void:
	_sin_coop()
	estado_cambiado.emit()


func vida_de(i: int) -> int:
	return vida2 if i == 1 and coop else vida


func vida_max_de(i: int) -> int:
	return vida_max2 if i == 1 and coop else vida_max


func vida_titular() -> int:
	return vida_de(titular)


func vida_max_titular() -> int:
	return vida_max_de(titular)


func poner_vida(i: int, nueva: int, nueva_max: int) -> void:
	if i == 1 and coop:
		vida2 = nueva
		vida_max2 = nueva_max
	else:
		vida = nueva
		vida_max = nueva_max
	estado_cambiado.emit()


## Una cura para el equipo (el jefe vencido, el élite con el Collar): a los que sigan en pie.
func curar_equipo(cantidad: int) -> void:
	if vida > 0:
		curar(cantidad, 0)
	if coop and vida2 > 0:
		curar(cantidad, 1)
