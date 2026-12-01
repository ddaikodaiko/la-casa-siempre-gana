class_name CinematicaJefe
extends CanvasLayer
## Entrada de jefe estilo cómic: fondo oscuro, franjas de color, líneas radiales,
## sprite del jefe aumentado entrando con un "swoosh", un flash blanco (o del color
## del jefe) y la pose final. Sin texto: sirve para los seis idiomas; el cartel con
## el nombre lo pone main.gd después. Se salta con cualquier evento de entrada.
##
## Todo el tiempo va a mano (sin tweens): así se comporta igual en el juego de verdad
## y en las pruebas, con pausa o sin ella, y es trivial saltar antes de tiempo.

signal terminada

const DURACION := 1.5  # entre 1,2 y 1,8 s
const DURACION_DESFILE := 1.0  # en el desfile hay 13 jefes seguidos: más corta
const CAPA := 95
const CENTRO := Vector2(260, 180)
const DESTINO := Vector2(240, 190)
const ESCALA := 7.0  # entre x6 y x8 (el tamaño original del sprite es pequeño)
const SYM_POS := Vector2(470, 130)
const MOMENTO_FLASH := 0.45  # parte del tiempo en que ocurre el impacto

## Estilo por jefe: color (borde, destello, franjas), símbolo universal, lado de entrada
## y ajustes opcionales. Si un jefe no está, usa POR_DEFECTO.
const ESTILOS := {
	"pez": {"color": Color8(80, 170, 255), "simbolo": "pez", "lado": "izq", "flash": Color8(120, 200, 255)},
	"dueno": {"color": Color8(247, 198, 74), "simbolo": "sombrero_puro", "lado": "izq"},
	"trilero": {"color": Color8(220, 200, 90), "simbolo": "tres_copas", "lado": "abajo"},
	"cajero": {"color": Color8(220, 170, 60), "simbolo": "lluvia_monedas", "lado": "izq", "sonido_extra": "ganar"},
	"coctelero": {"color": Color8(80, 220, 220), "simbolo": "cocteleras", "lado": "izq"},
	"poker": {"color": Color8(80, 200, 120), "simbolo": "abanico_cartas", "lado": "der"},
	"tragaperras": {"color": Color8(250, 210, 60), "simbolo": "rodillos", "lado": "izq"},
	"ruleta": {"color": Color8(220, 60, 60), "simbolo": "rueda", "lado": "der"},
	"baccarat": {"color": Color8(200, 150, 240), "simbolo": "carta_as", "lado": "izq"},
	"blackjack": {"color": Color8(50, 170, 90), "simbolo": "dos_cartas", "lado": "der"},
	"dados": {"color": Color8(240, 240, 240), "simbolo": "dado", "lado": "izq"},
	"revolver": {"color": Color8(230, 90, 60), "simbolo": "bala", "lado": "der"},
	"bingo": {"color": Color8(255, 130, 200), "simbolo": "bola_bingo", "lado": "abajo"},
}
const POR_DEFECTO := {"color": Color8(230, 60, 60), "simbolo": "ficha", "lado": "izq"}

const COLOR_FONDO := Color(0.0, 0.0, 0.0, 0.72)
const COLOR_FRANJA := Color8(220, 40, 55)  # rojo cómic de las franjas

var _activa := false
var _lanzamiento := 0  # para que un timer de seguridad caduco no cierre una cinemática nueva
var _t := 0.0
var _dur := DURACION
var _id := ""
var _estilo: Dictionary = POR_DEFECTO.duplicate()
var _textura: Texture2D
var _hframes := 1
var _desde := Vector2.ZERO
var _flash_sonado := false
var _extra_sonado := false
var _fondo: ColorRect
var _lienzo: Control
var _sprite: Sprite2D
var _flash: ColorRect


func _init() -> void:
	layer = CAPA


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fondo = ColorRect.new()
	_fondo.color = COLOR_FONDO
	_fondo.size = Vector2(640, 360)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_lienzo = Control.new()
	_lienzo.size = Vector2(640, 360)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_pintar)
	add_child(_lienzo)
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	add_child(_sprite)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.size = Vector2(640, 360)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	visible = false


## Prepara la presentación y la lanza. Vuelve en seguida; emite "terminada" al acabar
## (o al saltarla). Si está desactivada en ajustes o no hay textura, termina en el acto.
func lanzar(id: String, textura: Texture2D, hframes: int, duracion := -1.0) -> void:
	if not Juego.cinematica_jefe or textura == null:
		terminada.emit()
		return
	_id = id
	_estilo = ESTILOS.get(id, POR_DEFECTO)
	_textura = textura
	_hframes = max(hframes, 1)
	_dur = duracion if duracion > 0.0 else DURACION
	_sprite.texture = _textura
	_sprite.hframes = _hframes
	_sprite.frame = 0
	_sprite.region_enabled = false
	_sprite.scale = Vector2.ONE * ESCALA
	_sprite.modulate = Color(1, 1, 1, 1)
	_desde = _lado_a_pos(_estilo.get("lado", "izq"))
	_sprite.position = _desde
	_sprite.offset = Vector2.ZERO
	_flash.color = Color(1, 1, 1, 0)
	_fondo.color = Color(COLOR_FONDO.r, COLOR_FONDO.g, COLOR_FONDO.b, 0.0)
	_flash_sonado = false
	_extra_sonado = false
	_t = 0.0
	visible = true
	_activa = true
	_lanzamiento += 1
	_lienzo.queue_redraw()
	Sonido.tocar("rajo")
	# Red de seguridad: si por lo que sea _process no corre, un timer cierra la cinemática
	# y emite "terminada" para que el juego nunca se quede parado esperándola.
	_programar_cierre_seguro(_dur + 0.5, _lanzamiento)


## Garantiza que, aunque algo deje a _process sin correr, "terminada" se emite y el juego
## sigue. Si alguien lanza otra cinemática antes de que el timer salte, "marca" ya no coincide
## con _lanzamiento y el timer caduco se ignora para no cerrar la nueva.
func _programar_cierre_seguro(segundos: float, marca: int) -> void:
	var t := get_tree().create_timer(segundos, true, true, false)
	t.timeout.connect(func():
		if _activa and marca == _lanzamiento:
			_cerrar())


func _lado_a_pos(lado: String) -> Vector2:
	match lado:
		"der": return Vector2(820, CENTRO.y)
		"abajo": return Vector2(CENTRO.x, 500)
		"arriba": return Vector2(CENTRO.x, -180)
		_: return Vector2(-220, CENTRO.y)


func _process(delta: float) -> void:
	if not _activa:
		return
	_t += delta
	var fase: float = clampf(_t / maxf(_dur, 0.01), 0.0, 1.0)
	# Fondo que entra y sale.
	var alpha_fondo: float = clampf(fase * 8.0, 0.0, 1.0) * clampf((1.0 - fase) * 6.0, 0.0, 1.0)
	_fondo.color = Color(COLOR_FONDO.r, COLOR_FONDO.g, COLOR_FONDO.b, COLOR_FONDO.a * alpha_fondo)
	# Posición del sprite: swoosh con freno cúbico hasta el centro, y asentamiento en la pose.
	if fase < MOMENTO_FLASH:
		var k: float = fase / MOMENTO_FLASH
		k = 1.0 - pow(1.0 - k, 3.0)
		_sprite.position = _desde.lerp(CENTRO, k)
	else:
		var k: float = (fase - MOMENTO_FLASH) / maxf(1.0 - MOMENTO_FLASH, 0.01)
		k = 1.0 - pow(1.0 - clampf(k * 1.3, 0.0, 1.0), 2.0)
		_sprite.position = CENTRO.lerp(DESTINO, k)
	# Un pequeño temblor (vibración) al aterrizar.
	if fase >= 0.5 and fase < 0.78:
		var wob: float = (1.0 - (fase - 0.5) / 0.28) * 3.0
		_sprite.offset = Vector2(randf_range(-wob, wob), randf_range(-wob, wob))
	else:
		_sprite.offset = Vector2.ZERO
	# Flash blanco (o del color del jefe) justo en el impacto.
	var fl := 0.0
	var d := fase - MOMENTO_FLASH
	if d >= 0.0 and d < 0.22:
		fl = 0.75 * (1.0 - d / 0.22)
	var color_flash: Color = _estilo.get("flash", Color(1, 1, 1))
	_flash.color = Color(color_flash.r, color_flash.g, color_flash.b, fl)
	# Sonidos de impacto: una sola vez.
	if not _flash_sonado and fase >= MOMENTO_FLASH - 0.03:
		_flash_sonado = true
		Sonido.tocar("jefe_aparece")
		Sonido.tocar("metralla")
	if not _extra_sonado and fase >= MOMENTO_FLASH + 0.05 and _estilo.has("sonido_extra"):
		_extra_sonado = true
		Sonido.tocar(_estilo["sonido_extra"])
	_lienzo.queue_redraw()
	if _t >= _dur:
		_cerrar()


## Cualquier tecla, botón, ratón o toque la salta.
func _input(evento: InputEvent) -> void:
	if not _activa:
		return
	if evento is InputEventKey and not evento.pressed:
		return
	if evento is InputEventJoypadButton and not evento.pressed:
		return
	if evento is InputEventMouseButton and not evento.pressed:
		return
	if evento is InputEventKey or evento is InputEventJoypadButton \
			or evento is InputEventMouseButton or evento is InputEventScreenTouch:
		saltar()
		get_viewport().set_input_as_handled()


## Fuerza el fin (menú, tecla, lo que sea). Emite "terminada".
func saltar() -> void:
	if not _activa:
		return
	_cerrar()


func _cerrar() -> void:
	if not _activa:
		return
	_activa = false
	visible = false
	_sprite.texture = null
	terminada.emit()


func en_curso() -> bool:
	return _activa


# ---------------------------------------------------------------- pintado
func _pintar() -> void:
	if not _activa:
		return
	var fase: float = clampf(_t / maxf(_dur, 0.01), 0.0, 1.0)
	_pintar_franjas(fase)
	_pintar_rayos(fase)
	_pintar_resplandor(fase)
	_pintar_simbolo(fase)


## Dos franjas grandes de color (una arriba, otra abajo) que entran y salen; estilo cómic.
func _pintar_franjas(fase: float) -> void:
	var ancho_in: float = clampf(fase * 4.0, 0.0, 1.0)
	var ancho_out: float = clampf((1.0 - fase) * 3.5, 0.0, 1.0)
	var k: float = minf(ancho_in, ancho_out)
	var alto: float = 70.0 * k
	var c: Color = _estilo.get("color", POR_DEFECTO.color)
	# Franja superior inclinada
	var ps := PackedVector2Array([Vector2(-20, 60 - alto * 0.5), Vector2(660, 50 - alto * 0.3),
			Vector2(660, 50 + alto * 0.7), Vector2(-20, 60 + alto * 0.5)])
	_lienzo.draw_colored_polygon(ps, c)
	# Franja inferior, color cómic
	var cc := COLOR_FRANJA
	var alto2: float = 60.0 * k
	var pi := PackedVector2Array([Vector2(-20, 290 - alto2 * 0.5), Vector2(660, 280 - alto2 * 0.3),
			Vector2(660, 280 + alto2 * 0.7), Vector2(-20, 290 + alto2 * 0.5)])
	_lienzo.draw_colored_polygon(pi, cc)


## Líneas radiales de velocidad desde el centro-izquierda del sprite.
func _pintar_rayos(fase: float) -> void:
	var alpha: float = clampf(sin(fase * PI) * 1.2, 0.0, 1.0) * 0.6
	if alpha <= 0.01:
		return
	var c := Color(1.0, 1.0, 0.95, alpha)
	var centro: Vector2 = _sprite.position
	var giro: float = fase * TAU * 0.25
	for i in 20:
		var ang: float = giro + i * TAU / 20.0
		var r0 := 60.0
		var r1: float = 320.0 + sin(i * 1.7 + fase * 8.0) * 30.0
		var a: Vector2 = centro + Vector2(cos(ang), sin(ang)) * r0
		var b: Vector2 = centro + Vector2(cos(ang), sin(ang)) * r1
		_lienzo.draw_line(a, b, c, 2.0)


## Un resplandor radial muy suave detrás del sprite, del color del jefe.
func _pintar_resplandor(fase: float) -> void:
	var c: Color = _estilo.get("color", POR_DEFECTO.color)
	var alpha: float = clampf(sin(fase * PI) * 1.2, 0.0, 1.0) * 0.35
	if alpha <= 0.01:
		return
	var centro: Vector2 = _sprite.position
	for i in 6:
		var k: float = i / 6.0
		var r: float = 60.0 + k * 180.0
		var cc := Color(c.r, c.g, c.b, alpha * (1.0 - k))
		_lienzo.draw_circle(centro, r, cc)


## Un signo universal (sin texto) propio del jefe: ficha, carta, dado, copa, pez, etc.
func _pintar_simbolo(fase: float) -> void:
	if fase < 0.2:
		return
	var alpha: float = clampf((fase - 0.2) / 0.3, 0.0, 1.0)
	alpha *= clampf((1.0 - fase) * 3.0, 0.0, 1.0)
	if alpha <= 0.01:
		return
	var c: Color = _estilo.get("color", POR_DEFECTO.color)
	var simb: String = _estilo.get("simbolo", "ficha")
	var cx: float = SYM_POS.x
	var cy: float = SYM_POS.y
	match simb:
		"pez":
			var cc := Color(c.r, c.g, c.b, alpha)
			var p := PackedVector2Array([Vector2(cx - 40, cy), Vector2(cx, cy - 22),
					Vector2(cx + 30, cy), Vector2(cx, cy + 22)])
			_lienzo.draw_colored_polygon(p, cc)
			var cola := PackedVector2Array([Vector2(cx + 30, cy), Vector2(cx + 56, cy - 22),
					Vector2(cx + 56, cy + 22)])
			_lienzo.draw_colored_polygon(cola, cc)
			_lienzo.draw_circle(Vector2(cx - 20, cy - 6), 4, Color(0, 0, 0, alpha))
		"sombrero_puro":
			var cc := Color(c.r, c.g, c.b, alpha)
			_lienzo.draw_rect(Rect2(cx - 40, cy + 6, 80, 8), cc)
			_lienzo.draw_rect(Rect2(cx - 24, cy - 36, 48, 42), cc)
			_lienzo.draw_rect(Rect2(cx - 24, cy - 6, 48, 6), Color(0.1, 0.05, 0.05, alpha))
			_lienzo.draw_rect(Rect2(cx - 50, cy + 32, 40, 8), Color(0.45, 0.25, 0.1, alpha))
			_lienzo.draw_rect(Rect2(cx - 54, cy + 32, 6, 8), Color(1, 0.4, 0.1, alpha))
		"tres_copas":
			var cc := Color(c.r, c.g, c.b, alpha)
			for i in 3:
				var x: float = cx + (i - 1) * 32
				_copa(Vector2(x, cy), 16, cc, alpha)
		"lluvia_monedas":
			for i in 12:
				var x: float = 60 + i * 44 + int(_t * 60) % 44
				var y: float = int(_t * 500 + i * 70) % 400 - 40
				var cc := Color(1.0, 0.82, 0.3, alpha)
				_lienzo.draw_circle(Vector2(x, y), 6, cc)
				_lienzo.draw_arc(Vector2(x, y), 6, 0, TAU, 20, Color(0.6, 0.4, 0.05, alpha), 1.0)
		"cocteleras":
			var cc := Color(c.r, c.g, c.b, alpha)
			_cocktail(Vector2(cx - 18, cy), -0.5, cc, alpha)
			_cocktail(Vector2(cx + 18, cy), 0.5, cc, alpha)
		"abanico_cartas":
			var base := Vector2(cx, cy + 20)
			for i in 5:
				var ang: float = (i - 2) * 0.25
				var tam := Vector2(26, 38)
				_lienzo.draw_set_transform(base, ang, Vector2.ONE)
				_lienzo.draw_rect(Rect2(-tam.x * 0.5, -tam.y, tam.x, tam.y), Color(0.95, 0.95, 0.95, alpha))
				_lienzo.draw_rect(Rect2(-tam.x * 0.5, -tam.y, tam.x, tam.y), Color(c.r, c.g, c.b, alpha), false, 2.0)
			_lienzo.draw_set_transform(Vector2.ZERO)
		"rodillos":
			for i in 3:
				var x: float = cx - 40 + i * 40
				_lienzo.draw_rect(Rect2(x - 16, cy - 28, 32, 56), Color(0, 0, 0, alpha))
				_lienzo.draw_rect(Rect2(x - 16, cy - 28, 32, 56), Color(c.r, c.g, c.b, alpha), false, 2.0)
				var ang: float = _t * 10.0 + i
				_lienzo.draw_circle(Vector2(x, cy + sin(ang) * 20.0), 7, Color(c.r, c.g, c.b, alpha))
		"rueda":
			var r := 42.0
			_lienzo.draw_circle(Vector2(cx, cy), r, Color(0, 0, 0, alpha))
			for i in 8:
				var ang: float = i * TAU / 8.0 + _t * 14.0
				var col: Color = Color(c.r, c.g, c.b, alpha) if i % 2 == 0 else Color(0.95, 0.95, 0.95, alpha)
				var p := PackedVector2Array([
					Vector2(cx, cy),
					Vector2(cx + cos(ang) * r, cy + sin(ang) * r),
					Vector2(cx + cos(ang + TAU / 8.0) * r, cy + sin(ang + TAU / 8.0) * r)])
				_lienzo.draw_colored_polygon(p, col)
			_lienzo.draw_circle(Vector2(cx, cy), 6, Color(0.9, 0.8, 0.2, alpha))
		"carta_as":
			_lienzo.draw_rect(Rect2(cx - 20, cy - 32, 40, 64), Color(0.98, 0.98, 0.98, alpha))
			_lienzo.draw_rect(Rect2(cx - 20, cy - 32, 40, 64), Color(c.r, c.g, c.b, alpha), false, 2.0)
			var p := PackedVector2Array([Vector2(cx, cy - 18), Vector2(cx - 12, cy + 12), Vector2(cx + 12, cy + 12)])
			_lienzo.draw_colored_polygon(p, Color(c.r, c.g, c.b, alpha))
			_lienzo.draw_rect(Rect2(cx - 8, cy, 16, 3), Color(0.98, 0.98, 0.98, alpha))
		"dos_cartas":
			var cc := Color(c.r, c.g, c.b, alpha)
			for i in 2:
				var off := Vector2(i * 20 - 14, i * 6 - 4)
				_lienzo.draw_set_transform(Vector2(cx, cy) + off, (i - 0.5) * 0.3, Vector2.ONE)
				_lienzo.draw_rect(Rect2(-18, -28, 36, 56), Color(0.98, 0.98, 0.98, alpha))
				_lienzo.draw_rect(Rect2(-18, -28, 36, 56), cc, false, 2.0)
			_lienzo.draw_set_transform(Vector2.ZERO)
		"dado":
			_lienzo.draw_set_transform(Vector2(cx, cy), _t * 2.0, Vector2.ONE)
			_lienzo.draw_rect(Rect2(-26, -26, 52, 52), Color(0.98, 0.98, 0.98, alpha))
			_lienzo.draw_rect(Rect2(-26, -26, 52, 52), Color(0.1, 0.1, 0.1, alpha), false, 2.0)
			for p in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10), Vector2(0, 0)]:
				_lienzo.draw_circle(p, 3, Color(0.1, 0.1, 0.1, alpha))
			_lienzo.draw_set_transform(Vector2.ZERO)
		"bala":
			var cc := Color(c.r, c.g, c.b, alpha)
			_lienzo.draw_rect(Rect2(cx - 24, cy - 8, 36, 16), Color(0.85, 0.7, 0.3, alpha))
			var p := PackedVector2Array([Vector2(cx + 12, cy - 8), Vector2(cx + 28, cy), Vector2(cx + 12, cy + 8)])
			_lienzo.draw_colored_polygon(p, cc)
		"bola_bingo":
			_lienzo.draw_circle(Vector2(cx, cy), 28, Color(c.r, c.g, c.b, alpha))
			_lienzo.draw_circle(Vector2(cx, cy), 14, Color(0.98, 0.98, 0.98, alpha))
			_lienzo.draw_circle(Vector2(cx, cy), 5, Color(c.r, c.g, c.b, alpha))
		_:
			var cc := Color(c.r, c.g, c.b, alpha)
			_lienzo.draw_circle(Vector2(cx, cy), 28, cc)
			_lienzo.draw_circle(Vector2(cx, cy), 18, Color(0.98, 0.98, 0.98, alpha))
			_lienzo.draw_circle(Vector2(cx, cy), 10, cc)


func _copa(centro: Vector2, tam: float, c: Color, alpha: float) -> void:
	_lienzo.draw_rect(Rect2(centro.x - tam, centro.y + tam, tam * 2, 3), c)
	_lienzo.draw_rect(Rect2(centro.x - 1, centro.y, 2, tam), c)
	var p := PackedVector2Array([Vector2(centro.x - tam, centro.y - tam),
			Vector2(centro.x + tam, centro.y - tam), Vector2(centro.x, centro.y + 2)])
	_lienzo.draw_colored_polygon(p, Color(c.r, c.g, c.b, alpha))


func _cocktail(centro: Vector2, inclinar: float, c: Color, alpha: float) -> void:
	_lienzo.draw_set_transform(centro, inclinar, Vector2.ONE)
	_lienzo.draw_rect(Rect2(-10, -18, 20, 24), Color(0.95, 0.95, 0.95, alpha))
	_lienzo.draw_rect(Rect2(-12, -22, 24, 6), Color(0.6, 0.6, 0.6, alpha))
	_lienzo.draw_rect(Rect2(-3, 6, 6, 18), Color(0.6, 0.6, 0.6, alpha))
	_lienzo.draw_set_transform(Vector2.ZERO)
	_lienzo.draw_rect(Rect2(centro.x - 12, centro.y - 22, 24, 48), Color(c.r, c.g, c.b, alpha * 0.6), false, 2.0)
