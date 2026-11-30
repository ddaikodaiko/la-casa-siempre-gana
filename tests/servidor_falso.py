#!/usr/bin/env python3
"""Servidor falso de la tabla mundial, para pruebas sin Supabase.

Imita las rutas que usa scripts/online.gd (POST /rest/v1/rpc/<función>) con la misma
lógica que servidor/esquema.sql, pero en memoria. Solo biblioteca estándar.

    python3 tests/servidor_falso.py --puerto 8765 --clave clave-falsa --secreto secreto-falso

Escribe "LISTO <puerto>" cuando ya escucha. Rutas extra para las pruebas:
    GET /__estado  -> {"jugadores": n, "puntuaciones": n, "peticiones": n}

También imita lo mínimo de Supabase Auth (GoTrue) que usa el juego: /auth/v1/signup, /token
(password, refresh_token y pkce), /user y /authorize (un "proveedor" falso que concede el acceso
al momento y redirige con ?code=... o, sin PKCE, con #access_token=...), y vincular_cuenta.
"""

import argparse
import base64
import datetime
import hashlib
import hmac
import json
import re
import secrets
import sys
import threading
import uuid
from urllib.parse import parse_qs, quote, urlparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# La misma lista que scripts/online.gd y servidor/esquema.sql.
PALABRAS_FEAS = ["puta", "puto", "mierda", "cabron", "gilipollas", "maricon", "marica", "polla",
                 "zorra", "joder", "follar", "subnormal", "retrasado", "pendejo", "culero", "verga", "chinga", "nazi",
                 "hitler", "fuck", "shit", "bitch", "cunt", "nigger", "nigga", "faggot", "whore", "slut", "asshole",
                 "retard", "rape", "penis", "admin"]


def huella(texto):
    return hashlib.sha256(texto.encode()).hexdigest()


def calcular_puntos(pisos, gano, tiempo, bajas, monedas, golpes):
    """Igual que Juego.calcular_puntos y privado.calcular_puntos."""
    total = pisos * 1000 + bajas * 2 + monedas * 1 - golpes * 100
    if gano:
        total += 5000 + max(1500 - tiempo, 0) * 3
    return max(total, 0)


def nombre_feo(nombre):
    plano = nombre.lower()
    for a, b in [("ñ", "n"), ("0", "o"), ("1", "i"), ("3", "e"), ("4", "a"), ("5", "s"), ("7", "t"), ("8", "b"), ("-", "")]:
        plano = plano.replace(a, b)
    return any(p in plano for p in PALABRAS_FEAS)


def texto_firma(token, fecha, modo, puntos, piso, pisos, gano, tiempo, bajas, monedas, golpes, version, mano=None):
    """Igual que Online.texto_firma y el concat_ws de enviar_puntuacion (que se salta la mano si es nula)."""
    campos = [token, fecha, modo, puntos, piso, pisos, 1 if gano else 0, tiempo, bajas, monedas, golpes, version]
    if mano is not None:
        campos.append(mano)
    return "|".join(str(x) for x in campos)


def firmar(secreto, texto):
    return hmac.new(secreto.encode(), texto.encode(), hashlib.sha256).hexdigest()


class Estado:
    def __init__(self, clave, secreto, versiones):
        self.clave = clave
        self.secreto = secreto
        self.versiones = set(versiones)
        self.jugadores = {}  # id -> dict
        self.puntuaciones = []  # dicts
        self.peticiones = 0
        self.cerrojo = threading.Lock()
        self.confirmar_correo = False
        self.usuarios = {}  # correo -> {"id", "correo", "clave", "proveedor"}
        self.accesos = {}  # access_token -> id de usuario
        self.refrescos = {}  # refresh_token -> id de usuario
        self.codigos = {}  # código PKCE -> (id de usuario, challenge)

    def jugador_de(self, token):
        if not token:
            return None
        h = huella(token)
        for j in self.jugadores.values():
            if j["token_hash"] == h:
                return j
        return None

    # ---------------------------------------------------------------- Auth (GoTrue)
    def _usuario_json(self, u):
        return {"id": u["id"], "email": u["correo"], "app_metadata": {"provider": u["proveedor"]}}

    def _sesion(self, u):
        acceso, refresco = "acceso-" + secrets.token_hex(16), "refresco-" + secrets.token_hex(16)
        self.accesos[acceso] = u["id"]
        self.refrescos[refresco] = u["id"]
        return {"access_token": acceso, "refresh_token": refresco, "expires_in": 3600, "token_type": "bearer",
                "user": self._usuario_json(u)}

    def _usuario_por_id(self, uid):
        return next((u for u in self.usuarios.values() if u["id"] == uid), None)

    def uid_de(self, autorizacion):
        if autorizacion and autorizacion.startswith("Bearer "):
            return self.accesos.get(autorizacion[7:])
        return None

    def signup(self, a):
        correo, clave = (a.get("email") or "").lower(), a.get("password") or ""
        if "@" not in correo:
            return 422, {"error_code": "validation_failed", "msg": "Unable to validate email address: invalid format"}
        if len(clave) < 6:
            return 422, {"error_code": "weak_password", "msg": "Password should be at least 6 characters."}
        if correo in self.usuarios:
            return 422, {"error_code": "user_already_exists", "msg": "User already registered"}
        u = {"id": str(uuid.uuid4()), "correo": correo, "clave": clave, "proveedor": "email"}
        self.usuarios[correo] = u
        if self.confirmar_correo:
            return 200, self._usuario_json(u)
        return 200, self._sesion(u)

    def token(self, tipo, a):
        if tipo == "password":
            u = self.usuarios.get((a.get("email") or "").lower())
            if u is None or u["clave"] != a.get("password") or u["proveedor"] != "email":
                return 400, {"error_code": "invalid_credentials", "msg": "Invalid login credentials"}
            return 200, self._sesion(u)
        if tipo == "refresh_token":
            uid = self.refrescos.pop(a.get("refresh_token"), None)  # se gasta: como la rotación de GoTrue
            u = self._usuario_por_id(uid) if uid else None
            if u is None:
                return 400, {"error_code": "refresh_token_not_found", "msg": "Invalid Refresh Token: Refresh Token Not Found"}
            return 200, self._sesion(u)
        if tipo == "pkce":
            dato = self.codigos.pop(a.get("auth_code"), None)
            verificador = a.get("code_verifier") or ""
            reto = base64.urlsafe_b64encode(hashlib.sha256(verificador.encode()).digest()).decode().rstrip("=")
            if dato is None or dato[1] != reto:
                return 400, {"error_code": "validation_failed", "msg": "invalid flow state or code verifier"}
            return 200, self._sesion(self._usuario_por_id(dato[0]))
        return 400, {"error_code": "validation_failed", "msg": "unsupported grant_type"}

    def autorizar(self, consulta):
        """El 'proveedor' falso: concede el acceso al instante y vuelve a redirect_to."""
        proveedor = (consulta.get("provider") or [""])[0]
        destino = (consulta.get("redirect_to") or [""])[0]
        if proveedor not in ("google", "discord", "github") or not destino:
            return None
        u = self.usuarios.setdefault(proveedor + "@prueba.test", {"id": str(uuid.uuid4()),
                                                                   "correo": proveedor + "@prueba.test", "clave": None,
                                                                   "proveedor": proveedor})
        reto = (consulta.get("code_challenge") or [""])[0]
        if reto:
            codigo = secrets.token_hex(8)
            self.codigos[codigo] = (u["id"], reto)
            return destino + ("&" if "?" in destino else "?") + "code=" + codigo
        sesion = self._sesion(u)
        return destino + "#access_token=%s&refresh_token=%s&expires_in=3600&token_type=bearer" % (
            sesion["access_token"], sesion["refresh_token"])

    # ---------------------------------------------------------------- RPC
    def registrar(self, a):
        disp = a.get("p_dispositivo") or ""
        if not (16 <= len(disp) <= 128):
            return {"ok": False, "error": "invalido"}
        token = secrets.token_hex(32)
        h = huella(disp)
        for j in self.jugadores.values():
            if j["dispositivo_hash"] == h:
                j["token_hash"] = huella(token)
                return {"ok": True, "jugador": j["id"], "token": token, "nombre": j["nombre"]}
        j = {"id": str(uuid.uuid4()), "dispositivo_hash": h, "token_hash": huella(token), "nombre": None}
        self.jugadores[j["id"]] = j
        return {"ok": True, "jugador": j["id"], "token": token, "nombre": None}

    def poner_nombre(self, a):
        j = self.jugador_de(a.get("p_token"))
        if j is None:
            return {"ok": False, "error": "token"}
        n = (a.get("p_nombre") or "").strip().upper()
        if len(n) < 3:
            return {"ok": False, "error": "nombre_corto"}
        if len(n) > 16:
            return {"ok": False, "error": "nombre_largo"}
        if not re.fullmatch(r"[A-Z0-9Ñ-]+", n):
            return {"ok": False, "error": "nombre_invalido"}
        if nombre_feo(n):
            return {"ok": False, "error": "nombre_feo"}
        if any(o["nombre"] == n and o is not j for o in self.jugadores.values()):
            return {"ok": False, "error": "nombre_ocupado"}
        j["nombre"] = n
        return {"ok": True, "nombre": n}

    def enviar_puntuacion(self, a):
        j = self.jugador_de(a.get("p_token"))
        if j is None:
            return {"ok": False, "error": "token"}
        if a.get("p_version") not in self.versiones:
            return {"ok": False, "error": "version"}
        if a.get("p_modo") != "diario" or not a.get("p_fecha"):
            return {"ok": False, "error": "invalido"}
        ahora = datetime.datetime.now(datetime.timezone.utc)
        hoy = ahora.date()
        try:
            fecha = datetime.date.fromisoformat(a["p_fecha"])
        except ValueError:
            return {"ok": False, "error": "invalido"}
        if not (fecha == hoy or (fecha == hoy - datetime.timedelta(days=1) and ahora.hour < 3)):
            return {"ok": False, "error": "fuera_de_plazo"}
        try:
            piso, pisos, gano = int(a["p_piso"]), int(a["p_pisos"]), bool(a["p_gano"])
            tiempo, bajas, monedas, golpes = int(a["p_tiempo"]), int(a["p_bajas"]), int(a["p_monedas"]), int(a["p_golpes"])
            puntos = int(a["p_puntos"])
        except (KeyError, TypeError, ValueError):
            return {"ok": False, "error": "implausible"}
        mano = a.get("p_mejor_mano")
        if mano is not None and (not isinstance(mano, int) or not 0 <= mano <= 10000000):
            return {"ok": False, "error": "implausible"}
        if (not 1 <= piso <= 5 or pisos != (5 if gano else piso - 1) or (gano and piso != 5)
                or not 30 * pisos <= tiempo <= 21600 or not 0 <= bajas <= 1500 * (pisos + 1)
                or not 0 <= monedas <= 2000 * (pisos + 1) or not 0 <= golpes <= 200):
            return {"ok": False, "error": "implausible"}
        if puntos != calcular_puntos(pisos, gano, tiempo, bajas, monedas, golpes):
            return {"ok": False, "error": "puntos"}
        if self.secreto:
            texto = texto_firma(a["p_token"], a["p_fecha"], a["p_modo"], puntos, piso, pisos, gano, tiempo, bajas,
                                monedas, golpes, a["p_version"], mano)
            if not hmac.compare_digest(a.get("p_firma") or "", firmar(self.secreto, texto)):
                return {"ok": False, "error": "firma"}
        for p in self.puntuaciones:
            if p["jugador"] == j["id"] and p["fecha"] == a["p_fecha"] and p["modo"] == "diario":
                return {"ok": True, "repetido": True}
        self.puntuaciones.append({"jugador": j["id"], "fecha": a["p_fecha"], "modo": "diario", "puntos": puntos,
                                  "piso": piso, "tiempo": tiempo, "mano": mano or 0, "orden": len(self.puntuaciones)})
        return {"ok": True}

    def _tabla(self, filas, yo_id, limite, con_fecha=False):
        filas = [f for f in filas if self.jugadores.get(f["jugador"], {}).get("nombre")]
        filas.sort(key=lambda f: (-f["puntos"], f["tiempo"], f["orden"]))
        salida = []
        pos = 0
        anterior = None
        for i, f in enumerate(filas):
            clave = (f["puntos"], f["tiempo"])
            if clave != anterior:
                pos = i + 1
                anterior = clave
            fila = {"pos": pos, "nombre": self.jugadores[f["jugador"]]["nombre"], "puntos": f["puntos"],
                    "piso": f["piso"], "tiempo": f["tiempo"], "yo": f["jugador"] == yo_id}
            if con_fecha:
                fila["fecha"] = f["fecha"]
            salida.append(fila)
        limite = max(1, min(int(limite or 50), 100))
        yo = next((dict(f, yo=True) for f in salida if f["yo"]), None)
        return {"ok": True, "total": len(salida), "top": salida[:limite], "yo": yo}

    def tabla_diaria(self, a):
        j = self.jugador_de(a.get("p_token"))
        filas = [p for p in self.puntuaciones if p["fecha"] == a.get("p_fecha") and p["modo"] == a.get("p_modo", "diario")]
        datos = self._tabla(filas, j["id"] if j else None, a.get("p_limite", 50))
        datos["fecha"] = a.get("p_fecha")
        return datos

    def tabla_historica(self, a):
        j = self.jugador_de(a.get("p_token"))
        mejores = {}
        for p in self.puntuaciones:
            m = mejores.get(p["jugador"])
            if m is None or (-p["puntos"], p["tiempo"], p["orden"]) < (-m["puntos"], m["tiempo"], m["orden"]):
                mejores[p["jugador"]] = p
        return self._tabla(list(mejores.values()), j["id"] if j else None, a.get("p_limite", 50), True)

    def _tabla_manos(self, filas, yo_id, limite, con_fecha=False):
        filas = [f for f in filas if f["mano"] > 0 and self.jugadores.get(f["jugador"], {}).get("nombre")]
        filas.sort(key=lambda f: (-f["mano"], f["orden"]))
        salida, pos, anterior = [], 0, None
        for i, f in enumerate(filas):
            if f["mano"] != anterior:
                pos, anterior = i + 1, f["mano"]
            fila = {"pos": pos, "nombre": self.jugadores[f["jugador"]]["nombre"], "mano": f["mano"], "puntos": f["puntos"],
                    "piso": f["piso"], "tiempo": f["tiempo"], "yo": f["jugador"] == yo_id}
            if con_fecha:
                fila["fecha"] = f["fecha"]
            salida.append(fila)
        limite = max(1, min(int(limite or 50), 100))
        return {"ok": True, "total": len(salida), "top": salida[:limite], "yo": next((dict(f, yo=True) for f in salida if f["yo"]), None)}

    def tabla_manos_diaria(self, a):
        j = self.jugador_de(a.get("p_token"))
        filas = [p for p in self.puntuaciones if p["fecha"] == a.get("p_fecha") and p["modo"] == a.get("p_modo", "diario")]
        datos = self._tabla_manos(filas, j["id"] if j else None, a.get("p_limite", 50))
        datos["fecha"] = a.get("p_fecha")
        return datos

    def tabla_manos_historica(self, a):
        j = self.jugador_de(a.get("p_token"))
        mejores = {}
        for p in self.puntuaciones:
            m = mejores.get(p["jugador"])
            if m is None or (-p["mano"], p["orden"]) < (-m["mano"], m["orden"]):
                mejores[p["jugador"]] = p
        return self._tabla_manos(list(mejores.values()), j["id"] if j else None, a.get("p_limite", 50), True)

    def vincular_cuenta(self, a, uid):
        """Igual que public.vincular_cuenta (servidor/esquema.sql), con las puntuaciones en memoria."""
        if uid is None:
            return {"ok": False, "error": "auth"}
        anon = self.jugador_de(a.get("p_token"))
        if anon is not None and anon.get("auth_id") not in (None, uid):
            anon = None
        cuenta = next((j for j in self.jugadores.values() if j.get("auth_id") == uid), None)
        if cuenta is None:
            if anon is not None:
                anon["auth_id"] = uid
                return {"ok": True, "vinculada": True, "jugador": anon["id"], "nombre": anon["nombre"]}
            token = secrets.token_hex(32)
            cuenta = {"id": str(uuid.uuid4()), "dispositivo_hash": huella("auth:" + uid), "token_hash": huella(token),
                      "nombre": None, "auth_id": uid}
            self.jugadores[cuenta["id"]] = cuenta
            return {"ok": True, "nueva": True, "jugador": cuenta["id"], "token": token, "nombre": None}
        if anon is not None and anon is cuenta:
            return {"ok": True, "vinculada": True, "jugador": cuenta["id"], "nombre": cuenta["nombre"]}
        if anon is not None:
            for p in [p for p in self.puntuaciones if p["jugador"] == anon["id"]]:
                propia = next((q for q in self.puntuaciones if q["jugador"] == cuenta["id"] and q["fecha"] == p["fecha"]
                               and q["modo"] == p["modo"]), None)
                if propia is None:
                    p["jugador"] = cuenta["id"]
                else:
                    mano = max(p["mano"], propia["mano"])
                    if (p["puntos"], -p["tiempo"]) > (propia["puntos"], -propia["tiempo"]):
                        propia.update({k: p[k] for k in ("puntos", "piso", "tiempo")})
                    propia["mano"] = mano
            self.puntuaciones = [p for p in self.puntuaciones if p["jugador"] != anon["id"]]
            del self.jugadores[anon["id"]]
            if cuenta["nombre"] is None and anon["nombre"]:
                cuenta["nombre"] = anon["nombre"]
        token = secrets.token_hex(32)
        cuenta["token_hash"] = huella(token)
        return {"ok": True, "fusionada": anon is not None, "jugador": cuenta["id"], "token": token, "nombre": cuenta["nombre"]}

    def borrar_cuenta(self, a):
        j = self.jugador_de(a.get("p_token"))
        if j is not None:
            del self.jugadores[j["id"]]
            self.puntuaciones = [p for p in self.puntuaciones if p["jugador"] != j["id"]]
        return {"ok": True}


FUNCIONES = ["registrar", "poner_nombre", "enviar_puntuacion", "tabla_diaria", "tabla_historica", "tabla_manos_diaria",
            "tabla_manos_historica", "vincular_cuenta", "borrar_cuenta"]


def hacer_manejador(estado):
    class Manejador(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def _responder(self, codigo, datos):
            cuerpo = json.dumps(datos).encode()
            self.send_response(codigo)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(cuerpo)))
            # Como Supabase: CORS abierto, para que funcione desde la versión web.
            self.send_header("Access-Control-Allow-Origin", "*")
            self.end_headers()
            self.wfile.write(cuerpo)

        def do_OPTIONS(self):
            self.send_response(204)
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Methods", "POST, GET, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "apikey, authorization, content-type")
            self.end_headers()

        def do_GET(self):
            if self.path == "/__estado":
                with estado.cerrojo:
                    self._responder(200, {"jugadores": len(estado.jugadores), "puntuaciones": len(estado.puntuaciones),
                                          "peticiones": estado.peticiones})
                return
            ruta = urlparse(self.path)
            if ruta.path == "/__confirmar":
                # Para las pruebas: ?on=1 hace que el registro por correo exija confirmar el correo.
                estado.confirmar_correo = (parse_qs(ruta.query).get("on") or ["0"])[0] == "1"
                self._responder(200, {"confirmar_correo": estado.confirmar_correo})
                return
            if ruta.path == "/auth/v1/user":
                with estado.cerrojo:
                    uid = estado.uid_de(self.headers.get("Authorization"))
                    u = estado._usuario_por_id(uid) if uid else None
                    if u is None:
                        self._responder(401, {"error_code": "bad_jwt", "msg": "invalid JWT"})
                    else:
                        self._responder(200, estado._usuario_json(u))
                return
            if ruta.path == "/auth/v1/authorize":
                with estado.cerrojo:
                    destino = estado.autorizar(parse_qs(ruta.query))
                if destino is None:
                    self._responder(400, {"error_code": "validation_failed", "msg": "Unsupported provider"})
                else:
                    self.send_response(302)
                    self.send_header("Location", destino)
                    self.send_header("Content-Length", "0")
                    self.end_headers()
                return
            self._responder(404, {"message": "no existe"})

        def do_POST(self):
            with estado.cerrojo:
                estado.peticiones += 1
            ruta = urlparse(self.path)
            if ruta.path.startswith("/auth/v1/"):
                self._auth(ruta)
                return
            prefijo = "/rest/v1/rpc/"
            if not self.path.startswith(prefijo) or self.path[len(prefijo):] not in FUNCIONES:
                self._responder(404, {"code": "PGRST202", "message": "Could not find the function"})
                return
            autorizacion = self.headers.get("Authorization")
            with estado.cerrojo:
                uid = estado.uid_de(autorizacion)
            if self.headers.get("apikey") != estado.clave or (autorizacion and uid is None
                                                                and autorizacion != "Bearer " + estado.clave):
                self._responder(401, {"message": "Invalid API key"})
                return
            if self.path[len(prefijo):] == "vincular_cuenta" and uid is None:
                # Como Supabase: la función no se concede a anon, así que PostgREST responde 401.
                self._responder(401, {"code": "42501", "message": "permission denied for function vincular_cuenta"})
                return
            largo = int(self.headers.get("Content-Length") or 0)
            try:
                args = json.loads(self.rfile.read(largo) or b"{}")
            except json.JSONDecodeError:
                self._responder(400, {"message": "JSON roto"})
                return
            with estado.cerrojo:
                if self.path[len(prefijo):] == "vincular_cuenta":
                    datos = estado.vincular_cuenta(args, uid)
                else:
                    datos = getattr(estado, self.path[len(prefijo):])(args)
            self._responder(200, datos)

        def _auth(self, ruta):
            if self.headers.get("apikey") != estado.clave:
                self._responder(401, {"message": "Invalid API key"})
                return
            largo = int(self.headers.get("Content-Length") or 0)
            try:
                args = json.loads(self.rfile.read(largo) or b"{}")
            except json.JSONDecodeError:
                self._responder(400, {"error_code": "bad_json", "msg": "JSON roto"})
                return
            with estado.cerrojo:
                if ruta.path == "/auth/v1/signup":
                    codigo, datos = estado.signup(args)
                elif ruta.path == "/auth/v1/token":
                    codigo, datos = estado.token((parse_qs(ruta.query).get("grant_type") or [""])[0], args)
                elif ruta.path == "/auth/v1/logout":
                    codigo, datos = 200, {}
                else:
                    codigo, datos = 404, {"msg": "no existe"}
            self._responder(codigo, datos)

    return Manejador


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--puerto", type=int, default=8765)
    p.add_argument("--clave", default="clave-falsa")
    p.add_argument("--secreto", default="secreto-falso")
    p.add_argument("--versiones", default="2.3", help="separadas por comas")
    p.add_argument("--confirmar-correo", action="store_true", help="el registro por correo no da sesión hasta confirmar")
    a = p.parse_args()
    estado = Estado(a.clave, a.secreto, a.versiones.split(","))
    estado.confirmar_correo = a.confirmar_correo
    servidor = ThreadingHTTPServer(("127.0.0.1", a.puerto), hacer_manejador(estado))
    print("LISTO", servidor.server_address[1], flush=True)
    try:
        servidor.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    sys.exit(main())
