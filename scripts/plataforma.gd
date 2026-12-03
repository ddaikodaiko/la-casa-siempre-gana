class_name Plataforma
extends Node
## Steam, cuando el juego se lanza desde Steam con GodotSteam instalado: los logros, la pausa al
## abrir la superposición (Mayús+Tab, o el botón de Steam en la Deck) y, en la Steam Deck, el
## teclado en pantalla al escribir en un campo de texto. Sin GodotSteam (itch.io, la web, Android,
## las pruebas) no hay singleton "Steam" y este nodo no hace nada.
##
## Cada logro de Steam se llama como el del juego en mayúsculas (pez_volador -> PEZ_VOLADOR): así
## se dan de alta en Steamworks (docs/steam.md). Al arrancar se le mandan a Steam todos los que ya
## están en el progreso: los de antes de tener Steam, o los de una partida sin conexión, llegan igual.
## Steam ignora los que ya tiene.

## La superposición de Steam se abre o se cierra.
signal superposicion(activa: bool)

## Los teclados de Steam (EFloatingGamepadTextInputMode): una línea, correo.
const TECLADO_LINEA := 0
const TECLADO_CORREO := 2

## Los logros que ya se le han mandado a Steam en esta sesión.
var mandados: Array = []
var _steam: Object = null
var _deck := false


## steam: el objeto de GodotSteam. Por defecto, el singleton si existe; las pruebas pasan uno falso.
func _init(steam: Object = null) -> void:
	if steam == null and Engine.has_singleton("Steam"):
		steam = Engine.get_singleton("Steam")
	if steam == null:
		return
	# Sin argumentos: el App ID sale de Steam (o de steam_appid.txt al desarrollar). Así vale para
	# las dos firmas que ha tenido steamInitEx en GodotSteam 4.
	var r: Variant = steam.call("steamInitEx")
	if not (r is Dictionary) or int((r as Dictionary).get("status", -1)) != 0:
		push_warning("Steam no ha arrancado (%s): el juego sigue sin logros de Steam." % [r])
		return
	_steam = steam


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _steam == null:
		set_process(false)
		return
	Juego.logro_obtenido.connect(_al_conseguir)
	if _steam.has_signal("overlay_toggled"):
		_steam.connect("overlay_toggled", _al_cambiar_superposicion)
	for id in Progreso.logros:
		_mandar(String(id))
	_steam.call("storeStats")
	# En la Deck no hay teclado: al entrar en un campo de texto, Steam saca el suyo encima.
	_deck = _steam.has_method("isSteamRunningOnSteamDeck") and bool(_steam.call("isSteamRunningOnSteamDeck"))
	if _deck:
		get_viewport().gui_focus_changed.connect(_al_cambiar_foco)


func activa() -> bool:
	return _steam != null


## Steam solo avisa de sus cosas (la superposición, que se han guardado los logros) si se le
## atiende cada fotograma.
func _process(_delta: float) -> void:
	_steam.call("run_callbacks")


static func nombre_api(id: String) -> String:
	return id.to_upper()


func _al_conseguir(id: String) -> void:
	if _mandar(id):
		_steam.call("storeStats")


func _mandar(id: String) -> bool:
	if not LogrosDB.LOGROS.has(id) or mandados.has(id):
		return false
	_steam.call("setAchievement", nombre_api(id))
	mandados.append(id)
	return true


## GodotSteam lo emite con (activa, abierta_por_el_jugador, app_id); versiones viejas, solo con activa.
func _al_cambiar_superposicion(activa_ahora: bool, _por_el_jugador := true, _app := 0) -> void:
	superposicion.emit(activa_ahora)


func _al_cambiar_foco(control: Control) -> void:
	var campo := control as LineEdit
	if campo == null or not _steam.has_method("showFloatingGamepadTextInput"):
		return
	# Steam lo pone donde no tape el campo: le dice dónde está, en píxeles de la ventana.
	var rect: Rect2 = (campo.get_viewport().get_final_transform() * campo.get_global_transform_with_canvas()
			* Rect2(Vector2.ZERO, campo.size))
	var modo := TECLADO_CORREO if campo.virtual_keyboard_type == LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS else TECLADO_LINEA
	_steam.call("showFloatingGamepadTextInput", modo, int(rect.position.x), int(rect.position.y),
			int(rect.size.x), int(rect.size.y))

