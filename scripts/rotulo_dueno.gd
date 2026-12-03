class_name RotuloDueno
extends Control
## El rótulo bajo del Dueño: su retrato y una frase, sin parar la partida. Se salta con Intro, con
## el botón de interactuar del mando o tocándolo. Si empieza una pelea, se calla.

const CAJA := Rect2(112, 236, 416, 50)
const ANCHO_TEXTO := 352.0
const COLOR_TEXTO := Color8(232, 160, 190)
const COLOR_PIE := Color8(168, 154, 142)

var _cola: Array = []  # ids de FrasesDB por decir
var _texto := ""
var _t := 0.0
var _dura := 0.0
var _retrato: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(640, 360)
	visible = false
	_retrato = load("res://assets/personajes/dueno_retrato.png")


## Dice una o varias frases, una detrás de otra.
func decir(ids: Array) -> void:
	_cola = ids.duplicate()
	_siguiente()


func callar() -> void:
	_cola = []
	visible = false


func diciendo() -> bool:
	return visible


func texto() -> String:
	return _texto if visible else ""


func _siguiente() -> void:
	if _cola.is_empty():
		visible = false
		return
	_texto = FrasesDB.texto_historia(String(_cola.pop_front()))
	_t = 0.0
	_dura = 2.4 + 0.05 * _texto.length()
	visible = _texto != ""
	if not visible:
		_siguiente()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _t >= _dura:
		_siguiente()
	queue_redraw()


## True si el evento se lo ha quedado el rótulo (para no disparar ni rodar a la vez).
func evento(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_siguiente()
		return true
	if Mando.accion(e) == "interactuar":
		_siguiente()
		return true
	var punto := Vector2(-1, -1)
	if e is InputEventScreenTouch and e.pressed:
		punto = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		punto = e.position
	if CAJA.has_point(punto):
		_siguiente()
		return true
	return false


func _draw() -> void:
	var a := clampf(_t / 0.15, 0.0, 1.0) * clampf((_dura - _t) / 0.25, 0.0, 1.0)
	draw_rect(CAJA, Color(0.07, 0.05, 0.1, 0.88 * a))
	draw_rect(CAJA, Color(COLOR_TEXTO, 0.8 * a), false, 1.0)
	draw_texture_rect(_retrato, Rect2(CAJA.position + Vector2(8, 9), Vector2(32, 32)), false, Color(1, 1, 1, a))
	draw_multiline_string(Juego.fuente, CAJA.position + Vector2(50, 16), _texto, HORIZONTAL_ALIGNMENT_LEFT,
			ANCHO_TEXTO, 8, 3, Color(COLOR_TEXTO, a))
	var pie := Idioma.t("ENTER: SEGUIR") if not Juego.tactil else ""
	draw_string(Juego.fuente, CAJA.position + Vector2(CAJA.size.x - 104, 46), pie, HORIZONTAL_ALIGNMENT_RIGHT, 100, 8,
			Color(COLOR_PIE, 0.6 * a))
