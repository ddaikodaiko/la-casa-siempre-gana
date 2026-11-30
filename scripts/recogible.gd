class_name Recogible
extends Sprite2D
## Cualquier cosa que el jugador toca en el suelo: monedas, cofres, artículos...

enum Clase { MONEDA, CORAZON, CARTA, COFRE, TRAMPILLA, ARTICULO, OBJETO, EVENTO, MAQUINA, BOTE }

const RADIO := {
	Clase.MONEDA: 9.0, Clase.CORAZON: 10.0, Clase.CARTA: 13.0,
	Clase.COFRE: 14.0, Clase.TRAMPILLA: 15.0, Clase.ARTICULO: 18.0, Clase.OBJETO: 13.0, Clase.EVENTO: 15.0,
	Clase.MAQUINA: 46.0,  # tragaperras y ruleta: se juega con E (o el botón) estando al lado
	Clase.BOTE: 14.0,  # hay que quedarse encima un momento (Bote.AGUANTE)
}

var clase := Clase.MONEDA
var datos: Dictionary = {}  # artículos de tienda: id, precio, tipo; máquinas: maquina
var iman := false

## El Bote: cuánto llevas encima, de 0 a 1 (al llegar a 1 se cobra).
var aguante := 0.0

var _armada := false  # la trampilla no se traga a quien ya estaba encima

var _t := 0.0
var _vel := Vector2.ZERO
var _principal: Node


func iniciar(nueva_clase: int, principal: Node) -> void:
	clase = nueva_clase
	_principal = principal
	if clase == Clase.MONEDA:
		_vel = Vector2.RIGHT.rotated(randf() * TAU) * randf_range(30, 90)


func tocando() -> bool:
	return quien_toca() != null


## El jugador que lo está tocando (en cooperativo, el primero de los dos que esté en pie), o null.
func quien_toca() -> Node2D:
	var lista: Array = _principal.jugadores if _principal.jugadores.size() > 1 else [_principal.jugador]
	for j in lista:
		if Juego.coop and datos.has("dueno") and int(datos.dueno) != j.indice:
			continue  # es del otro
		if not j.caido and position.distance_to(j.position) <= RADIO[clase]:
			return j
	return null


func _physics_process(delta: float) -> void:
	_t += delta
	if clase == Clase.MONEDA:
		_mover_moneda(delta)
	if clase == Clase.TRAMPILLA and not _armada:
		_armada = not tocando()
		return
	if clase == Clase.BOTE:
		_aguantar(delta)
		return
	if clase != Clase.ARTICULO and clase != Clase.MAQUINA:
		var quien := quien_toca()
		if quien != null:
			_principal.recogido(self, quien)


## El Bote se cobra quedándose encima. Si la sala se cerró contigo en ese sitio, antes hay que salir.
func _aguantar(delta: float) -> void:
	var quien := quien_toca()
	if not _armada:
		_armada = quien == null
		return
	aguante = clampf(aguante + (delta if quien != null else -delta * 2.0) / Bote.AGUANTE, 0.0, 1.0)
	scale = Vector2.ONE * (1.0 + 0.25 * aguante)
	if quien != null and aguante >= 1.0:
		_principal.recogido(self, quien)


func _mover_moneda(delta: float) -> void:
	frame = int(_t * 10.0) % 4
	var d := int(datos.get("dueno", -1)) if Juego.coop else -1
	var obj: Node2D = _principal.objetivo_moneda(position, d)
	var hacia: Vector2 = obj.position - position
	var alcance := 150.0 if Juego.stat("iman", obj.indice if Juego.coop else 0) > 0.0 else 42.0
	if iman or hacia.length() < alcance:
		position += hacia.normalized() * (260.0 if iman else 170.0) * delta
	else:
		position += _vel * delta
		_vel = _vel.lerp(Vector2.ZERO, clampf(delta * 5.0, 0.0, 1.0))
		position = position.clamp(Sala.INTERIOR.position + Vector2(4, 4), Sala.INTERIOR.end - Vector2(4, 4))
