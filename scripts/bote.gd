class_name Bote
extends RefCounted
## El Bote: cada sala limpia lo sube un peldaño y cada golpe lo baja uno. Al acabar la pelea sale
## en el suelo: quedándote encima lo cobras (y vuelve a cero); si te vas, sigue corriendo. Cuanto
## más aguantas, mejor el premio. El nivel vive en Juego.bote; aquí están los premios y los textos.

const MAX := 6
const AGUANTE := 0.6  # segundos encima para cobrarlo: así nadie lo coge sin querer al pasar
const AVARICIA := 5  # perder un peldaño desde aquí tiene su logro
## Dónde puede salir, por orden: lejos de los pasillos de las puertas y del premio del centro.
const SITIOS := [Vector2(72, 52), Vector2(-72, 52), Vector2(72, -52), Vector2(-72, -52), Vector2(0, 70),
		Vector2(0, -70)]
const NOMBRES := ["", "MONEDAS", "MÁS MONEDAS", "MEDIO CORAZÓN", "UNA CARTA", "CARTA BUENA Y ÓRDAGO", "UN OBJETO"]


## Lo que da cobrar en ese peldaño: monedas (entre los dos en pareja) y, según el nivel, "cura",
## "cartas" (cuántas se ofrecen, con su "suerte"), "ordagos" u "objeto". Lo demás es por jugador.
static func premio(nivel: int, piso: int) -> Dictionary:
	match clampi(nivel, 0, MAX):
		1: return {"monedas": 4 + 2 * piso}
		2: return {"monedas": 8 + 4 * piso}
		3: return {"monedas": 8 + 4 * piso, "cura": 1}
		4: return {"monedas": 8 + 4 * piso, "cartas": 3, "suerte": 0.5}
		5: return {"monedas": 12 + 5 * piso, "cartas": 3, "suerte": 1.5, "ordagos": 1}
		6: return {"monedas": 20 + 6 * piso, "objeto": true, "ordagos": 1}
	return {"monedas": 0}


static func nombre(nivel: int) -> String:
	return Idioma.t(NOMBRES[clampi(nivel, 0, MAX)]) if nivel > 0 else ""


## Las monedas de cada uno: en pareja, a medias (hacia arriba).
static func parte(monedas: int, jugadores: int) -> int:
	return ceili(monedas / float(maxi(jugadores, 1)))


## El primer sitio libre de columnas y mesas; si no queda ninguno, el centro.
static func sitio(centro: Vector2, cajas: Array) -> Vector2:
	for s in SITIOS:
		var p: Vector2 = centro + s
		var libre := true
		for caja in cajas:
			if caja.grow(12.0).has_point(p):
				libre = false
				break
		if libre:
			return p
	return centro
