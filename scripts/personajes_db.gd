class_name PersonajesDB
extends RefCounted
## Los personajes jugables y las mesas (niveles de dificultad).
##
## Cada personaje tiene una regla propia, que va en "efecto" como una estadística más: así se guarda
## con la partida, la ve el invitado online y, en pareja, cada uno lleva la suya:
##   racha_doble: cada N bajas sin recibir un golpe, su siguiente ciclo de cartas hace el doble.
##   sangria: en combate pierde una moneda cada N segundos; a cero, sus cartas van un 10 % más lentas.
##   oro_bajas: probabilidad de que una moneda de enemigo caiga doble.
##   roba_jefe: cada jefe vencido suelta su carta única (CartasDB, las que llevan "jefe").
##   sin_oro_bajas: los enemigos no le sueltan monedas. vida_monedas: sin monedas, un golpe acaba con ella.
##   voltereta_lenta: lo que tarda de más en volver a rodar. voltereta_golpe: al caer, golpea alrededor.
##   copia_extra: copias de más de una misma carta. repetidas_mudas: las repetidas no cuentan para combos.

const PERSONAJES := {
	"tahur": {"nombre": "El Tahúr", "desc": "Cada 10 bajas sin que le den, su siguiente mano hace el doble de daño.",
		"cartas": ["bala", "abanico"], "vida": 8, "oro": 0, "efecto": {"crit": 0.1, "racha_doble": 10.0},
		"requisito": ""},
	"borracho": {"nombre": "El Borracho",
		"desc": "Cartas rápidas y más oro, pero anda haciendo eses y se bebe las monedas.",
		"cartas": ["molotov", "rayo"], "vida": 10, "oro": 0,
		"efecto": {"ciclo": 0.3, "tambaleo": 1.0, "sangria": 2.0, "oro_bajas": 0.5},
		"requisito": "Vence al Pez Rojo."},
	"crupier": {"nombre": "La Crupier", "desc": "Compra un 25% más barato y a cada jefe le roba una carta única.",
		"cartas": ["reparto", "propina"], "vida": 6, "oro": 20, "efecto": {"descuento": 0.25, "roba_jefe": 1.0},
		"requisito": "Vence a 3 jefes distintos."},
	"heredera": {"nombre": "La Heredera",
		"desc": "Paga los golpes con monedas. Nadie le suelta más y, sin ellas, un golpe es el último.",
		"cartas": ["bala", "hucha"], "vida": 4, "oro": 40,
		"efecto": {"golpe_monedas": 5.0, "vida_monedas": 1.0, "sin_oro_bajas": 1.0, "descuento": 0.2},
		"requisito": "Gana una partida."},
	"mago": {"nombre": "El Ilusionista", "desc": "Una ranura y una copia más, pero sus repetidas no hacen combo.",
		"cartas": ["boomerang", "doble", "comodin"], "vida": 8, "oro": 0,
		"efecto": {"copia_extra": 1.0, "repetidas_mudas": 1.0}, "ranuras": 6,
		"requisito": "Consigue una transformación."},
	"guarda": {"nombre": "El Gorila",
		"desc": "Duro y lento. Tarda más en volver a rodar, pero al caer aplasta alrededor.",
		"cartas": ["botella", "bala"], "vida": 14, "oro": 0,
		"efecto": {"velocidad": -0.15, "voltereta_lenta": 0.4, "voltereta_golpe": 1.0},
		"requisito": "Elimina a 1.000 enemigos en total."},
}

const JEFES := {
	"pez": "EL PEZ ROJO", "tragaperras": "LA TRAGAPERRAS", "ruleta": "LA RULETA",
	"baccarat": "LA MOSCA CRUPIER", "blackjack": "EL REY DEL 21",
	"dados": "LOS DADOS LOCOS", "revolver": "EL REVÓLVER", "bingo": "LA BINGO",
	"trilero": "EL TRILERO MAYOR", "cajero": "LA CAJA REGISTRADORA", "coctelero": "EL COCTELERO",
	"poker": "EL JUGADOR DE PÓKER", "dueno": "EL DUEÑO DEL CASINO",
}

const MESAS := [
	{"nombre": "Mesa Blanca", "desc": "Las reglas de siempre."},
	{"nombre": "Mesa Roja", "desc": "Enemigos con un 25% más de vida."},
	{"nombre": "Mesa Verde", "desc": "Lo anterior y más enemigos en cada sala."},
	{"nombre": "Mesa Negra", "desc": "Lo anterior y la tienda un 30% más cara."},
	{"nombre": "Mesa de Oro", "desc": "Lo anterior, jefes más duros y un corazón menos."},
]


## Contrato de la Casa (el Calor de Hades): castigos sueltos que el jugador combina tras ganar
## una vez con un personaje. Son las mesas descompuestas, más algún mando del director y de la
## tienda. Se suman encima de la mesa elegida. El calor de la partida es la suma.
const CLAUSULAS := {
	"plomo": {"nombre": "FICHAS PESADAS", "desc": "ENEMIGOS CON UN 25% MÁS DE VIDA.", "calor": 1},
	"recargo": {"nombre": "RECARGO", "desc": "LA TIENDA, UN 30% MÁS CARA.", "calor": 1},
	"propina": {"nombre": "SIN PROPINAS", "desc": "EL RELOJ DE LA PROPINA, UN 40% MÁS CORTO.", "calor": 1},
	"oleadas": {"nombre": "PRISAS", "desc": "CADA OLEADA ENTRA ANTES DE QUE ACABES LA ANTERIOR.", "calor": 2},
	"sin_cura": {"nombre": "SIN BOTIQUÍN", "desc": "LA TIENDA NO VENDE CORAZONES.", "calor": 2},
	"corazon": {"nombre": "CORAZÓN EMPEÑADO", "desc": "EMPIEZAS CON UN CORAZÓN MENOS.", "calor": 2},
	"jefes": {"nombre": "JEFES DE HIERRO", "desc": "LOS JEFES, CON UN 40% MÁS DE VIDA.", "calor": 2},
	"ranura": {"nombre": "MESA ESTRECHA", "desc": "EMPIEZAS CON UNA RANURA MENOS.", "calor": 3},
}


static func calor_de(clausulas: Array) -> int:
	var total := 0
	for c in clausulas:
		if CLAUSULAS.has(c):
			total += int(CLAUSULAS[c].calor)
	return total


static func nombre(id: String) -> String:
	return Idioma.t(PERSONAJES[id].nombre)


static func descripcion(id: String) -> String:
	return Idioma.t(PERSONAJES[id].desc)


## Con el traje de gala puesto (premio del Contrato de la Casa), el dibujo alternativo.
static func textura(id: String) -> Texture2D:
	if Progreso.lleva_traje(id):
		return load("res://assets/personajes/pj_%s_gala.png" % id)
	return load("res://assets/personajes/pj_%s.png" % id)
