class_name Teclas
extends RefCounted
## Las teclas y los botones de jugar, que se cambian en Opciones → CONTROLES → CAMBIAR TECLAS.
##
## Cada acción tiene una tecla principal, que es la que se cambia, y alguna de fábrica más (las
## flechas para moverse, Mayús para rodar, F para el órdago) que sigue valiendo mientras otra
## acción no la coja como principal. Si la tecla nueva ya era la principal de otra acción, las
## dos se intercambian: nunca hay una tecla que haga dos cosas. Los botones del mando, igual.
##
## Valen para quien juega con el teclado entero: solo, online, o en pareja con el otro en mando.
## Con el teclado repartido entre dos (Mando.TECLADO_IZQ y TECLADO_DER) cada mitad tiene sus
## teclas fijas: si el J1 cogiera una flecha, le quitaría las suyas al J2.
## Se guardan en ajustes.cfg (lo hace Juego). Son teclas físicas: la W es la misma en AZERTY.

## Las acciones que se pueden cambiar, en el orden de la pantalla.
const ACCIONES := ["arriba", "abajo", "izquierda", "derecha", "voltereta", "ordago", "interactuar", "cartas"]
const TECLAS_FABRICA := {
	"arriba": [KEY_W, KEY_UP], "abajo": [KEY_S, KEY_DOWN],
	"izquierda": [KEY_A, KEY_LEFT], "derecha": [KEY_D, KEY_RIGHT],
	"voltereta": [KEY_SPACE, KEY_SHIFT], "ordago": [KEY_Q, KEY_F], "interactuar": [KEY_E],
}
const BOTONES_FABRICA := {
	"voltereta": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], "ordago": [JOY_BUTTON_X, JOY_BUTTON_LEFT_SHOULDER],
	"interactuar": [JOY_BUTTON_Y], "cartas": [JOY_BUTTON_BACK],
}
## Lo que no se puede asignar: Esc pausa y cancela; Start pausa; la cruceta mueve.
const TECLAS_PROHIBIDAS := [KEY_ESCAPE]
const BOTONES_PROHIBIDOS := [JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_GUIDE]
const NOMBRES := {
	KEY_SPACE: "ESPACIO", KEY_SHIFT: "MAYÚS", KEY_ENTER: "INTRO", KEY_KP_ENTER: "INTRO",
	KEY_UP: "FLECHA ARRIBA", KEY_DOWN: "FLECHA ABAJO", KEY_LEFT: "FLECHA IZQUIERDA", KEY_RIGHT: "FLECHA DERECHA",
	KEY_BACKSPACE: "RETROCESO", KEY_TAB: "TABULADOR",
}

## La principal de cada acción: {acción: tecla} y {acción: botón}.
static var teclas := {}
static var botones := {}


static func de_fabrica() -> void:
	teclas.clear()
	for a in TECLAS_FABRICA:
		teclas[a] = TECLAS_FABRICA[a][0]
	botones.clear()
	for a in BOTONES_FABRICA:
		botones[a] = BOTONES_FABRICA[a][0]


static func es_de_fabrica() -> bool:
	_preparar()
	for a in TECLAS_FABRICA:
		if teclas[a] != TECLAS_FABRICA[a][0]:
			return false
	for a in BOTONES_FABRICA:
		if botones[a] != BOTONES_FABRICA[a][0]:
			return false
	return true


## Todas las teclas que hacen esa acción ahora, la principal primero.
static func de(accion: String) -> Array:
	_preparar()
	return _activas(teclas, TECLAS_FABRICA, accion)


static func botones_de(accion: String) -> Array:
	_preparar()
	return _activas(botones, BOTONES_FABRICA, accion)


static func es(accion: String, tecla: Key) -> bool:
	return tecla != KEY_NONE and de(accion).has(tecla)


## ¿Se está pulsando alguna tecla de esa acción?
static func pulsada(accion: String) -> bool:
	for k in de(accion):
		if Input.is_physical_key_pressed(k):
			return true
	return false


## La acción de la partida de un botón del mando ("" si no es de ninguna de estas).
static func accion_de_boton(boton: int) -> String:
	for a in BOTONES_FABRICA:
		if botones_de(a).has(boton):
			return a
	return ""


## Cambia la tecla principal. Devuelve false si esa tecla no se puede usar o la acción no va con teclas.
static func asignar(accion: String, tecla: Key) -> bool:
	_preparar()
	if not teclas.has(accion) or tecla == KEY_NONE or TECLAS_PROHIBIDAS.has(tecla):
		return false
	_cambiar(teclas, accion, tecla)
	return true


static func asignar_boton(accion: String, boton: int) -> bool:
	_preparar()
	if not botones.has(accion) or boton < 0 or BOTONES_PROHIBIDOS.has(boton):
		return false
	_cambiar(botones, accion, boton)
	return true


## Cómo se llama la tecla principal de una acción ("" si no tiene).
static func nombre(accion: String) -> String:
	var todas := de(accion) if TECLAS_FABRICA.has(accion) else []
	return nombre_tecla(todas[0]) if not todas.is_empty() else ""


## Todas las teclas de una acción, separadas por barras: "ESPACIO / MAYÚS".
static func texto(accion: String) -> String:
	return " / ".join(de(accion).map(func(k): return nombre_tecla(k)))


## Las de moverse: "WASD / FLECHAS" mientras sean letras sueltas y las flechas sigan siendo suyas.
static func texto_mover() -> String:
	var nombres: Array = ["arriba", "izquierda", "abajo", "derecha"].map(func(a): return nombre(a))
	var juntas := nombres.all(func(n): return n.length() == 1)
	var fuera := ("" if juntas else " ").join(nombres)
	if flechas_libres():
		fuera = Idioma.t("%s / FLECHAS") % fuera
	return fuera


## ¿Siguen las cuatro flechas moviendo como de fábrica?
static func flechas_libres() -> bool:
	for a in ["arriba", "abajo", "izquierda", "derecha"]:
		if not de(a).has(TECLAS_FABRICA[a][1]):
			return false
	return true


static func nombre_tecla(tecla: Key) -> String:
	if NOMBRES.has(tecla):
		return Idioma.t(NOMBRES[tecla])
	# La letra que pone en esa tecla con la distribución de este teclado (la Q de AZERTY es la A).
	var impresa := tecla
	if DisplayServer.get_name() != "headless":
		impresa = DisplayServer.keyboard_get_keycode_from_physical(tecla)
	return OS.get_keycode_string(impresa if impresa != KEY_NONE else tecla).to_upper()


static func cargar(cfg: ConfigFile) -> void:
	de_fabrica()
	for a in TECLAS_FABRICA:
		var k: int = cfg.get_value("teclas", a, teclas[a])
		if k != teclas[a]:
			asignar(a, k as Key)
	for a in BOTONES_FABRICA:
		var b: int = cfg.get_value("botones", a, botones[a])
		if b != botones[a]:
			asignar_boton(a, b)


static func guardar(cfg: ConfigFile) -> void:
	_preparar()
	for a in teclas:
		cfg.set_value("teclas", a, int(teclas[a]))
	for a in botones:
		cfg.set_value("botones", a, botones[a])


# ------------------------------------------------------------ por dentro
static func _preparar() -> void:
	if teclas.is_empty():
		de_fabrica()


## Pone "nueva" de principal de "accion"; si era la principal de otra, esa se queda con la vieja.
static func _cambiar(principales: Dictionary, accion: String, nueva: int) -> void:
	var vieja: int = principales[accion]
	for otra in principales:
		if otra != accion and principales[otra] == nueva:
			principales[otra] = vieja
	principales[accion] = nueva


## La principal y las de fábrica que no ha cogido otra acción como principal.
static func _activas(principales: Dictionary, fabrica: Dictionary, accion: String) -> Array:
	if not principales.has(accion):
		return []
	var fuera := [principales[accion]]
	for extra in fabrica[accion].slice(1):
		if not fuera.has(extra) and not principales.values().has(extra):
			fuera.append(extra)
	return fuera
