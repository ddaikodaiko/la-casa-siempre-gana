class_name Online
extends Node
## La tabla mundial del reto diario. Lo crea main.gd por código (no es un autoload).
##
## Habla con un proyecto de Supabase (ver servidor/README.md) por su API REST: cada cosa
## es una llamada a una función SQL (POST /rest/v1/rpc/<función>). Si no hay online.cfg,
## o le falta la URL o la clave anónima, todo esto queda apagado: no se ve nada y no se hace
## ni una petición. Nunca bloquea el juego: todo va por señales y con tiempo máximo.
##
## La cuenta es anónima, una por dispositivo: un identificador al azar guardado en user://
## y un token que da el servidor. Encima, un nombre público que elige el jugador.
##
## Opcionalmente, esa cuenta se vincula a un login de Supabase Auth (correo y contraseña, o
## Google / Discord / GitHub...): así las puntuaciones sobreviven a reinstalar y se recuperan en
## otro dispositivo. La contraseña NUNCA se guarda: solo viaja a Supabase al entrar; en user://
## queda el refresh token. Ver servidor/README.md ("Cuentas con login").

signal tabla_lista(datos: Dictionary)  # datos.tipo: "dia" o "historico"
signal tabla_fallida(tipo: String, motivo: String)  # motivo: "sin_conexion" o "servidor"
signal nombre_resultado(ok: bool, error: String)
signal envio_terminado(ok: bool, error: String)
signal sesion_cambiada  # se ha entrado, salido o vinculado
## Resultado de un intento de login. error: "" (bien), "vinculada" o "recuperada" (bien) o un
## código: "correo_invalido", "clave_corta", "credenciales", "ya_existe", "confirmar_correo"...
signal auth_resultado(ok: bool, error: String)
signal auth_esperando(url: String)  # se ha abierto el navegador (escritorio): por si hay que copiar el enlace

## Se mira primero el de user:// (cómodo para probar) y luego el que va dentro del juego.
const RUTAS_CONFIG := ["user://online.cfg", "res://online.cfg"]
const RUTA_CUENTA := "user://cuenta.cfg"
## Súbela con cada versión que cambie el reto: el servidor solo acepta las que tenga activas.
const VERSION := "2.4"
const TIEMPO_MAXIMO := 8.0  # segundos por petición
const REINTENTO := 60.0  # cada cuánto se reintenta la cola de envíos pendientes
const LIMITE_TABLA := 50
const NOMBRE_MIN := 3
const NOMBRE_MAX := 16
const CLAVE_MIN := 8  # de la contraseña del login (Supabase pide 6 por defecto)
const CLAVE_MAX := 72  # bcrypt corta ahí
## Proveedores OAuth que se ofrecen si online.cfg no dice otra cosa (clave "proveedores").
const PROVEEDORES_BASE := ["google", "discord", "github"]
## En escritorio, el navegador vuelve a http://127.0.0.1:<puerto>/auth (un servidor mínimo que
## abre el propio juego unos segundos). Hay que dejar estas URL en Supabase (README).
const PUERTOS_OAUTH := [53682, 53683, 53684]
const ESPERA_OAUTH := 180.0  # segundos esperando a que acabes en el navegador
## Filtro básico de insultos (ES/EN). Se compara con el nombre en minúsculas, sin acentos,
## sin guiones y deshaciendo el "leet" (0→o, 1→i...). El servidor tiene la misma lista.
const PALABRAS_FEAS := ["puta", "puto", "mierda", "cabron", "gilipollas", "maricon", "marica", "polla",
	"zorra", "joder", "follar", "subnormal", "retrasado", "pendejo", "culero", "verga", "chinga", "nazi",
	"hitler", "fuck", "shit", "bitch", "cunt", "nigger", "nigga", "faggot", "whore", "slut", "asshole",
	"retard", "rape", "penis", "admin"]

## Las rutas con las que nace cada Online. Las pruebas las cambian antes de crear el juego para no
## depender de que quien las lanza tenga un online.cfg de verdad.
static var rutas_al_crear: Array = RUTAS_CONFIG

var activo := false
var url := ""
var clave := ""
var secreto := ""
var rutas_config: Array = rutas_al_crear
var ruta_cuenta := RUTA_CUENTA
## Cuántas peticiones se han lanzado (lo miran las pruebas: apagado tiene que ser 0).
var peticiones_hechas := 0
var ultimo_error := ""

var dispositivo := ""
var token := ""
var jugador_id := ""
var nombre := ""
## Login (Supabase Auth). Sin sesión, refresh_token está vacío.
var proveedores: Array = PROVEEDORES_BASE.duplicate()
var login_correo := true
var refresh_token := ""
var access_token := ""
var access_expira := 0  # segundos Unix
var auth_correo := ""
var auth_proveedor := ""  # "email", "google", "discord"...
var url_oauth := ""  # el enlace abierto en el navegador (escritorio)
## Lo que no llegó a verse (p. ej. un error al volver del proveedor en la versión web).
var auth_error_pendiente := ""
## Cómo se abre el navegador: las pruebas lo cambian para no abrir uno de verdad.
var abrir_url: Callable = func(destino: String) -> void: OS.shell_open(destino)
var _vinculada := false  # la cuenta de este dispositivo ya está vinculada al usuario
var _refrescando := false
var _al_refrescar: Array = []
var _oauth_server: TCPServer
var _oauth_conexiones: Array = []
var _oauth_verificador := ""
var _oauth_proveedor := ""
var _oauth_restante := 0.0
var _pendientes: Array = []
var _registrando := false
var _al_registrar: Array = []  # lo que espera a tener cuenta
## La vinculación con el login está en vuelo: puede cambiar el token, así que nada que lo lleve
## (el nombre, las puntuaciones) sale hasta que acabe.
var _vinculando := false
var _tras_vincular: Array = []
var _enviando := false
var _reintento_t := 0.0


func _ready() -> void:
	# El menú pausa el árbol: aun así las peticiones tienen que avanzar.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cargar_config()
	if activo:
		_cargar_cuenta()
		_leer_regreso_web()
		_asegurar_vinculo()
		_procesar_cola()


func _process(delta: float) -> void:
	if _oauth_server != null:
		_sondear_oauth(delta)
	if not activo or _pendientes.is_empty() or _enviando:
		return
	_reintento_t -= delta
	if _reintento_t <= 0.0:
		_procesar_cola()


# ---------------------------------------------------------------- configuración
func _cargar_config() -> void:
	for ruta in rutas_config:
		if not FileAccess.file_exists(ruta):
			continue
		var cfg := ConfigFile.new()
		if cfg.load(ruta) != OK:
			continue
		configurar(String(cfg.get_value("online", "url", "")), String(cfg.get_value("online", "clave_anonima", "")),
				String(cfg.get_value("online", "secreto", "")))
		configurar_login(String(cfg.get_value("online", "proveedores", ",".join(PROVEEDORES_BASE))),
				bool(cfg.get_value("online", "login_correo", true)))
		return
	activo = false


## Qué logins se ofrecen: los proveedores OAuth (nombres de Supabase separados por comas, "" para
## ninguno) y si hay correo y contraseña. Solo letras minúsculas y guiones bajos, sin repetir.
func configurar_login(lista: String, con_correo := true) -> void:
	proveedores = parsear_proveedores(lista)
	login_correo = con_correo


static func parsear_proveedores(lista: String) -> Array:
	var salida: Array = []
	var regex := RegEx.create_from_string("^[a-z_]{2,24}$")
	for trozo in lista.split(","):
		var p := trozo.strip_edges().to_lower()
		if regex.search(p) != null and not salida.has(p):
			salida.append(p)
	return salida


## ¿Se puede ofrecer algún login? (la pantalla de cuenta solo existe si sí)
func login_disponible() -> bool:
	return activo and (login_correo or not proveedores.is_empty())


## La URL del proyecto (https://xxxx.supabase.co), su clave anónima (pública) y el secreto
## con el que se firman los envíos. Sin URL o sin clave, todo apagado.
func configurar(nueva_url: String, nueva_clave: String, nuevo_secreto := "") -> void:
	url = nueva_url.strip_edges().trim_suffix("/")
	clave = nueva_clave.strip_edges()
	secreto = nuevo_secreto.strip_edges()
	activo = url != "" and clave != ""
	if activo and is_inside_tree():
		_cargar_cuenta()


# ---------------------------------------------------------------- cuenta
func _cargar_cuenta() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ruta_cuenta) == OK:
		dispositivo = String(cfg.get_value("cuenta", "dispositivo", ""))
		token = String(cfg.get_value("cuenta", "token", ""))
		jugador_id = String(cfg.get_value("cuenta", "jugador", ""))
		nombre = String(cfg.get_value("cuenta", "nombre", ""))
		_pendientes = cfg.get_value("cola", "pendientes", [])
		# Solo el refresh token (nunca la contraseña). El access token vive en memoria.
		refresh_token = String(cfg.get_value("auth", "refresh_token", ""))
		auth_correo = String(cfg.get_value("auth", "correo", ""))
		auth_proveedor = String(cfg.get_value("auth", "proveedor", ""))
		_vinculada = bool(cfg.get_value("auth", "vinculada", false))
	if dispositivo == "":
		dispositivo = Crypto.new().generate_random_bytes(16).hex_encode()
		_guardar_cuenta()


func _guardar_cuenta() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("cuenta", "dispositivo", dispositivo)
	cfg.set_value("cuenta", "token", token)
	cfg.set_value("cuenta", "jugador", jugador_id)
	cfg.set_value("cuenta", "nombre", nombre)
	cfg.set_value("cola", "pendientes", _pendientes)
	if refresh_token != "":
		cfg.set_value("auth", "refresh_token", refresh_token)
		cfg.set_value("auth", "correo", auth_correo)
		cfg.set_value("auth", "proveedor", auth_proveedor)
		cfg.set_value("auth", "vinculada", _vinculada)
	cfg.save(ruta_cuenta)


func necesita_nombre() -> bool:
	return activo and nombre == ""


func pendientes() -> int:
	return _pendientes.size()


## Pide cuenta al servidor si aún no hay token, y luego llama a `siguiente(ok)`.
func _con_cuenta(siguiente: Callable) -> void:
	if _vinculando:
		_tras_vincular.append(siguiente)
		return
	if token != "":
		siguiente.call(true)
		return
	_al_registrar.append(siguiente)
	if _registrando:
		return
	_registrando = true
	if refresh_token != "":
		# Hay un login pero se ha perdido el token de este dispositivo (otro dispositivo lo ha
		# cambiado, o se ha reinstalado): se recupera la cuenta con el login, no se crea otra.
		_con_acceso(func(ok: bool) -> void:
			if ok:
				_vincular(func(vinculado: bool) -> void: _terminar_registro(vinculado and token != ""))
			else:
				_registrar_anonimo())
		return
	_registrar_anonimo()


func _registrar_anonimo() -> void:
	_llamar("registrar", {"p_dispositivo": dispositivo}, _al_registrarse)


func _al_registrarse(red: bool, datos: Dictionary) -> void:
	var ok: bool = red and datos.get("ok", false)
	if ok:
		token = String(datos.get("token", ""))
		jugador_id = String(datos.get("jugador", ""))
		var del_servidor = datos.get("nombre", null)
		if del_servidor is String and del_servidor != "":
			nombre = del_servidor
		_guardar_cuenta()
	_terminar_registro(ok and token != "")


func _terminar_registro(ok: bool) -> void:
	_registrando = false
	var esperando := _al_registrar
	_al_registrar = []
	for siguiente in esperando:
		siguiente.call(ok)


# ---------------------------------------------------------------- nombre
## "" si vale; si no, por qué no: "nombre_corto", "nombre_largo", "nombre_invalido" o "nombre_feo".
static func revisar_nombre(texto: String) -> String:
	var n := limpiar_nombre(texto)
	if n.length() < NOMBRE_MIN:
		return "nombre_corto"
	if n.length() > NOMBRE_MAX:
		return "nombre_largo"
	var regex := RegEx.create_from_string("^[A-Z0-9Ñ-]+$")
	if regex.search(n) == null:
		return "nombre_invalido"
	var plano := _normalizar(n)
	for palabra in PALABRAS_FEAS:
		if plano.contains(palabra):
			return "nombre_feo"
	return ""


## Mayúsculas, sin tildes y los espacios como guiones: así se guarda y se enseña
## (la fuente del juego no tiene guion bajo).
static func limpiar_nombre(texto: String) -> String:
	var n := texto.strip_edges().to_upper()
	for par in [["Á", "A"], ["É", "E"], ["Í", "I"], ["Ó", "O"], ["Ú", "U"], ["Ü", "U"], [" ", "-"]]:
		n = n.replace(par[0], par[1])
	return n


static func _normalizar(n: String) -> String:
	var t := n.to_lower()
	for par in [["ñ", "n"], ["0", "o"], ["1", "i"], ["3", "e"], ["4", "a"], ["5", "s"], ["7", "t"], ["8", "b"],
			["-", ""]]:
		t = t.replace(par[0], par[1])
	return t


func elegir_nombre(texto: String) -> void:
	var error := revisar_nombre(texto)
	if not activo:
		error = "apagado"
	if error != "":
		nombre_resultado.emit(false, error)
		return
	var limpio := limpiar_nombre(texto)
	_con_cuenta(func(ok: bool) -> void:
		if not ok:
			nombre_resultado.emit(false, "sin_conexion")
			return
		_llamar("poner_nombre", {"p_token": token, "p_nombre": limpio}, _al_poner_nombre))


func _al_poner_nombre(red: bool, datos: Dictionary) -> void:
	if not red:
		nombre_resultado.emit(false, "sin_conexion")
		return
	if not datos.get("ok", false):
		nombre_resultado.emit(false, String(datos.get("error", "servidor")))
		return
	nombre = String(datos.get("nombre", ""))
	_guardar_cuenta()
	nombre_resultado.emit(true, "")
	_procesar_cola()


# ---------------------------------------------------------------- envío de puntuaciones
## Al terminar el intento puntuable del reto. Va a la cola y se envía en cuanto se pueda.
func enviar_reto(resumen: Dictionary) -> void:
	if not activo:
		return
	var envio := resumen.duplicate()
	envio["version"] = VERSION
	_pendientes.append(envio)
	_guardar_cuenta()
	_procesar_cola()


## El texto que se firma. El servidor monta exactamente el mismo (servidor/esquema.sql).
static func texto_firma(tok: String, e: Dictionary) -> String:
	return "%s|%s|%s|%d|%d|%d|%d|%d|%d|%d|%d|%s|%d" % [tok, String(e.fecha), String(e.modo), int(e.puntos), int(e.piso),
		int(e.pisos), 1 if e.gano else 0, int(e.tiempo), int(e.bajas), int(e.monedas), int(e.golpes), String(e.version),
		int(e.get("mejor_mano", 0))]


static func firmar(clave_secreta: String, texto: String) -> String:
	if clave_secreta == "":
		return ""
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, clave_secreta.to_utf8_buffer(),
			texto.to_utf8_buffer()).hex_encode()


func _procesar_cola() -> void:
	if not activo or _enviando or _pendientes.is_empty():
		return
	_enviando = true
	_reintento_t = REINTENTO
	_con_cuenta(func(ok: bool) -> void:
		if not ok:
			_enviando = false
			return
		_enviar(_pendientes[0]))


func _enviar(e: Dictionary) -> void:
	var cuerpo := {
		"p_token": token, "p_fecha": e.fecha, "p_modo": e.modo, "p_puntos": int(e.puntos), "p_piso": int(e.piso),
		"p_pisos": int(e.pisos), "p_gano": bool(e.gano), "p_tiempo": int(e.tiempo), "p_bajas": int(e.bajas),
		"p_monedas": int(e.monedas), "p_golpes": int(e.golpes), "p_version": String(e.version),
		"p_firma": firmar(secreto, texto_firma(token, e)), "p_mejor_mano": int(e.get("mejor_mano", 0)),
	}
	_llamar("enviar_puntuacion", cuerpo, _al_enviar.bind(token))


func _al_enviar(red: bool, datos: Dictionary, usado: String) -> void:
	_enviando = false
	if not red:
		# Sin red: se queda en la cola y se reintenta más tarde.
		envio_terminado.emit(false, "sin_conexion")
		return
	var error := String(datos.get("error", ""))
	if error == "token":
		# La cuenta ya no existe en el servidor: se pide otra y se reintenta. Si el token ha
		# cambiado mientras (se ha vinculado), el nuevo vale: solo se reintenta.
		if token == usado:
			token = ""
			_guardar_cuenta()
		_reintento_t = 1.0
		envio_terminado.emit(false, error)
		return
	# Aceptada, repetida o rechazada para siempre (fuera de plazo, versión vieja...): fuera de la cola.
	if not _pendientes.is_empty():
		_pendientes.pop_front()
	_guardar_cuenta()
	var ok: bool = datos.get("ok", false)
	ultimo_error = "" if ok else error
	envio_terminado.emit(ok, error)
	if not _pendientes.is_empty():
		_procesar_cola()


# ---------------------------------------------------------------- tablas
## Los 50 mejores de esa fecha y tu posición (aunque estés más abajo).
func pedir_tabla(fecha: String) -> void:
	if not activo:
		return
	# Mirar no crea cuenta: sin token simplemente no viene tu fila.
	_llamar("tabla_diaria", {"p_fecha": fecha, "p_modo": "diario", "p_token": token, "p_limite": LIMITE_TABLA},
			_al_recibir_tabla.bind("dia"))


## La mejor marca de un día de cada jugador, de siempre.
func pedir_historico() -> void:
	if not activo:
		return
	_llamar("tabla_historica", {"p_token": token, "p_limite": LIMITE_TABLA}, _al_recibir_tabla.bind("historico"))


## Los 50 con la mejor mano (el mayor daño de un ciclo de cartas) de esa fecha.
func pedir_manos(fecha: String) -> void:
	if not activo:
		return
	_llamar("tabla_manos_diaria", {"p_fecha": fecha, "p_modo": "diario", "p_token": token, "p_limite": LIMITE_TABLA},
			_al_recibir_tabla.bind("mano_dia"))


## La mejor mano de cada jugador, de siempre.
func pedir_manos_historico() -> void:
	if not activo:
		return
	_llamar("tabla_manos_historica", {"p_token": token, "p_limite": LIMITE_TABLA},
			_al_recibir_tabla.bind("mano_historico"))


func _al_recibir_tabla(red: bool, datos: Dictionary, tipo: String) -> void:
	if not red:
		tabla_fallida.emit(tipo, "sin_conexion")
		return
	if not datos.get("ok", false):
		tabla_fallida.emit(tipo, "servidor")
		return
	datos["tipo"] = tipo
	tabla_lista.emit(datos)


## Borra la cuenta del servidor (nombre y puntuaciones) y la de este dispositivo.
func borrar_cuenta() -> void:
	if not activo or token == "":
		return
	_llamar("borrar_cuenta", {"p_token": token}, func(_red: bool, _datos: Dictionary) -> void: pass)
	token = ""
	jugador_id = ""
	nombre = ""
	_pendientes = []
	_olvidar_sesion()
	_guardar_cuenta()


# ---------------------------------------------------------------- HTTP
## Una petición a una función del servidor. `al_acabar(red_ok, datos)`: red_ok es false si
## no hubo respuesta útil (sin conexión, tiempo agotado, CORS, error 5xx o JSON roto).
func _llamar(funcion: String, cuerpo: Dictionary, al_acabar: Callable, bearer := "") -> void:
	if not activo:
		al_acabar.call(false, {})
		return
	var http := HTTPRequest.new()
	http.timeout = TIEMPO_MAXIMO
	add_child(http)
	var cabeceras := PackedStringArray(["Content-Type: application/json", "apikey: " + clave])
	# Las claves anónimas antiguas son un JWT y van también como Bearer; las nuevas
	# ("sb_publishable_...") no son JWT y basta con la cabecera apikey. Con un usuario con
	# sesión (vincular_cuenta) va su access token en su lugar.
	if bearer != "":
		cabeceras.append("Authorization: Bearer " + bearer)
	elif clave.begins_with("eyJ"):
		cabeceras.append("Authorization: Bearer " + clave)
	http.request_completed.connect(_al_completar.bind(http, al_acabar))
	peticiones_hechas += 1
	var error := http.request("%s/rest/v1/rpc/%s" % [url, funcion], cabeceras, HTTPClient.METHOD_POST,
			JSON.stringify(cuerpo))
	if error != OK:
		http.queue_free()
		al_acabar.call(false, {})


func _al_completar(resultado: int, codigo: int, _cabeceras: PackedStringArray, cuerpo: PackedByteArray,
		http: HTTPRequest, al_acabar: Callable) -> void:
	http.queue_free()
	if resultado != HTTPRequest.RESULT_SUCCESS or codigo == 0 or codigo >= 500:
		al_acabar.call(false, {})
		return
	var datos = JSON.parse_string(cuerpo.get_string_from_utf8())
	if not (datos is Dictionary):
		# PostgREST devuelve {"message": ...} en los errores 4xx: cuenta como respuesta, pero mala.
		al_acabar.call(codigo < 400, {"ok": false, "error": "servidor"})
		return
	if codigo >= 400 and not datos.has("ok"):
		datos = {"ok": false, "error": "servidor", "detalle": datos.get("message", "")}
	al_acabar.call(true, datos)


# ---------------------------------------------------------------- login (Supabase Auth)
func tiene_sesion() -> bool:
	return refresh_token != ""


## "" si valen; si no, por qué no: "correo_invalido", "clave_corta" o "clave_larga".
static func revisar_credenciales(correo: String, contrasena: String) -> String:
	if RegEx.create_from_string("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$").search(correo.strip_edges()) == null:
		return "correo_invalido"
	if contrasena.length() < CLAVE_MIN:
		return "clave_corta"
	if contrasena.to_utf8_buffer().size() > CLAVE_MAX:
		return "clave_larga"
	return ""


## Entra con una cuenta de correo ya creada.
func entrar_con_correo(correo: String, contrasena: String) -> void:
	_login_correo("/auth/v1/token?grant_type=password", correo, contrasena)


## Crea la cuenta de correo. Si el proyecto exige confirmar el correo, no hay sesión todavía:
## auth_resultado llega con (true, "confirmar_correo") y se entra con el enlace del correo.
func crear_cuenta_con_correo(correo: String, contrasena: String) -> void:
	_login_correo("/auth/v1/signup", correo, contrasena)


func _login_correo(ruta: String, correo: String, contrasena: String) -> void:
	var error := revisar_credenciales(correo, contrasena) if login_correo else "apagado"
	if not activo:
		error = "apagado"
	if error != "":
		auth_resultado.emit(false, error)
		return
	# La contraseña solo va en este cuerpo, directa a Supabase: no se guarda en ningún sitio.
	_llamar_auth(ruta, {"email": correo.strip_edges(), "password": contrasena},
			_al_recibir_sesion.bind("email", correo.strip_edges()))


## Entra con un proveedor OAuth (uno de `proveedores`). En la web se redirige la página entera
## y al volver se lee la sesión del fragmento de la URL; en escritorio se abre el navegador y
## se espera la vuelta en un servidor local de un solo uso (PKCE).
func entrar_con_proveedor(proveedor: String) -> void:
	if not activo or not proveedores.has(proveedor):
		auth_resultado.emit(false, "apagado")
		return
	if OS.has_feature("web"):
		_oauth_web(proveedor)
	else:
		_oauth_escritorio(proveedor)


func esperando_navegador() -> bool:
	return _oauth_server != null


func cancelar_oauth() -> void:
	for c in _oauth_conexiones:
		c.par.disconnect_from_host()
	_oauth_conexiones = []
	if _oauth_server != null:
		_oauth_server.stop()
	_oauth_server = null
	_oauth_verificador = ""
	url_oauth = ""


## Sale: este dispositivo olvida la sesión Y la cuenta (vuelve a ser uno nuevo, anónimo). La
## cuenta sigue en el servidor con todas sus puntuaciones: se recupera volviendo a entrar.
func cerrar_sesion() -> void:
	if refresh_token != "" and access_token != "":
		_llamar_auth("/auth/v1/logout?scope=local", {}, _ignorar_auth, HTTPClient.METHOD_POST, access_token)
	_olvidar_sesion()
	dispositivo = Crypto.new().generate_random_bytes(16).hex_encode()
	token = ""
	jugador_id = ""
	nombre = ""
	_guardar_cuenta()
	sesion_cambiada.emit()


func _ignorar_auth(_red: bool, _codigo: int, _datos: Dictionary) -> void:
	pass


func _olvidar_sesion() -> void:
	cancelar_oauth()
	refresh_token = ""
	access_token = ""
	access_expira = 0
	auth_correo = ""
	auth_proveedor = ""
	_vinculada = false


## Código de error de GoTrue -> uno nuestro (la pantalla lo traduce).
static func error_auth(datos: Dictionary) -> String:
	var codigo := String(datos.get("error_code", datos.get("error", "")))
	var mensaje := String(datos.get("msg", datos.get("message", datos.get("error_description", "")))).to_lower()
	match codigo:
		"invalid_credentials": return "credenciales"
		"user_already_exists", "email_exists": return "ya_existe"
		"weak_password": return "clave_debil"
		"email_not_confirmed": return "sin_confirmar"
		"over_request_rate_limit", "over_email_send_rate_limit", "over_sms_send_rate_limit": return "limite"
		"validation_failed": return "correo_invalido" if mensaje.contains("email") else "servidor"
		"signup_disabled", "email_provider_disabled": return "registro_cerrado"
	if mensaje.contains("invalid login credentials"):
		return "credenciales"
	if mensaje.contains("already registered"):
		return "ya_existe"
	return "servidor"


func _al_recibir_sesion(red: bool, codigo: int, datos: Dictionary, proveedor: String, correo: String) -> void:
	if not red:
		auth_resultado.emit(false, "sin_conexion")
		return
	if codigo >= 400:
		auth_resultado.emit(false, error_auth(datos))
		return
	if not datos.has("access_token"):
		# Registro con confirmación por correo: existe el usuario pero aún no hay sesión.
		if datos.has("id") or datos.has("email"):
			auth_resultado.emit(true, "confirmar_correo")
		else:
			auth_resultado.emit(false, "servidor")
		return
	_adoptar_sesion(datos, proveedor, correo)


## Guarda la sesión (solo el refresh token va a disco), averigua quién es y vincula la cuenta.
func _adoptar_sesion(datos: Dictionary, proveedor: String, correo: String) -> void:
	_vinculando = true  # desde ya: con la sesión abierta, lo siguiente es vincular
	_guardar_sesion(datos)
	auth_correo = correo
	auth_proveedor = proveedor
	_vinculada = false
	var usuario = datos.get("user")
	if usuario is Dictionary:
		_leer_usuario(usuario)
		_guardar_cuenta()
		_vincular()
		return
	_guardar_cuenta()
	_llamar_auth("/auth/v1/user", {}, _al_leer_usuario, HTTPClient.METHOD_GET, access_token)


func _al_leer_usuario(red: bool, codigo: int, datos: Dictionary) -> void:
	if red and codigo < 400:
		_leer_usuario(datos)
		_guardar_cuenta()
	_vincular()


func _leer_usuario(usuario: Dictionary) -> void:
	auth_correo = String(usuario.get("email", auth_correo))
	var meta = usuario.get("app_metadata")
	if meta is Dictionary and meta.has("provider"):
		auth_proveedor = String(meta.provider)


func _guardar_sesion(datos: Dictionary) -> void:
	access_token = String(datos.get("access_token", ""))
	access_expira = int(Time.get_unix_time_from_system()) + int(datos.get("expires_in", 3600))
	refresh_token = String(datos.get("refresh_token", refresh_token))


## Un access token válido (renovándolo con el refresh token si hace falta) y luego `siguiente(ok)`.
func _con_acceso(siguiente: Callable) -> void:
	if access_token != "" and int(Time.get_unix_time_from_system()) < access_expira - 30:
		siguiente.call(true)
		return
	if refresh_token == "":
		siguiente.call(false)
		return
	_al_refrescar.append(siguiente)
	if _refrescando:
		return
	_refrescando = true
	_llamar_auth("/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token}, _al_refrescado)


func _al_refrescado(red: bool, codigo: int, datos: Dictionary) -> void:
	_refrescando = false
	var ok := red and codigo < 400 and datos.has("access_token")
	if ok:
		_guardar_sesion(datos)
		_guardar_cuenta()
	elif red and codigo >= 400 and codigo < 500:
		# El refresh token ya no vale (sesión cerrada o revocada): hay que entrar otra vez.
		_olvidar_sesion()
		_guardar_cuenta()
		sesion_cambiada.emit()
	var esperando := _al_refrescar
	_al_refrescar = []
	for siguiente in esperando:
		siguiente.call(ok)


## Al arrancar, si hay sesión pero la cuenta no llegó a vincularse (se cortó la red), se reintenta.
func _asegurar_vinculo() -> void:
	if refresh_token != "" and not _vinculada:
		_con_acceso(func(ok: bool) -> void:
			if ok:
				_vincular())


## Le dice al servidor que esta cuenta de dispositivo es la de ese usuario (vincular_cuenta en
## esquema.sql): así no se pierde ninguna puntuación. `luego(ok)`: si no se da, se avisa por señal.
func _vincular(luego := Callable()) -> void:
	_vinculando = true
	_llamar("vincular_cuenta", {"p_token": token}, _al_vincular.bind(luego), access_token)


func _al_vincular(red: bool, datos: Dictionary, luego: Callable) -> void:
	var ok: bool = red and datos.get("ok", false)
	var aviso := ""
	if ok:
		var nuevo := String(datos.get("token", ""))
		if nuevo != "":
			token = nuevo
			aviso = "recuperada" if datos.get("fusionada", false) or datos.get("nueva", false) else ""
		else:
			aviso = "vinculada"
		if datos.has("jugador"):
			jugador_id = String(datos.jugador)
		var del_servidor = datos.get("nombre", null)
		nombre = del_servidor if del_servidor is String else ""
		_vinculada = true
		_guardar_cuenta()
	_vinculando = false
	if luego.is_valid():
		luego.call(ok)
	else:
		auth_resultado.emit(ok, aviso if ok else ("sin_conexion" if not red else "servidor"))
	var esperando := _tras_vincular
	_tras_vincular = []
	for siguiente in esperando:
		_con_cuenta(siguiente)
	if ok:
		sesion_cambiada.emit()
		_procesar_cola()


# ---------------------------------------------------------------- OAuth: web
func _oauth_web(proveedor: String) -> void:
	var pagina := String(JavaScriptBridge.eval("window.location.origin + window.location.pathname", true))
	var destino := "%s/auth/v1/authorize?provider=%s&redirect_to=%s" % [url, proveedor, pagina.uri_encode()]
	destino = destino.replace("'", "%27")
	# Si el juego va dentro de un iframe (itch.io), se intenta redirigir la página de arriba.
	JavaScriptBridge.eval("try { window.top.location.href = '%s'; } catch (e) { window.location.href = '%s'; }"
			% [destino, destino], true)


## Al arrancar la versión web: si venimos de un proveedor, la sesión (o el error) está en el
## fragmento de la URL (#access_token=...). Se lee y se borra de la barra de direcciones.
func _leer_regreso_web() -> void:
	if not OS.has_feature("web"):
		return
	var fragmento := String(JavaScriptBridge.eval("window.location.hash", true))
	if fragmento.length() < 2:
		return
	var p := parsear_fragmento(fragmento)
	if not (p.has("access_token") or p.has("error")):
		return
	JavaScriptBridge.eval("history.replaceState(null, '', window.location.pathname + window.location.search)", true)
	if p.has("access_token") and p.has("refresh_token"):
		_adoptar_sesion(p, "", "")
	else:
		auth_error_pendiente = "proveedor"
		auth_resultado.emit.call_deferred(false, "proveedor")


## "#a=b&c=d%20e" -> {"a": "b", "c": "d e"}.
static func parsear_fragmento(texto: String) -> Dictionary:
	var salida := {}
	for par in texto.trim_prefix("#").trim_prefix("?").split("&", false):
		var trozos := par.split("=", true, 1)
		salida[trozos[0].uri_decode()] = trozos[1].replace("+", " ").uri_decode() if trozos.size() > 1 else ""
	return salida


# ---------------------------------------------------------------- OAuth: escritorio (PKCE + servidor local)
func _oauth_escritorio(proveedor: String) -> void:
	cancelar_oauth()
	var servidor := TCPServer.new()
	var puerto := 0
	for candidato in PUERTOS_OAUTH:
		if servidor.listen(candidato, "127.0.0.1") == OK:
			puerto = candidato
			break
	if puerto == 0:
		auth_resultado.emit(false, "puerto")
		return
	_oauth_server = servidor
	_oauth_proveedor = proveedor
	_oauth_verificador = _base64_url(Crypto.new().generate_random_bytes(48))
	var reto := _base64_url(_sha256(_oauth_verificador))
	var vuelta := "http://127.0.0.1:%d/auth" % puerto
	url_oauth = "%s/auth/v1/authorize?provider=%s&redirect_to=%s&code_challenge=%s&code_challenge_method=s256" % [url,
			proveedor, vuelta.uri_encode(), reto]
	_oauth_restante = ESPERA_OAUTH
	auth_esperando.emit(url_oauth)
	abrir_url.call(url_oauth)


static func _sha256(texto: String) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(texto.to_utf8_buffer())
	return h.finish()


## Base64 de la variante de URL, sin relleno (lo que pide PKCE).
static func _base64_url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").replace("=", "")


## Del navegador solo nos importa la primera línea: "GET /auth?code=XXXX HTTP/1.1".
static func parsear_peticion_oauth(linea: String) -> Dictionary:
	var partes := linea.split(" ")
	if partes.size() < 2 or partes[0] != "GET" or not partes[1].begins_with("/auth?"):
		return {}
	return parsear_fragmento(partes[1].substr(6))


func _sondear_oauth(delta: float) -> void:
	_oauth_restante -= delta
	while _oauth_server.is_connection_available():
		_oauth_conexiones.append({"par": _oauth_server.take_connection(), "texto": ""})
	for c in _oauth_conexiones.duplicate():
		var par: StreamPeerTCP = c.par
		par.poll()
		if par.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_oauth_conexiones.erase(c)
			continue
		var n := par.get_available_bytes()
		if n > 0:
			c.texto += par.get_utf8_string(n)
		var fin: int = c.texto.find("\r\n")
		if fin < 0 and c.texto.length() < 4096:
			continue
		_oauth_conexiones.erase(c)
		var datos := parsear_peticion_oauth(c.texto.substr(0, maxi(fin, 0)))
		_responder_navegador(par, not datos.is_empty())
		if datos.has("code"):
			var verificador := _oauth_verificador
			var proveedor := _oauth_proveedor
			cancelar_oauth()
			_llamar_auth("/auth/v1/token?grant_type=pkce", {"auth_code": datos.code, "code_verifier": verificador},
					_al_recibir_sesion.bind(proveedor, ""))
			return
		if datos.has("error"):
			cancelar_oauth()
			auth_resultado.emit(false, "proveedor")
			return
	if _oauth_server != null and _oauth_restante <= 0.0:
		cancelar_oauth()
		auth_resultado.emit(false, "tiempo")


func _responder_navegador(par: StreamPeerTCP, es_vuelta: bool) -> void:
	var cuerpo := ""
	if es_vuelta:
		cuerpo = "<!doctype html><meta charset=utf-8><title>La Casa Siempre Gana</title>" \
				+ "<body style='font-family:sans-serif;text-align:center;margin-top:20vh'><h2>%s</h2>" \
				% Idioma.t("YA PUEDES VOLVER AL JUEGO. PUEDES CERRAR ESTA PESTAÑA.")
	var bytes := cuerpo.to_utf8_buffer()
	var estado := "200 OK" if es_vuelta else "404 Not Found"
	var cabecera := ("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\n"
			+ "Content-Length: %d\r\nConnection: close\r\n\r\n") % [estado, bytes.size()]
	par.put_data(cabecera.to_utf8_buffer())
	par.put_data(bytes)
	par.disconnect_from_host()


# ---------------------------------------------------------------- HTTP de Auth
## Una petición a GoTrue. `al_acabar(red_ok, codigo_http, datos)`: a diferencia de _llamar, aquí
## se devuelve el código y el cuerpo tal cual, porque los errores de GoTrue traen su propio formato.
func _llamar_auth(ruta: String, cuerpo: Dictionary, al_acabar: Callable, metodo := HTTPClient.METHOD_POST,
		bearer := "") -> void:
	if not activo:
		al_acabar.call(false, 0, {})
		return
	var http := HTTPRequest.new()
	http.timeout = TIEMPO_MAXIMO
	add_child(http)
	var cabeceras := PackedStringArray(["Content-Type: application/json", "apikey: " + clave])
	if bearer != "":
		cabeceras.append("Authorization: Bearer " + bearer)
	http.request_completed.connect(func(resultado: int, codigo: int, _cab: PackedStringArray,
			datos: PackedByteArray) -> void:
		http.queue_free()
		if resultado != HTTPRequest.RESULT_SUCCESS or codigo == 0 or codigo >= 500:
			al_acabar.call(false, codigo, {})
			return
		var json = JSON.parse_string(datos.get_string_from_utf8())
		al_acabar.call(true, codigo, json if json is Dictionary else {}))
	peticiones_hechas += 1
	var error := http.request(url + ruta, cabeceras, metodo,
			JSON.stringify(cuerpo) if metodo == HTTPClient.METHOD_POST else "")
	if error != OK:
		http.queue_free()
		al_acabar.call(false, 0, {})
