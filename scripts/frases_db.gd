class_name FrasesDB
extends RefCounted
## Lo que dice el Dueño del casino al acabar la partida, según qué te mató y cómo.
##
## Cada frase lleva sus condiciones en "si" (todas tienen que cumplirse) y una prioridad:
## entre las que valen se prefieren las que aún no has visto y, de esas, las más concretas
## (un jefe pesa más que "has caído en el piso 1", y eso más que una frase de relleno).
## Sin "gano" en las condiciones, la frase es solo para cuando pierdes.
##
## Condiciones: "gano": true, "jefe": id, "enemigo": tipo, "rango": 1 (raro) o 2 (élite),
## "apuestas": true (caíste en la sala de apuestas), "piso_max"/"piso_min": n,
## "racha_min": derrotas seguidas, "modo": "diario", "infinito" o "extremo" (incluye imposible).

const FRASES := {
	# Jefes
	"jefe_pez": {"si": {"jefe": "pez"}, "prio": 5, "texto": "EL PEZ ROJO ERA EL APERITIVO. Y EL QUE HA COMIDO ES ÉL."},
	"jefe_tragaperras": {"si": {"jefe": "tragaperras"}, "prio": 5,
		"texto": "LA MÁQUINA NO TE ODIA. SIMPLEMENTE ESTÁ PROGRAMADA ASÍ."},
	"jefe_ruleta": {"si": {"jefe": "ruleta"}, "prio": 5, "texto": "LA BOLA SIEMPRE CAE DONDE YO QUIERO."},
	"jefe_baccarat": {"si": {"jefe": "baccarat"}, "prio": 5,
		"texto": "LA MOSCA REPARTE MEJOR QUE MEDIA PLANTILLA. SE LO RECUERDO A MENUDO."},
	"jefe_blackjack": {"si": {"jefe": "blackjack"}, "prio": 5,
		"texto": "TÚ TE PASASTE DE 21. LA BANCA NO SE PASA NUNCA."},
	"jefe_dados": {"si": {"jefe": "dados"}, "prio": 5,
		"texto": "LOS DADOS NO TIENEN MEMORIA. YO SÍ, Y PIENSO RECORDAR ESTO."},
	"jefe_revolver": {"si": {"jefe": "revolver"}, "prio": 5,
		"texto": "SEIS RECÁMARAS, Y TÚ SIEMPRE DELANTE DE LA PEOR."},
	"jefe_bingo": {"si": {"jefe": "bingo"}, "prio": 5, "texto": "¡LÍNEA! ¡BINGO! Y TÚ, A LA CALLE."},
	"jefe_trilero": {"si": {"jefe": "trilero"}, "prio": 5,
		"texto": "LA BOLITA NUNCA ESTUVO DEBAJO DE NINGÚN CUBILETE."},
	"jefe_cajero": {"si": {"jefe": "cajero"}, "prio": 5,
		"texto": "LA CAJA REGISTRADORA TE HA COBRADO LA ENTRADA. CON INTERESES."},
	"jefe_coctelero": {"si": {"jefe": "coctelero"}, "prio": 5, "texto": "TU ÚLTIMA COPA DE LA NOCHE. INVITA LA CASA."},
	"jefe_poker": {"si": {"jefe": "poker"}, "prio": 5,
		"texto": "TU CARA DE PÓKER NECESITA PRÁCTICA. TUS PIERNAS, TAMBIÉN."},
	"jefe_dueno": {"si": {"jefe": "dueno"}, "prio": 6,
		"texto": "LLEGAR HASTA MÍ TIENE MÉRITO. SALIR, NINGUNO LO HA CONSEGUIDO."},
	# Rangos y enemigos concretos
	"elite": {"si": {"rango": 2}, "prio": 4, "texto": "ESE ÉLITE COBRA MÁS QUE TÚ. AHORA YA SABES POR QUÉ."},
	"elite_2": {"si": {"rango": 2}, "prio": 4, "texto": "LOS DORADOS SON PERSONAL DE CONFIANZA. NO SE TOCAN."},
	"raro": {"si": {"rango": 1}, "prio": 3, "texto": "UN RARO. QUÉ MALA SUERTE TAN POCO FRECUENTE."},
	"dado_bomba": {"si": {"enemigo": "dado_bomba"}, "prio": 3, "texto": "EL DADO BOMBA SACÓ UN SEIS. PARA ÉL, CLARO."},
	"ratero": {"si": {"enemigo": "ratero"}, "prio": 3, "texto": "UN RATERO TE HA QUITADO LO ÚNICO QUE TE QUEDABA."},
	"maton": {"si": {"enemigo": "maton"}, "prio": 3, "texto": "EL MATÓN SOLO HACÍA SU TRABAJO. Y LO HACE MUY BIEN."},
	"ficha": {"si": {"enemigo": "ficha"}, "prio": 3,
		"texto": "UNA FICHA. TE HA TUMBADO UNA FICHA. LO DEJO POR ESCRITO."},
	"camara": {"si": {"enemigo": "camara"}, "prio": 3,
		"texto": "LA CÁMARA LO HA GRABADO TODO. SALDRÁ EN LA CENA DE EMPRESA."},
	# Sala de apuestas
	"apuestas": {"si": {"apuestas": true}, "prio": 4,
		"texto": "QUIEN JUEGA EN MI SALA DE APUESTAS YA HA PERDIDO. LO DEMÁS ES PAPELEO."},
	"apuestas_2": {"si": {"apuestas": true}, "prio": 4, "texto": "LA EMBOSCADA VENÍA EN LA LETRA PEQUEÑA."},
	# Pisos
	"piso_1": {"si": {"piso_max": 1}, "prio": 2, "texto": "¿YA? SI AÚN NO HABÍAS PEDIDO NI UNA COPA."},
	"piso_1_b": {"si": {"piso_max": 1}, "prio": 2,
		"texto": "EL PRIMER PISO ES EL VESTÍBULO. HAS CAÍDO EN EL VESTÍBULO."},
	"piso_hondo": {"si": {"piso_min": 4}, "prio": 2, "texto": "TAN CERCA DE MI DESPACHO... CASI ME LEVANTO A SALUDAR."},
	"piso_hondo_2": {"si": {"piso_min": 4}, "prio": 2,
		"texto": "HAS BAJADO MUCHO. LA SUBIDA HASTA EL MENÚ SE HACE LARGA."},
	# Rachas de derrotas
	"racha_3": {"si": {"racha_min": 3}, "prio": 3, "texto": "OTRA VEZ TÚ. EMPIEZO A GUARDARTE MESA."},
	"racha_3_b": {"si": {"racha_min": 3}, "prio": 3,
		"texto": "LA CONSTANCIA ES UNA VIRTUD. AQUÍ, ADEMÁS, ES UN NEGOCIO."},
	"racha_6": {"si": {"racha_min": 6}, "prio": 4, "texto": "A ESTAS ALTURAS DEBERÍA PAGARTE YO A TI. NO LO HARÉ."},
	# Modos
	"modo_diario": {"si": {"modo": "diario"}, "prio": 3,
		"texto": "MUCHOS HAN PERDIDO EL RETO DE HOY. TÚ, CON ESTILO PROPIO."},
	"modo_infinito": {"si": {"modo": "infinito"}, "prio": 3,
		"texto": "EN EL MODO INFINITO NO HAY SALIDA. SOLO HAY MÁS PISOS."},
	"modo_extremo": {"si": {"modo": "extremo"}, "prio": 3, "texto": "UN GOLPE Y A CASA. LO PONÍA EN LA PUERTA."},
	# Victorias
	"gano": {"si": {"gano": true}, "prio": 1, "texto": "ENHORABUENA. LA CASA HA TOMADO NOTA DE TU CARA."},
	"gano_2": {"si": {"gano": true}, "prio": 1, "texto": "HAS GANADO. DISFRÚTALO: NO SUELE REPETIRSE."},
	"gano_extremo": {"si": {"gano": true, "modo": "extremo"}, "prio": 3,
		"texto": "SIN UN RASGUÑO DE SOBRA. A PARTIR DE HOY TE VIGILO YO."},
	"gano_diario": {"si": {"gano": true, "modo": "diario"}, "prio": 3,
		"texto": "HOY GANAS TÚ. MAÑANA CAMBIO LAS CERRADURAS."},
	# Para cualquier derrota
	"general_1": {"si": {}, "prio": 0, "texto": "LA CASA SIEMPRE GANA. ESTÁ EN EL NOMBRE."},
	"general_2": {"si": {}, "prio": 0, "texto": "NO TE LO TOMES COMO ALGO PERSONAL. ES ESTADÍSTICA."},
	"general_3": {"si": {}, "prio": 0, "texto": "TU FICHA ESTÁ EN LA MESA. Y AHÍ SE QUEDA."},
	"general_4": {"si": {}, "prio": 0, "texto": "GRACIAS POR JUGAR. LA SALIDA ESTÁ DETRÁS DE LA ENTRADA."},
	"general_5": {"si": {}, "prio": 0, "texto": "LA PRÓXIMA VEZ, ORDENA MEJOR LAS CARTAS."},
	"general_6": {"si": {}, "prio": 0, "texto": "EL GUARDARROPA TE DEVUELVE EL ABRIGO. LA DIGNIDAD, NO."},
}

# ---------------------------------------------------------------- la historia del Dueño
## Lo que dice al empezar cada partida. "si" lleva condiciones, como las frases del final:
## "partidas_max"/"partidas_min", "personaje", "racha_min", "victorias_min", "modo", "coop", "mesa_min", "contrato".
const BIENVENIDAS := {
	"b_primera": {"si": {"partidas_max": 0},
		"texto": "PRIMERA VISITA. DEJA EL ABRIGO Y LAS ESPERANZAS EN EL GUARDARROPA."},
	"b_nuevo_1": {"si": {"partidas_max": 4}, "texto": "TODAVÍA HUELES A CALLE. SE TE PASARÁ."},
	"b_nuevo_2": {"si": {"partidas_max": 4}, "texto": "NO TOQUES NADA. BUENO, TÓCALO. PARA ESO HAS PAGADO."},
	"b_diez": {"si": {"partidas_min": 10}, "texto": "DIEZ NOCHES. LA SILLA YA TIENE TU FORMA."},
	"b_veinte": {"si": {"partidas_min": 20}, "texto": "VEINTE NOCHES. EN COCINA YA SABEN CÓMO TE GUSTA PERDER."},
	"b_cincuenta": {"si": {"partidas_min": 50}, "texto": "CINCUENTA NOCHES. HAY CAMAREROS QUE LLEVAN MENOS."},
	"b_cien": {"si": {"partidas_min": 100}, "texto": "CIEN NOCHES. ESO YA NO ES AFICIÓN: ES MOBILIARIO."},
	"b_tahur": {"si": {"personaje": "tahur"}, "texto": "UN TAHÚR. LAS MANGAS, DONDE YO LAS VEA."},
	"b_tahur_2": {"si": {"personaje": "tahur"}, "texto": "LAS CARTAS TE HAN ECHADO DE MENOS. YO, NO TANTO."},
	"b_borracho": {"si": {"personaje": "borracho"}, "texto": "EL BAR CIERRA A LAS SEIS. TÚ, POR LO VISTO, NUNCA."},
	"b_borracho_2": {"si": {"personaje": "borracho"}, "texto": "TE HE FIADO TANTAS COPAS QUE YA ERES UNA INVERSIÓN."},
	"b_crupier": {"si": {"personaje": "crupier"}, "texto": "TRABAJABAS PARA MÍ. LA CAJA TODAVÍA ECHA CUENTAS."},
	"b_crupier_2": {"si": {"personaje": "crupier"}, "texto": "SABES REPARTIR. HOY APRENDERÁS A RECIBIR."},
	"b_heredera": {"si": {"personaje": "heredera"}, "texto": "SU FORTUNA TIENE MEJOR ASPECTO QUE SU FUTURO, SEÑORITA."},
	"b_heredera_2": {"si": {"personaje": "heredera"}, "texto": "AQUÍ LOS APELLIDOS SE APUESTAN COMO TODO LO DEMÁS."},
	"b_mago": {"si": {"personaje": "mago"}, "texto": "UN ILUSIONISTA. YO TAMBIÉN HAGO DESAPARECER COSAS."},
	"b_mago_2": {"si": {"personaje": "mago"}, "texto": "NADA POR AQUÍ, NADA POR ALLÁ. ASÍ SE SALE DE MI CASA."},
	"b_gorila": {"si": {"personaje": "guarda"}, "texto": "EN LA PUERTA DABAS MIEDO. DENTRO, YA VEREMOS."},
	"b_gorila_2": {"si": {"personaje": "guarda"}, "texto": "NADIE ENTRA SIN PAGAR. TAMPOCO QUIEN COBRABA LA ENTRADA."},
	"b_racha_2": {"si": {"racha_min": 2}, "texto": "DOS MANOS MALAS. LA TERCERA TAMPOCO PROMETE."},
	"b_racha_4": {"si": {"racha_min": 4}, "texto": "SIGUES VOLVIENDO. ES LO QUE MÁS ADMIRO EN UN CLIENTE."},
	"b_racha_7": {"si": {"racha_min": 7}, "texto": "SIETE SEGUIDAS. HE MANDADO BORDAR TU NOMBRE EN EL TAPETE."},
	"b_racha_10": {"si": {"racha_min": 10}, "texto": "YA NO TE COBRO LA ENTRADA. ME DA APURO."},
	"b_gano": {"si": {"victorias_min": 1}, "texto": "YA ME GANASTE UNA VEZ. SIÉNTATE DONDE PUEDA VERTE."},
	"b_gano_3": {"si": {"victorias_min": 3}, "texto": "LA SUERTE SE HA ENCARIÑADO CONTIGO. LE HE BAJADO EL SUELDO."},
	"b_gano_10": {"si": {"victorias_min": 10}, "texto": "DIEZ VECES ME HAS GANADO. Y SIGUES ENTRANDO. PIÉNSALO."},
	"b_extremo": {"si": {"modo": "extremo"}, "texto": "UN SOLO CORAZÓN. QUÉ ROMÁNTICO, Y QUÉ BREVE."},
	"b_extremo_2": {"si": {"modo": "extremo"}, "texto": "SIN TIENDA Y SIN RED. VOY PIDIENDO UNA ESCOBA."},
	"b_diario": {"si": {"modo": "diario"}, "texto": "LA MESA DE HOY ES IGUAL PARA TODOS. EL RESULTADO, NO."},
	"b_diario_2": {"si": {"modo": "diario"}, "texto": "UNA OPORTUNIDAD AL DÍA. A MÍ ME SOBRAN TODAS."},
	"b_coop": {"si": {"coop": true}, "texto": "SOIS DOS. REPARTIR LAS GANANCIAS SERÁ FÁCIL: NO HABRÁ."},
	"b_coop_2": {"si": {"coop": true}, "texto": "UNO JUEGA Y EL OTRO PAGA. YA DESCUBRIRÉIS QUIÉN ES QUIÉN."},
	"b_coop_3": {"si": {"coop": true}, "texto": "LA AMISTAD ES UNA COSA PRECIOSA. AQUÍ LA ACEPTAMOS COMO AVAL."},
	"b_mesa": {"si": {"mesa_min": 2}, "texto": "MESA DIFÍCIL. ALGUIEN TE HA DICHO QUE SABÍAS JUGAR."},
	"b_mesa_oro": {"si": {"mesa_min": 4}, "texto": "MESA DE ORO. AQUÍ HASTA LA CENIZA SE COBRA AL PESO."},
	"b_contrato": {"si": {"contrato": true}, "texto": "HAS FIRMADO SIN LEER. EL TIPO DE CLIENTE QUE ME GUSTA."},
	"b_1": {"si": {}, "texto": "BUENAS NOCHES. LA CASA PAGA LA LUZ. TÚ, TODO LO DEMÁS."},
	"b_2": {"si": {}, "texto": "LA ORQUESTA TOCA MÁS FUERTE CUANDO ALGUIEN PIERDE. YA LA OIRÁS."},
	"b_3": {"si": {}, "texto": "FUERA LLUEVE. AQUÍ SIEMPRE HACE BUEN TIEMPO PARA PERDER."},
	"b_4": {"si": {}, "texto": "LAS REGLAS SON SENCILLAS. LAS EXCEPCIONES SON MÍAS."},
	"b_5": {"si": {}, "texto": "CADA CARTA TIENE UN PRECIO. ALGUNAS HASTA LO LLEVAN ESCRITO."},
	"b_6": {"si": {}, "texto": "HE VISTO ENTRAR MUCHAS CARAS COMO ESA. SALIR, NINGUNA."},
	"b_7": {"si": {}, "texto": "EL RELOJ DEL SALÓN ESTÁ PARADO. NADIE SE HA QUEJADO."},
	"b_8": {"si": {}, "texto": "LA SUERTE ES UNA EMPLEADA. COBRA POR HORAS."},
	"b_9": {"si": {}, "texto": "HAY HUMO, HAY MÚSICA Y UN ASIENTO LIBRE. QUÉ CASUALIDAD."},
	"b_10": {"si": {}, "texto": "POR LA SALIDA NO TE PREOCUPES. NADIE LA USA."},
	"b_11": {"si": {}, "texto": "LA BARAJA ESTÁ COMPLETA. MI CONCIENCIA, MENOS."},
	"b_12": {"si": {}, "texto": "HOY LA CASA SE SIENTE GENEROSA. NO LO CONFUNDAS CON BUENA."},
}

## Tres comentarios por jefe, al caer.
const TRAS_JEFE := {
	"pez": ["EL PEZ ROJO LLEVABA AQUÍ MÁS QUE LA PECERA. LO SIENTO POR EL AGUA.",
		"HAS GANADO A UN PEZ. QUE CONSTE EN ACTA, POR HUMILLANTE QUE SEA.", "COCINA PREGUNTA SI LO QUIERES CON LIMÓN."],
	"tragaperras": ["LA TRAGAPERRAS HA PAGADO. LLAMARÉ AL TÉCNICO.",
		"TRES FRUTAS IGUALES. PARA MÍ SIEMPRE FUE UN MAL POSTRE.",
		"ERA MI EMPLEADA MÁS HONRADA. SOLO ROBABA A LA VISTA."],
	"ruleta": ["LA BOLA HA CAÍDO DONDE NO DEBÍA. ALGUIEN LO PAGARÁ. TÚ, POR EJEMPLO.",
		"ROJO, NEGRO... Y TÚ, EN MEDIO, TODAVÍA DE PIE. QUÉ DESCORTÉS.",
		"ESA RUEDA GIRABA DESDE ANTES DE QUE YO LLEGARA. AHORA HAY SILENCIO."],
	"baccarat": ["LA MOSCA CRUPIER HA REPARTIDO SU ÚLTIMA MANO. CON LAS SEIS.",
		"DABA ASCO MIRARLA, PERO NUNCA LLEGÓ TARDE.", "UN MATAMOSCAS HABRÍA SALIDO MÁS BARATO. A LOS DOS."],
	"blackjack": ["EL REY SE PASÓ DE 21. LE PASA A LOS MEJORES: A MÍ, NUNCA.",
		"UN REY MENOS. NADIE LLEVARÁ LUTO, PERO ALGUIEN SE QUEDARÁ LA CORONA.",
		"PIDIÓ CARTA CUANDO TENÍA QUE PLANTARSE. LECCIÓN GRATIS."],
	"dados": ["LOS DADOS HAN SACADO UN UNO. CADA UNO, EL SUYO.", "ESTABAN LOCOS. ERA SU ÚNICA VIRTUD.",
		"NO HUBO AZAR. SOLO TÚ, Y UNA MALA EDUCACIÓN ADMIRABLE."],
	"revolver": ["EL REVÓLVER SE HA QUEDADO SIN BALAS. Y SIN EMPLEO.",
		"SEIS OPORTUNIDADES TUVO. HAY QUIEN ENTRA CON MENOS.",
		"LIMPIA LA SALA CON CUIDADO. AÚN HUELE A PÓLVORA Y A SOBERBIA."],
	"bingo": ["LA BINGO SE HA QUEDADO SIN NÚMEROS QUE CANTAR.", "EL VIEJO PÚBLICO YA NO GRITARÁ. ERAN BUENOS CLIENTES.",
		"ALGUIEN HA CANTADO LÍNEA. NO ME MIRES A MÍ."],
	"trilero": ["EL TRILERO MAYOR HA PERDIDO SU PROPIA BOLITA.",
		"TRES CUBILETES Y NINGUNO DONDE ESCONDERSE. QUÉ IRONÍA.", "ME DEBÍA DINERO. AHORA SE LO DEBE A TU CONCIENCIA."],
	"cajero": ["LA CAJA REGISTRADORA HA CERRADO EL TURNO. SIN CUADRAR.",
		"CADA MONEDA QUE LE HAS QUITADO LLEVABA MI NOMBRE. DEVUÉLVELAS ANTES DE IRTE.",
		"ERA UNA MÁQUINA HONESTA: ROBABA A CUENTA DE OTROS."],
	"coctelero": ["EL COCTELERO SIRVIÓ SU ÚLTIMA COPA. LA TUYA, POR LO VISTO.",
		"LE PONÍA DEMASIADO LIMÓN. NUNCA SE LO DIJE. AHORA YA ES TARDE.",
		"TOMA NOTA DE LA RECETA: UNA PARTE DE SUERTE, DOS DE INSOLENCIA."],
	"poker": ["EL JUGADOR DE PÓKER NO PUDO DISIMULARLO. A TODOS NOS TRAICIONA ALGO.",
		"TENÍA UNA BUENA MANO. TÚ, UNA MEJOR MANERA DE MOLESTAR.",
		"SE ACABÓ EL FAROL. EL RESTO ES SILENCIO Y FICHAS EN EL SUELO."],
	"dueno": ["ASÍ QUE ESTO ES PERDER. NO ME LO IMAGINABA TAN SILENCIOSO.", "CUIDA LA CASA. TE VA A SOBRAR TIEMPO.",
		"LA LLAVE PESA MÁS DE LO QUE PARECE. YA LO NOTARÁS."],
}

## Las tres pistas: el número de partidas jugadas a partir de las que se oye cada una.
const PISTAS := {
	5: ["YA QUE VUELVES TANTO, TE CUENTO ALGO. YO TAMBIÉN ENTRÉ POR ESA PUERTA.",
		"NO CON ESTE TRAJE. CON UN ABRIGO PRESTADO Y TRES FICHAS QUE NO ERAN MÍAS.",
		"DETRÁS DE LA BARRA HABÍA OTRO DUEÑO. TAMBIÉN SONREÍA SIN MOVER LOS OJOS.",
		"ESA NOCHE PERDÍ. COMO TÚ. ME DIJE QUE ERA LA ÚLTIMA."],
	10: ["¿QUIÉN CONSTRUYÓ ESTO? NADIE QUE YO CONOZCA. LO ENCONTRÉ ASÍ, COMO EL ANTERIOR.",
		"LOS LIBROS DE CUENTAS EMPIEZAN EN LA PÁGINA CUARENTA. LAS DEMÁS LAS ARRANCÓ ALGUIEN.",
		"LAS FIRMAS CAMBIAN CADA POCOS AÑOS. LA LETRA, CASI NADA.",
		"HAY UN DETALLE QUE NO ENSEÑO: LA PUERTA PRINCIPAL SE CIERRA POR DENTRO."],
	20: ["AQUEL DUEÑO DEL QUE TE HABLÉ NO PERDIÓ LA CASA. SE DEJÓ GANAR.",
		"AQUELLA NOCHE ME REPARTIÓ CUATRO ASES. LE VI LA CARA: ESTABA CANSADO.",
		"AL LEVANTAR YO LAS CARTAS, SE PUSO EL ABRIGO Y DEJÓ LA LLAVE EN EL TAPETE.",
		"NO ME FELICITÓ. ME DIO EL PÉSAME. TARDÉ AÑOS EN ENTENDERLO."],
}

## Al ganar con las tres pistas oídas.
const FINAL := ["LA PARTIDA HA TERMINADO. LA TUYA, QUIERO DECIR. LA MÍA ACABA AHORA.",
		"TRES NOCHES TE LO CONTÉ Y TRES NOCHES ME HICISTE CASO A MEDIAS.",
		"YO FUI EL QUE ENTRÓ. ANTES HUBO OTRO, Y ANTES DE ESE, OTRO MÁS.",
		"LA CASA NO SE PIERDE. SE HEREDA. Y SIEMPRE LA HEREDA QUIEN GANA.",
		"POR ESO NINGÚN DUEÑO HA PERDIDO NUNCA. LA CASA SE QUEDA AL GANADOR.",
		"EL TRAJE TE QUEDARÁ BIEN. TODOS CRECEN UN POCO.", "LA LLAVE ESTÁ EN EL TAPETE. YO ME PONGO EL ABRIGO.",
		"FUERA LLUEVE, COMO CUANDO LLEGUÉ. HACÍA TANTO QUE NO ME MOJABA.",
		"UN CONSEJO DE COLEGA: NO DEJES QUE JUEGUEN DESPUÉS DE LAS TRES. A ESA HORA DAN PENA.",
		"BUENAS NOCHES. AHORA LA CASA ERES TÚ."]


## Lo que sabe el Dueño de la partida que acaba de terminar.
static func contexto_actual(gano: bool) -> Dictionary:
	var modo := "normal"
	if Juego.diario:
		modo = "diario"
	elif Juego.desfile:
		modo = "desfile"
	elif Juego.infinito:
		modo = "infinito"
	elif Juego.extremo:
		modo = "extremo"
	return {"gano": gano, "causa": Juego.ultima_causa, "piso": Juego.piso, "modo": modo,
		"racha": int(Progreso.contadores.get("derrotas_seguidas", 0))}


static func cumple(id: String, ctx: Dictionary) -> bool:
	var si: Dictionary = FRASES[id].si
	if bool(si.get("gano", false)) != bool(ctx.get("gano", false)):
		return false
	var causa: Dictionary = ctx.get("causa", {})
	for clave in si:
		match String(clave):
			"jefe":
				if causa.get("tipo", "") != "jefe" or causa.get("id", "") != si.jefe:
					return false
			"enemigo":
				if causa.get("tipo", "") != "enemigo" or causa.get("id", "") != si.enemigo:
					return false
			"rango":
				if causa.get("tipo", "") != "enemigo" or int(causa.get("rango", 0)) != int(si.rango):
					return false
			"apuestas":
				if not causa.get("apuestas", false):
					return false
			"piso_max":
				if int(ctx.get("piso", 1)) > int(si.piso_max) or ctx.get("modo", "") == "infinito":
					return false
			"piso_min":
				if int(ctx.get("piso", 1)) < int(si.piso_min) or ctx.get("modo", "") == "infinito":
					return false
			"racha_min":
				if int(ctx.get("racha", 0)) < int(si.racha_min):
					return false
			"modo":
				if ctx.get("modo", "") != si.modo:
					return false
	return true


## El id de la frase que toca (o "" si ninguna vale): primero las no vistas y, de esas,
## las de más prioridad; entre las empatadas, al azar.
static func elegir(ctx: Dictionary, vistas: Array, rng: RandomNumberGenerator) -> String:
	var validas: Array = FRASES.keys().filter(func(id): return cumple(id, ctx))
	if validas.is_empty():
		return ""
	var nuevas: Array = validas.filter(func(id): return not vistas.has(id))
	var bolsa: Array = nuevas if not nuevas.is_empty() else validas
	var mejor := -1
	for id in bolsa:
		mejor = maxi(mejor, int(FRASES[id].prio))
	var top: Array = bolsa.filter(func(id): return int(FRASES[id].prio) == mejor)
	return top[rng.randi() % top.size()]


static func texto(id: String) -> String:
	return Idioma.t(FRASES[id].texto) if FRASES.has(id) else ""


## Todas las frases de la historia, por id: "b_*" (bienvenida), "j_<jefe>_<n>", "p_<partidas>_<n>" y "f_<n>".
static func texto_historia(id: String) -> String:
	var partes := id.split("_")
	if id.begins_with("b_"):
		return Idioma.t(BIENVENIDAS[id].texto) if BIENVENIDAS.has(id) else ""
	if partes.size() == 3 and partes[0] == "j" and TRAS_JEFE.has(partes[1]):
		var k := int(partes[2])
		return Idioma.t(TRAS_JEFE[partes[1]][k]) if k >= 0 and k < TRAS_JEFE[partes[1]].size() else ""
	if partes.size() == 3 and partes[0] == "p" and PISTAS.has(int(partes[1])):
		var k := int(partes[2])
		return Idioma.t(PISTAS[int(partes[1])][k]) if k >= 0 and k < PISTAS[int(partes[1])].size() else ""
	if partes.size() == 2 and partes[0] == "f":
		var k := int(partes[1])
		return Idioma.t(FINAL[k]) if k >= 0 and k < FINAL.size() else ""
	return ""


static func ids_pista(n: int) -> Array:
	return range(PISTAS[n].size()).map(func(k): return "p_%d_%d" % [n, k])


static func ids_final() -> Array:
	return range(FINAL.size()).map(func(k): return "f_%d" % k)


## La pista que toca al empezar una partida: la primera que aún no se ha oído y cuya cifra de
## partidas ya se ha alcanzado. O 0, si no toca ninguna.
static func pista_pendiente(partidas: int, vistas: Array) -> int:
	var cifras: Array = PISTAS.keys()
	cifras.sort()
	for n in cifras:
		if partidas >= int(n) and not vistas.has(int(n)):
			return int(n)
	return 0


static func pistas_completas(vistas: Array) -> bool:
	return PISTAS.keys().all(func(n): return vistas.has(int(n)))


static func cumple_bienvenida(id: String, ctx: Dictionary) -> bool:
	var si: Dictionary = BIENVENIDAS[id].si
	for clave in si:
		match String(clave):
			"partidas_max":
				if int(ctx.get("partidas", 0)) > int(si.partidas_max):
					return false
			"partidas_min":
				if int(ctx.get("partidas", 0)) < int(si.partidas_min):
					return false
			"personaje":
				if ctx.get("personaje", "") != si.personaje:
					return false
			"racha_min":
				if int(ctx.get("racha", 0)) < int(si.racha_min):
					return false
			"victorias_min":
				if int(ctx.get("victorias", 0)) < int(si.victorias_min):
					return false
			"mesa_min":
				if int(ctx.get("mesa", 0)) < int(si.mesa_min):
					return false
			"modo":
				if ctx.get("modo", "") != si.modo:
					return false
			"coop":
				if not bool(ctx.get("coop", false)):
					return false
			"contrato":
				if not bool(ctx.get("contrato", false)):
					return false
	return true


## La bienvenida: primero las no vistas; entre ellas, las de más condiciones (las más concretas).
static func elegir_bienvenida(ctx: Dictionary, vistas: Array, rng: RandomNumberGenerator) -> String:
	var validas: Array = BIENVENIDAS.keys().filter(func(id): return cumple_bienvenida(id, ctx))
	if validas.is_empty():
		return ""
	var nuevas: Array = validas.filter(func(id): return not vistas.has(id))
	var bolsa: Array = nuevas if not nuevas.is_empty() else validas
	var mas := 0
	for id in bolsa:
		mas = maxi(mas, BIENVENIDAS[id].si.size())
	# Las concretas salen más, pero no siempre: las de relleno también tienen su sitio.
	var top: Array = bolsa.filter(func(id): return BIENVENIDAS[id].si.size() == mas)
	if mas > 0 and rng.randf() < 0.35:
		var sueltas: Array = bolsa.filter(func(id): return BIENVENIDAS[id].si.is_empty())
		if not sueltas.is_empty():
			top = sueltas
	return top[rng.randi() % top.size()]


## El comentario al caer un jefe, sin repetir los últimos vistos.
static func elegir_tras_jefe(jefe: String, vistas: Array, rng: RandomNumberGenerator) -> String:
	if not TRAS_JEFE.has(jefe):
		return ""
	var n: int = TRAS_JEFE[jefe].size()
	var nuevas: Array = range(n).filter(func(k): return not vistas.has("j_%s_%d" % [jefe, k]))
	var bolsa: Array = nuevas if not nuevas.is_empty() else range(n)
	return "j_%s_%d" % [jefe, int(bolsa[rng.randi() % bolsa.size()])]


static func contexto_bienvenida() -> Dictionary:
	var modo := "diario" if Juego.diario else "desfile" if Juego.desfile else "extremo" if Juego.extremo else "normal"
	return {"partidas": Progreso.partidas, "personaje": Juego.personaje, "victorias": Progreso.victorias,
		"racha": int(Progreso.contadores.get("derrotas_seguidas", 0)), "modo": modo, "coop": Juego.coop,
		"mesa": Juego.mesa, "contrato": not Juego.contrato.is_empty()}
