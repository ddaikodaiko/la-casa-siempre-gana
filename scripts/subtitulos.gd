class_name Subtitulos
extends Control
## Subtítulos de los sonidos que dicen algo (accesibilidad, Opciones → SUBTÍTULOS): una línea breve
## abajo a la izquierda cuando llega una oleada, se cierran las puertas, entra el jefe, te dan...
## Los disparos y los golpes de cada enemigo no: serían ruido. Solo con el ajuste activado.

## Sonido → texto (clave de Idioma). Solo los sonidos que avisan de algo que no siempre se ve.
const TEXTOS := {
	"oleada": "(LLEGA OTRA OLEADA)",
	"puerta_cierra": "(SE CIERRAN LAS PUERTAS)",
	"puerta_abre": "(SE ABREN LAS PUERTAS)",
	"jefe_aparece": "(ENTRA EL JEFE)",
	"jefe_muere": "(CAE EL JEFE)",
	"dano": "(TE HAN DADO)",
	"aviso": "(¡CUIDADO!)",
	"por_los_pelos": "(¡POR LOS PELOS!)",
	"fiebre": "(SUBE LA FIEBRE)",
	"desatado": "(¡DESATADO!)",
	"ordago": "(¡ÓRDAGO!)",
	"mesa_rota": "(UNA MESA SE ROMPE)",
	"premio_gordo": "(¡PREMIO GORDO!)",
	"transformacion": "(TRANSFORMACIÓN)",
	"bajar": "(BAJAS DE PISO)",
}
const DURA := 2.0  # segundos que se ve cada uno
const MAXIMO := 3  # los que caben a la vez: si llega otro, se va el más viejo
const COLOR_CREMA := Color8(247, 236, 210)

var _lineas: Array = []  # [{"id": sonido, "t": segundos que le quedan}], el más nuevo al final


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(640, 360)
	Sonido.al_sonar(oir)


## Ha sonado algo: si dice algo y los subtítulos están puestos, sale (o se renueva si ya estaba).
func oir(nombre: String) -> void:
	if not Juego.subtitulos or not TEXTOS.has(nombre):
		return
	for l in _lineas:
		if l.id == nombre:
			l.t = DURA
			queue_redraw()
			return
	_lineas.append({"id": nombre, "t": DURA})
	if _lineas.size() > MAXIMO:
		_lineas.pop_front()
	queue_redraw()


func limpiar() -> void:
	_lineas.clear()
	queue_redraw()


## Los sonidos que se están subtitulando ahora, del más viejo al más nuevo (para las pruebas).
func actuales() -> Array:
	return _lineas.map(func(l): return l.id)


func _process(delta: float) -> void:
	if _lineas.is_empty():
		return
	for l in _lineas:
		l.t -= delta
	_lineas = _lineas.filter(func(l): return l.t > 0.0)
	queue_redraw()


func _draw() -> void:
	var y := 296.0
	for i in range(_lineas.size() - 1, -1, -1):
		var texto := Idioma.t(TEXTOS[_lineas[i].id])
		var ancho := Juego.fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var alfa := clampf(_lineas[i].t / 0.3, 0.0, 1.0)  # se apaga en la última décima larga
		draw_rect(Rect2(6, y - 9, ancho + 8, 12), Color(0.06, 0.05, 0.1, 0.78 * alfa))
		draw_string(Juego.fuente, Vector2(10, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(COLOR_CREMA, alfa))
		y -= 14.0
