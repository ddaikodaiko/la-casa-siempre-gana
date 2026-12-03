class_name LogrosDB
extends RefCounted
## Los logros y cuándo se consiguen. Se comprueban en los momentos clave de la partida.

const LOGROS := {
	"primera_sangre": {"nombre": "Primera Sangre", "desc": "Elimina a tu primer enemigo."},
	"cien": {"nombre": "Limpieza de Sala", "desc": "Elimina a 100 enemigos en total."},
	"mil": {"nombre": "Exterminador", "desc": "Elimina a 1.000 enemigos en total."},
	"cinco_mil": {"nombre": "Plaga", "desc": "Elimina a 5.000 enemigos en total."},
	"pez": {"nombre": "Pescado Frito", "desc": "Vence al Pez Rojo."},
	"tres_jefes": {"nombre": "Cazador de Jefes", "desc": "Vence a 3 jefes distintos."},
	"todos_jefes": {"nombre": "Dueño del Casino", "desc": "Vence a todos los jefes."},
	"sin_tocar": {"nombre": "Intocable", "desc": "Vence a un jefe sin recibir daño."},
	"ganar": {"nombre": "Desbancado", "desc": "Gana una partida."},
	"tres_victorias": {"nombre": "Cliente Vetado", "desc": "Gana 3 partidas."},
	"todos_ganan": {"nombre": "Equipo Completo", "desc": "Gana con 4 personajes distintos."},
	"mesa_oro": {"nombre": "Mesa de Oro", "desc": "Gana en la Mesa de Oro."},
	"extremo": {"nombre": "Un Solo Corazón", "desc": "Gana en modo extremo."},
	"combo_100": {"nombre": "Buena Mano", "desc": "Consigue un combo de 100."},
	"combo_1000": {"nombre": "Escalera Real", "desc": "Consigue un combo de 1.000."},
	"combo_5000": {"nombre": "Rompebancos", "desc": "Consigue un combo de 5.000."},
	"rico": {"nombre": "Bolsillos Llenos", "desc": "Gana 500 monedas en una partida."},
	"objetos": {"nombre": "Coleccionista", "desc": "Lleva 10 objetos en una partida."},
	"transformacion": {"nombre": "Otra Persona", "desc": "Consigue una transformación."},
	"todas_transf": {"nombre": "Mil Caras", "desc": "Descubre todas las transformaciones."},
	"fila_llena": {"nombre": "Mesa Completa", "desc": "Llena las 8 ranuras de cartas."},
	"trilero": {"nombre": "Ojo de Halcón", "desc": "Gana a los trileros."},
	"doble_cinco": {"nombre": "Nervios de Acero", "desc": "Dobla 5 veces seguidas en el doble o nada."},
	"deudor": {"nombre": "Moroso", "desc": "Deja que el prestamista te cobre un corazón."},
	"mendigo": {"nombre": "Buen Corazón", "desc": "Dale monedas al mendigo."},
	"reto": {"nombre": "Cita Diaria", "desc": "Juega un reto diario."},
	"cartas": {"nombre": "La Baraja Entera", "desc": "Desbloquea todas las cartas."},
	# Voltereta, Fiebre, mesas y órdago: los dos contadores van en Progreso.contadores ("por_los_pelos",
	# "mesas") y los otros dos se marcan con Juego.marcar_logro() en el momento en que pasan.
	"afeitado": {"nombre": "Afeitado Apurado", "desc": "Haz 50 volteretas por los pelos en total."},
	"rojo_vivo": {"nombre": "Al Rojo Vivo", "desc": "Limpia una sala con la Fiebre al máximo."},
	"mal_perdedor": {"nombre": "Mal Perdedor", "desc": "Vuelca 20 mesas en total."},
	"sin_despeinarse": {"nombre": "Sin Despeinarse", "desc": "Vence a un jefe sin gastar ningún órdago."},
	# Roce, Desatado y propina: contadores "roces", "desatados" y "propinas" de Progreso.contadores.
	"roces": {"nombre": "A Flor de Piel", "desc": "Deja que 100 balas te pasen rozando sin rodar."},
	"desatado": {"nombre": "Sin Freno", "desc": "Desátate 25 veces en total."},
	"servicio": {"nombre": "Servicio Rápido", "desc": "Cobra 25 propinas por rapidez."},
	# Sala de apuestas: se marcan con Juego.marcar_logro() desde Apuestas.
	"premio_gordo": {"nombre": "Premio Gordo", "desc": "Saca tres sietes en la tragaperras."},
	"a_la_ruina": {"nombre": "A la Ruina", "desc": "Apuesta todo tu oro (20 o más) en la ruleta y piérdelo."},
	# Rangos: el contador "raros" va en Progreso.contadores; "elite_limpio" lo marca main al matarlo.
	"cazador_raros": {"nombre": "Cazarrarezas", "desc": "Elimina a 50 enemigos raros."},
	"elite_limpio": {"nombre": "Trato VIP", "desc": "Elimina a un élite sin recibir daño desde que aparece."},
	# El Bote: contadores "botes" y "plenos"; los dos últimos los marca main en el momento.
	"botes": {"nombre": "Cliente de Caja", "desc": "Cobra 20 botes en total."},
	"pleno": {"nombre": "Pleno", "desc": "Cobra un bote lleno."},
	"avaricia": {"nombre": "La Avaricia Rompe el Saco", "desc": "Pierde un peldaño de un bote de 5 o más."},
	# Secretos: hasta conseguirlos solo se ve la pista. Los marca quien corresponde en el momento.
	"deuda_saldada": {"nombre": "Deuda Saldada", "desc": "Págale 120 monedas al prestamista en una partida.",
		"secreto": true,
		"pista": "Hay quien siempre paga lo que debe."},
	"tres_sietes": {"nombre": "Siete, Siete, Siete", "desc": "Saca tres veces el premio gordo de la tragaperras.",
		"secreto": true,
		"pista": "A la tercera, la máquina te reconoce."},
	"bola_amanada": {"nombre": "La Bola Amañada", "desc": "Acierta 5 veces seguidas en la ruleta.", "secreto": true,
		"pista": "La bola también tiene favoritos."},
	"sin_huellas": {"nombre": "Sin Dejar Huellas", "desc": "Gana una partida sin volcar ninguna mesa.", "secreto": true,
		"pista": "Deja el mobiliario como estaba."},
	"pez_volador": {"nombre": "El Pez Volador", "desc": "Vence al Pez Rojo en menos de 10 segundos.", "secreto": true,
		"pista": "Ni le dio tiempo a mojarse."},
	"ultimo_baile": {"nombre": "Último Baile", "desc": "Gana una partida con un solo corazón o menos.", "secreto": true,
		"pista": "Sal por la puerta cuando ya no te quede nada."},
	"mano_vacia": {"nombre": "Mano Vacía", "desc": "Llega al Dueño con dos cartas o menos.", "secreto": true,
		"pista": "Di que no a todo lo que te ofrezcan."},
	"golpe_perfecto": {"nombre": "El Golpe Perfecto", "desc": "Supera un piso entero sin recibir un golpe.",
		"secreto": true,
		"pista": "Que nadie te ponga la mano encima."},
	"matematicas": {"nombre": "Matemáticas de Casino", "desc": "Multiplica un ciclo por 25 o más.", "secreto": true,
		"pista": "Multiplica hasta que no te crean."},
	"casa_pierde": {"nombre": "La Casa Pierde", "desc": "Vence al Dueño en menos de 20 segundos.", "secreto": true,
		"pista": "Que no le dé tiempo a terminar la frase."},
	"amigos_intimos": {"nombre": "Amigos Íntimos", "desc": "Reanima 10 veces a tu pareja en cooperativo.",
		"secreto": true,
		"pista": "Nadie se queda en el suelo."},
	"cliente_habitual": {"nombre": "Cliente Habitual", "desc": "Juega el reto diario 7 días seguidos.", "secreto": true,
		"pista": "La casa agradece la constancia."},
}


static func nombre(id: String) -> String:
	return Idioma.t(LOGROS[id].nombre)


static func descripcion(id: String) -> String:
	return Idioma.t(LOGROS[id].desc)


static func secreto(id: String) -> bool:
	return bool(LOGROS[id].get("secreto", false))


static func pista(id: String) -> String:
	return Idioma.t(String(LOGROS[id].get("pista", "")))


## [conseguidos, total] de los secretos.
static func cuenta_secretos() -> Array:
	var ids: Array = LOGROS.keys().filter(func(id): return secreto(id))
	return [ids.filter(func(id): return Progreso.logros.has(id)).size(), ids.size()]
