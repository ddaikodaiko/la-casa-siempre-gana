class_name CartasDB
extends RefCounted
## Todas las cartas. Añadir una nueva es añadir una entrada aquí y su dibujo.

enum Tipo { ATAQUE, MODIFICADOR, MULTIPLICADOR }

const PESO_RAREZA := [60.0, 30.0, 10.0]
const PRECIO_RAREZA := [12, 22, 38]
const NOMBRE_RAREZA := ["COMÚN", "RARA", "LEGENDARIA"]

const CARTAS := {
	# ---- Ataques: lo que de verdad hace daño.
	"bala": {"nombre": "Calderilla", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 5.0, "n": 1,
		"desc": "Lanza una moneda al enemigo más cercano."},
	"abanico": {"nombre": "Abanico de Naipes", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 3.0, "n": 3,
		"desc": "Tres naipes en abanico, de corto alcance."},
	"reparto": {"nombre": "Reparto Rápido", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 3.0, "n": 3,
		"desc": "Tres cartas seguidas en línea recta."},
	"bola": {"nombre": "Bola de Ruleta", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 4.0, "n": 1, "rebote": 4,
		"desc": "Va saltando de enemigo en enemigo, hasta 4 veces."},
	"dados": {"nombre": "Tirada de Dados", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 4.0, "n": 2, "azar": true,
		"desc": "Dos dados. Cada uno hace entre 1 y 7 de daño."},
	"molotov": {"nombre": "Cóctel Molotov", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 5.0, "n": 1, "quema": 1,
		"radio": 26.0,
		"desc": "La barra invita: explota y deja a todos ardiendo."},
	"rayo": {"nombre": "Neón", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 3.0, "n": 3,
		"desc": "Una descarga del cartel luminoso que salta entre 3 enemigos."},
	"cuchilla": {"nombre": "Navaja del Tahúr", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 4.0, "n": 1,
		"desc": "Una navaja orbita a tu alrededor durante el ciclo."},
	"explosion": {"nombre": "Bote Gordo", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 8.0, "n": 1,
		"desc": "Revienta el grupo más cercano. Daña en área."},
	"nova": {"nombre": "Ronda para Todos", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 2.0, "n": 8,
		"desc": "Ocho monedas en todas direcciones."},
	"boomerang": {"nombre": "Baraja de Vuelta", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 4.0, "n": 1, "perfora": 99,
		"vuelve": true,
		"desc": "Sale, lo atraviesa todo y regresa a tu mano."},
	"lluvia": {"nombre": "Lluvia de Fichas", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 4.0, "n": 4, "radio": 16.0,
		"desc": "Cuatro fichas caen sobre los enemigos más cercanos."},
	"as_picas": {"nombre": "As de Picas", "tipo": Tipo.ATAQUE, "rareza": 2, "dano": 16.0, "n": 1, "perfora": 4,
		"desc": "Un solo naipe, muy fuerte, que atraviesa 4 enemigos."},
	"jackpot": {"nombre": "Jackpot", "tipo": Tipo.ATAQUE, "rareza": 2, "dano": 20.0, "n": 1, "radio": 70.0,
		"desc": "Tres sietes. Una explosión enorme."},

	"billete": {"nombre": "Fajo Volador", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 2.0, "n": 5,
		"desc": "Cinco billetes en línea casi recta."},
	"taco": {"nombre": "Taco de Billar", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 6.0, "n": 1, "perfora": 2,
		"desc": "Golpe corto que atraviesa 2 enemigos."},
	"bola8": {"nombre": "Bola Ocho", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 6.0, "n": 2, "radio": 22.0,
		"desc": "Dos pequeñas explosiones sobre los más cercanos."},
	"dardo": {"nombre": "Dardo de Diana", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 9.0, "n": 1, "crit": 0.5,
		"desc": "Un dardo con un 50% de hacer daño doble."},
	"ruleta_gira": {"nombre": "Ruleta Giratoria", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 3.0, "n": 2,
		"desc": "Dos fichas orbitan a tu alrededor durante el ciclo."},

	"recortada": {"nombre": "Recortada", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 2.0, "n": 6,
		"desc": "Seis perdigones en abanico ancho. Poco alcance y mucho empujón."},
	"tommy": {"nombre": "Metralleta", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 1.5, "n": 8,
		"desc": "Ocho balas a ráfaga, una detrás de otra."},
	"ruleta_rusa": {"nombre": "Ruleta Rusa", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 6.0, "n": 1,
		"desc": "Una bala. Una de cada seis veces hace daño x6."},
	"dinamita": {"nombre": "Cartucho de Dinamita", "tipo": Tipo.ATAQUE, "rareza": 1, "dano": 14.0, "n": 1,
		"radio": 44.0,
		"desc": "Lo lanzas, cuenta hasta uno y revienta en área."},
	"laser": {"nombre": "Láser de Seguridad", "tipo": Tipo.ATAQUE, "rareza": 2, "dano": 9.0, "n": 1,
		"desc": "Un rayo instantáneo que lo atraviesa todo en línea recta."},
	"corcho": {"nombre": "Corcho de Champán", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 5.0, "n": 1, "paredes": 3,
		"desc": "Rebota 3 veces en las paredes y empuja fuerte."},
	"mina": {"nombre": "Ficha Trampa", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 9.0, "n": 2, "radio": 24.0,
		"desc": "Dejas dos fichas en el suelo que estallan cuando alguien las pisa."},
	"botella": {"nombre": "Botella Rota", "tipo": Tipo.ATAQUE, "rareza": 0, "dano": 7.0, "n": 1,
		"desc": "Un barrido cuerpo a cuerpo que aparta a todos los que tienes encima."},

	# ---- Modificadores: los gasta el siguiente ataque de su derecha.
	"ciega_peq": {"nombre": "Ciega Pequeña", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "dano", "valor": 2.0,
		"desc": "El siguiente ataque hace +2 de daño."},
	"afilar": {"nombre": "Apuesta Alta", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "dano", "valor": 3.0,
		"desc": "El siguiente ataque hace +3 de daño."},
	"ciega_grande": {"nombre": "Ciega Grande", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "dano", "valor": 5.0,
		"desc": "El siguiente ataque hace +5 de daño."},
	"subir": {"nombre": "Subir la Apuesta", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "pct", "valor": 0.5,
		"desc": "El siguiente ataque hace un 50% más de daño."},
	"doble": {"nombre": "Doblar", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "n", "valor": 1,
		"desc": "El siguiente ataque lanza +1 proyectil."},
	"perforar": {"nombre": "Farol", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "perfora", "valor": 2,
		"desc": "El siguiente ataque atraviesa 2 enemigos más (o gana alcance)."},
	"quemar": {"nombre": "Mesa Caliente", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "quema", "valor": 1,
		"desc": "El siguiente ataque deja a los enemigos ardiendo."},
	"rebote": {"nombre": "Carambola", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "rebote", "valor": 2,
		"desc": "El siguiente ataque rebota 2 veces hacia otro enemigo."},
	"hielo": {"nombre": "Sangre Fría", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "frio", "valor": 1,
		"desc": "El siguiente ataque ralentiza a los enemigos."},
	"marcada": {"nombre": "Carta Marcada", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "crit", "valor": 0.25,
		"desc": "El siguiente ataque tiene un 25% de hacer daño doble."},
	"ficha_oro": {"nombre": "Ficha de Oro", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "oro", "valor": 1,
		"desc": "Lo que mate el siguiente ataque suelta siempre una moneda."},
	"resto": {"nombre": "Todo al Resto", "tipo": Tipo.MODIFICADOR, "rareza": 2, "mod": "resto", "valor": 8,
		"desc": "El siguiente ataque hace +1 de daño por cada 8 monedas que tengas."},
	"comodin": {"nombre": "Comodín", "tipo": Tipo.MODIFICADOR, "rareza": 2, "mod": "comodin", "valor": 0,
		"desc": "Se convierte en una copia de la carta de su izquierda."},
	"tapete": {"nombre": "Tapete Verde", "tipo": Tipo.MODIFICADOR, "rareza": 2, "mod": "aura", "valor": 2.0,
		"desc": "TODOS los ataques a su derecha hacen +2 de daño."},
	"alfombra": {"nombre": "Alfombra Roja", "tipo": Tipo.MODIFICADOR, "rareza": 2, "mod": "aura_perfora", "valor": 1,
		"desc": "TODOS los ataques a su derecha atraviesan 1 enemigo más."},

	"cortar": {"nombre": "Cortar la Baraja", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "corte", "valor": 2,
		"desc": "El siguiente ataque lanza +2 proyectiles, pero hace un 30% menos."},
	"sobre": {"nombre": "Sobre Bajo Cuerda", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "sobre", "valor": 1,
		"desc": "El siguiente ataque hace +1 de daño por cada carta a su izquierda."},
	"mano": {"nombre": "Mano Caliente", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "mano", "valor": 2,
		"desc": "El siguiente ataque hace +2 de daño y quema."},

	"trucada": {"nombre": "Bala Trucada", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "busca", "valor": 1,
		"desc": "El siguiente ataque persigue a los enemigos."},
	"empujon": {"nombre": "Empujón", "tipo": Tipo.MODIFICADOR, "rareza": 0, "mod": "empuje", "valor": 1,
		"desc": "El siguiente ataque empuja el triple y aturde un momento."},
	"metralla": {"nombre": "Metralla", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "metralla", "valor": 1,
		"desc": "El siguiente ataque suelta 3 esquirlas al impactar."},
	"calibre": {"nombre": "Gran Calibre", "tipo": Tipo.MODIFICADOR, "rareza": 1, "mod": "calibre", "valor": 4.0,
		"desc": "El siguiente ataque hace +4 de daño con balas más gordas y lentas."},

	# ---- Multiplicadores: solo miran lo que tienen a su izquierda.
	"propina": {"nombre": "Propina", "tipo": Tipo.MULTIPLICADOR, "rareza": 0, "mult": "fijo", "valor": 1.5,
		"desc": "x1.5 a todo lo que tiene a la izquierda."},
	"eco": {"nombre": "Reapuesta", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "eco",
		"desc": "Repite el ataque anterior a la mitad de daño."},
	"doble_nada": {"nombre": "Doble o Nada", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "fijo", "valor": 2.0,
		"desc": "x2 a todo lo que tiene a la izquierda."},
	"pareja": {"nombre": "Pareja", "tipo": Tipo.MULTIPLICADOR, "rareza": 0, "mult": "iguales", "cuantas": 2,
		"valor": 2.0,
		"desc": "x2 si a su izquierda hay dos cartas iguales."},
	"trio": {"nombre": "Trío", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "iguales", "cuantas": 3, "valor": 3.0,
		"desc": "x3 si a su izquierda hay tres cartas iguales."},
	"poker": {"nombre": "Póker", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "iguales", "cuantas": 4, "valor": 6.0,
		"desc": "x6 si a su izquierda hay cuatro cartas iguales."},
	"full": {"nombre": "Full", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "full", "valor": 5.0,
		"desc": "x5 si a su izquierda hay un trío y una pareja distintos."},
	"color": {"nombre": "Color", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "color", "valor": 3.0,
		"desc": "x3 si a su izquierda hay 3 cartas o más y todas son del mismo tipo."},
	"escalera": {"nombre": "Escalera", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "escalera", "valor": 0.5,
		"desc": "x1 más x0.5 por cada ataque a su izquierda."},
	"cara_cruz": {"nombre": "Cara o Cruz", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "cara_cruz",
		"desc": "Cada ciclo tira una moneda: x3 o x1."},
	"all_in": {"nombre": "All In", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "all_in", "valor": 3.0,
		"desc": "x3 si está en la última ranura y la fila está llena."},
	"racha": {"nombre": "Racha Caliente", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "racha", "valor": 0.25,
		"desc": "+x0.25 por cada sala seguida limpiada sin recibir daño."},
	"hucha": {"nombre": "Hucha", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "hucha", "valor": 0.25,
		"desc": "+x0.25 por cada 10 monedas que tengas."},
	"mano_muerta": {"nombre": "Mano del Muerto", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "mano_muerta",
		"valor": 3.0,
		"desc": "x3 si te queda un corazón o menos."},
	"solitario": {"nombre": "Solitario", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "solitario", "valor": 3.0,
		"desc": "x3 si es el único multiplicador de la fila."},
	"doble_pareja": {"nombre": "Doble Pareja", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "doble_pareja",
		"valor": 4.0,
		"desc": "x4 si a su izquierda hay dos parejas distintas."},
	"carta_alta": {"nombre": "Carta Alta", "tipo": Tipo.MULTIPLICADOR, "rareza": 0, "mult": "carta_alta", "valor": 3.0,
		"desc": "x3 si a su izquierda hay exactamente un ataque."},
	"siete": {"nombre": "Siete de la Suerte", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "siete", "valor": 7.0,
		"desc": "x7 si tiene exactamente siete cartas a su izquierda."},
	"tres_ataques": {"nombre": "A la Tercera", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "tres_ataques",
		"valor": 3.0,
		"desc": "x3 si a su izquierda hay exactamente tres ataques."},
	"bancarrota": {"nombre": "Bancarrota", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "bancarrota", "valor": 3.0,
		"desc": "x3 si no te queda ni una moneda."},
	"mesa_llena": {"nombre": "Mesa Llena", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "mesa_llena", "valor": 0.25,
		"desc": "x1 más x0.25 por cada carta de la fila."},
	"rojo_negro": {"nombre": "Rojo o Negro", "tipo": Tipo.MULTIPLICADOR, "rareza": 0, "mult": "rojo_negro",
		"valor": 2.0,
		"desc": "x2 si está en una ranura impar: la 1, la 3, la 5..."},
	"casa": {"nombre": "La Casa Gana", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "casa", "valor": 2.5,
		"desc": "x2.5, pero te cuesta 1 moneda en cada ciclo."},

	"fiebre": {"nombre": "Fiebre del Juego", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "fiebre", "valor": 0.5,
		"desc": "x1 más x0.5 por cada nivel de Fiebre."},
	"pelos": {"nombre": "Por los Pelos", "tipo": Tipo.MULTIPLICADOR, "rareza": 1, "mult": "voltereta", "valor": 3.0,
		"desc": "x3 si has hecho una voltereta en los últimos 2 segundos."},
	"ordago": {"nombre": "Órdago", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "mult": "ordago", "valor": 1.0,
		"desc": "x1 más x1 por cada órdago que guardes sin gastar."},

	# ---- Las de los jefes: solo las consigue la Crupier, robándoselas al vencerlos. No salen en
	# tiendas, tesoros ni colección. "como" es el ataque al que se parecen (efecto y sonido).
	"jefe_pez": {"nombre": "Escama Roja", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "pez", "como": "bola", "dano": 7.0,
		"n": 2, "rebote": 4,
		"desc": "Dos bolas que rebotan entre los enemigos."},
	"jefe_tragaperras": {"nombre": "Palanca Trucada", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "jefe": "tragaperras",
		"mult": "fijo", "valor": 2.5,
		"desc": "x2.5 a todo lo que tiene a la izquierda."},
	"jefe_ruleta": {"nombre": "Cilindro Robado", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "ruleta",
		"como": "ruleta_gira", "dano": 6.0, "n": 3,
		"desc": "Tres ruletas que giran a tu alrededor."},
	"jefe_baccarat": {"nombre": "Ala de Mosca", "tipo": Tipo.MODIFICADOR, "rareza": 2, "jefe": "baccarat", "mod": "n",
		"valor": 2,
		"desc": "El siguiente ataque lanza 2 más."},
	"jefe_blackjack": {"nombre": "Veintiuno", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "jefe": "blackjack",
		"mult": "tres_ataques", "valor": 5.0,
		"desc": "x5 si a su izquierda hay exactamente tres ataques."},
	"jefe_dados": {"nombre": "Dados Cargados", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "dados", "como": "dados",
		"dano": 8.0, "n": 3, "azar": true,
		"desc": "Tres dados: de la cuarta parte a casi el doble de daño."},
	"jefe_revolver": {"nombre": "La Sexta Bala", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "revolver",
		"como": "ruleta_rusa", "dano": 12.0, "n": 1,
		"desc": "Una de cada seis veces hace x6 de daño."},
	"jefe_bingo": {"nombre": "Bombo del Bingo", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "bingo", "como": "lluvia",
		"dano": 7.0, "n": 6, "radio": 24.0,
		"desc": "Llueven seis bolas sobre los enemigos."},
	"jefe_trilero": {"nombre": "Cubilete Vacío", "tipo": Tipo.MODIFICADOR, "rareza": 2, "jefe": "trilero", "mod": "pct",
		"valor": 1.0,
		"desc": "El siguiente ataque hace el doble de daño."},
	"jefe_cajero": {"nombre": "Cajón de la Caja", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "jefe": "cajero",
		"mult": "hucha", "valor": 0.5,
		"desc": "+x0.5 por cada 10 monedas que tengas."},
	"jefe_coctelero": {"nombre": "Combinado de la Casa", "tipo": Tipo.ATAQUE, "rareza": 2, "jefe": "coctelero",
		"como": "molotov", "dano": 9.0, "n": 2, "quema": 1,
		"desc": "Dos cócteles que dejan el suelo ardiendo."},
	"jefe_poker": {"nombre": "Cara de Póker", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "jefe": "poker",
		"mult": "iguales", "cuantas": 2, "valor": 4.0,
		"desc": "x4 si a su izquierda hay dos cartas iguales."},
	"jefe_dueno": {"nombre": "Firma del Dueño", "tipo": Tipo.MULTIPLICADOR, "rareza": 2, "jefe": "dueno",
		"mult": "fijo", "valor": 4.0,
		"desc": "x4 a todo lo que tiene a la izquierda."},
}


## Las que se roban a los jefes: fuera de la baraja normal.
static func es_de_jefe(id: String) -> bool:
	return CARTAS.has(id) and CARTAS[id].has("jefe")


## Todas menos las de los jefes: lo que sale en el juego, se desbloquea y se colecciona.
static func baraja() -> Array:
	return CARTAS.keys().filter(func(id): return not es_de_jefe(id))


## La carta única de ese jefe, o "".
static func carta_de_jefe(jefe: String) -> String:
	return "jefe_" + jefe if es_de_jefe("jefe_" + jefe) else ""


static func nombre(id: String) -> String:
	return Idioma.t(CARTAS[id].nombre)


static func descripcion(id: String) -> String:
	return Idioma.t(CARTAS[id].desc)


static func textura(id: String) -> Texture2D:
	return load("res://assets/cartas/%s.png" % id)
