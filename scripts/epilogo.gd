class_name Epilogo
extends Control
## El final alternativo: si ganas con las tres pistas del Dueño oídas, te lo cuenta entero antes
## del marcador. Intro (o A, o un toque) pasa la línea; Esc, todo.

signal terminado

const COLOR_FONDO := Color8(10, 8, 16)
const COLOR_TEXTO := Color8(232, 160, 190)
const COLOR_GRIS := Color8(168, 154, 142)
const SEG_LINEA := 3.6

var _ids: Array = []
var _i := 0
var _t := 0.0
var _retrato: Texture2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(640, 360)
	visible = false
	_retrato = load("res://assets/personajes/dueno_retrato.png")


func mostrar(ids: Array) -> void:
	_ids = ids.duplicate()
	_i = 0
	_t = 0.0
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _t >= SEG_LINEA + FrasesDB.texto_historia(String(_ids[_i])).length() * 0.04:
		_pasar()
	queue_redraw()


func _pasar() -> void:
	_i += 1
	_t = 0.0
	if _i >= _ids.size():
		_cerrar()


func _cerrar() -> void:
	visible = false
	terminado.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	match Mando.tecla(evento):
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_pasar()
		KEY_ESCAPE:
			_cerrar()
		_:
			if not (evento is InputEventScreenTouch and evento.pressed):
				return
			_pasar()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), COLOR_FONDO)
	draw_texture_rect(_retrato, Rect2(288, 70, 64, 64), false)
	# Las líneas anteriores, en gris; la de ahora, entera.
	var y := 180.0
	for k in range(maxi(_i - 2, 0), mini(_i + 1, _ids.size())):
		var ahora := k == _i
		var texto := FrasesDB.texto_historia(String(_ids[k]))
		draw_multiline_string(Juego.fuente, Vector2(60, y), texto, HORIZONTAL_ALIGNMENT_CENTER, 520, 8, 3,
				COLOR_TEXTO if ahora else COLOR_GRIS)
		y += (12.0 * ceilf(Juego.fuente.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, 520, 8, 3).y / 12.0)
				+ 10.0)
	draw_string(Juego.fuente, Vector2(0, 340), Idioma.t("ENTER: SEGUIR"), HORIZONTAL_ALIGNMENT_CENTER, 640, 8,
			COLOR_GRIS)
