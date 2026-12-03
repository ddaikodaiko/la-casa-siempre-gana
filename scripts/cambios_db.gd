class_name CambiosDB
extends RefCounted
## Qué trae cada versión, para Opciones → QUÉ HAY NUEVO. La primera es la más nueva y la pantalla
## enseña las que caben. Cada línea es un texto de Idioma (la clave en español, traducida como
## todos). Al publicar una versión: una entrada nueva arriba, con lo que nota quien juega, no los
## arreglos por dentro.

const VERSIONES := [
	# La 2.8 es la que viene: al publicarla, subir también version/name y las versiones de Windows
	# en export_presets.cfg.
	{"version": "2.8", "lineas": [
		"NUEVA PANTALLA DE CONTROLES EN OPCIONES.",
		"LAS TECLAS Y LOS BOTONES SE PUEDEN CAMBIAR.",
		"SUBTÍTULOS PARA LOS SONIDOS QUE AVISAN DE ALGO.",
		"MÁS MÚSICA: CADA PISO Y CADA JEFE SUENAN DISTINTO.",
		"NUEVO IDIOMA: RUSO.",
		"SACUDIDA DE PANTALLA SUAVE, PARA JUGAR MÁS TRANQUILO.",
		"LA PRESENTACIÓN DEL JEFE DURA LO MISMO AUNQUE EL JUEGO VAYA A CÁMARA LENTA.",
		"VERSIÓN PARA LINUX.",
	]},
	{"version": "2.7", "lineas": [
		"EL PIXEL ART SE VE NÍTIDO EN MONITORES GRANDES.",
		"ARREGLOS AL CRUZAR PUERTAS Y AL CERRAR EL JUEGO.",
	]},
	{"version": "2.6", "lineas": [
		"LA PRESENTACIÓN DEL JEFE SALE SIEMPRE Y SE SALTA CON CUALQUIER BOTÓN.",
	]},
	{"version": "2.5", "lineas": [
		"CADA JEFE ENTRA CON SU PROPIA PRESENTACIÓN DE CÓMIC.",
	]},
	{"version": "2.4", "lineas": [
		"CADA PERSONAJE TIENE SU PROPIA REGLA.",
		"NUEVO MODO: EL DESFILE DE JEFES.",
		"EL DUEÑO DEL CASINO TIENE UNA HISTORIA QUE CONTAR, Y UN FINAL DISTINTO.",
	]},
	{"version": "2.3", "lineas": [
		"EN PAREJA, CADA UNO CON SUS CARTAS, OBJETOS Y MONEDAS.",
		"TABLA MUNDIAL DE LA MEJOR MANO, Y CUENTAS PARA NO PERDER TU SITIO.",
		"LAS SALAS YA NO SE ETERNIZAN.",
	]},
]
