# Tabla mundial del reto diario (Supabase)

Mientras no hagas estos pasos, el juego funciona exactamente igual que antes: sin
`online.cfg` no aparece nada online y no se hace ni una petición a internet.

Coste: el plan gratuito de Supabase basta de sobra (una fila por jugador y día).
Ojo: en el plan gratuito, un proyecto sin actividad durante una semana se **pausa**; se
reactiva desde el panel. Mientras esté pausado, el juego enseña "SIN CONEXIÓN" y guarda
las puntuaciones en cola (las del día se pierden si no se reactiva a tiempo).

## Pasos (unos 10 minutos)

1. **Crear el proyecto.** Entra en <https://supabase.com>, crea una cuenta y pulsa
   *New project*. Ponle un nombre (por ejemplo `la-casa-siempre-gana`), una contraseña
   de base de datos (guárdala, pero el juego no la usa) y una región cercana. Espera a
   que termine de crearse.

2. **Pegar el SQL.** En el menú de la izquierda: *SQL Editor* → *New query*. Abre
   `servidor/esquema.sql`, copia TODO su contenido, pégalo y pulsa *Run*. Debe decir
   *Success. No rows returned*. Se puede volver a ejecutar sin miedo si cambias algo.

3. **Copiar la URL y la clave anónima.** *Project Settings* (el engranaje) → *API*
   (en algunas versiones *Data API* / *API Keys*):
   - **Project URL**: algo como `https://abcdefghijkl.supabase.co`
   - **anon public** (clave anónima): un texto largo que empieza por `eyJ...`
     (o `sb_publishable_...` en los proyectos nuevos).

   La clave anónima es **pública** por diseño: va dentro del juego y cualquiera puede
   verla. No da acceso a las tablas (están cerradas); solo permite llamar a las
   funciones del esquema. **Nunca** pongas en el juego la clave `service_role` ni la
   contraseña de la base de datos.

4. **Crear el secreto de firma (recomendado).** Inventa un texto largo al azar, por
   ejemplo con `python3 -c "import secrets; print(secrets.token_hex(32))"`. En *SQL
   Editor* → *New query*, ejecuta (cambiando el texto):

   ```sql
   insert into privado.ajustes (clave, valor) values ('secreto_hmac', 'PEGA-AQUI-TU-SECRETO')
   on conflict (clave) do update set valor = excluded.valor;
   ```

5. **Crear `online.cfg`.** En la carpeta del proyecto de Godot (junto a
   `project.godot`), copia `online.ejemplo.cfg` como `online.cfg` y rellena `url`,
   `clave_anonima` y `secreto` (el mismo del paso 4). `online.cfg` está en `.gitignore`:
   **no lo subas nunca al repositorio**.

6. **Incluirlo al exportar.** Godot no mete archivos `.cfg` sueltos en el juego exportado
   si no se lo pides: en *Proyecto → Exportar*, en cada preset (Web, Windows, Linux, Android),
   pestaña *Recursos*, en *Filtros para exportar archivos que no son recursos* escribe
   `online.cfg`. (Para probar en tu ordenador sin exportar basta con el paso 5. También
   se lee `user://online.cfg`, por si quieres activarlo solo en tu máquina.)

7. **Probar.** Abre el juego → *Reto diario*: tiene que salir la pestaña *MUNDIAL* y
   pedirte un nombre. Juega el reto; al terminar, tu fila sale resaltada en la tabla.
   En Supabase, *Table Editor* → `puntuaciones` verás la fila.

## Nueva versión del juego

Cada versión puede cambiar la mazmorra del reto, así que el servidor solo acepta
envíos de las versiones activas (tabla `versiones`; el juego manda `Online.VERSION`,
en `scripts/online.gd`, ahora `2.4`; la 2.3 manda `2.3` y la 2.2, `1.7`). Antes de publicar la 2.4:

```sql
insert into public.versiones (version) values ('2.4') on conflict do nothing;  -- también lo hace esquema.sql
update public.versiones set activa = false where version in ('1.7', '2.3');  -- cuando ya no quieras las viejas
```

Las tablas no separan por versión: mientras haya dos activas, sus puntuaciones salen juntas.
Con otra versión es igual, subiendo `VERSION` en `scripts/online.gd`. Si te olvidas, los envíos se
rechazan con el error `version`: el juego no se rompe, pero esa puntuación se descarta y no se reintenta.

## Qué hace cada pieza

- Tablas `jugadores`, `puntuaciones`, `versiones` (y `privado.ajustes` para el secreto).
  Todas con RLS activado y **sin políticas**: con la clave anónima no se pueden leer ni
  escribir directamente.
- Funciones (la única API): `registrar`, `poner_nombre`, `enviar_puntuacion`,
  `tabla_diaria`, `tabla_historica`, `tabla_manos_diaria`, `tabla_manos_historica`,
  `vincular_cuenta` (solo con sesión de Auth), `borrar_cuenta`. El juego las llama con
  `POST <url>/rest/v1/rpc/<función>` con la cabecera `apikey` (y `Authorization: Bearer` si la
  clave es de las antiguas, `eyJ...`).
- Cuenta anónima: el juego genera un identificador al azar (guardado en
  `user://cuenta.cfg`) y el servidor le da un token. En la base solo se guarda la
  huella SHA-256 de ambos. Datos guardados: nombre público y puntuaciones (con piso,
  tiempo, bajas, monedas, golpes y versión). Nada más: ni correo, ni IP, ni dispositivo.
- `enviar_puntuacion` comprueba: token válido; versión activa; fecha de hoy en UTC (la
  de ayer se acepta hasta las 03:00 UTC, para partidas que cruzan la medianoche); una
  por jugador y día; números plausibles (piso 1-5, coherencia piso/victoria, al menos
  30 s por piso, topes de bajas/monedas/golpes, mejor mano entre 0 y 10.000.000); que los
  puntos salen exactamente de la fórmula; y la firma HMAC-SHA256 si hay secreto (la firma
  incluye la mejor mano).
- Nombres: 3-16 caracteres `A-Z 0-9 Ñ -`, únicos, con un filtro básico de insultos
  ES/EN (la misma lista en `scripts/online.gd`). Un jugador sin nombre puede enviar,
  pero no aparece en la tabla hasta que lo elige.

## Cuánto protege esto contra trampas (léelo)

**Un cliente de juego nunca es a prueba de trampas.** El secreto HMAC viaja dentro
del juego exportado (en `online.cfg`, dentro del `.pck`/`.wasm`/`.apk`) y cualquiera con
un poco de paciencia puede extraerlo, o modificar el juego para que mande lo que quiera
con una firma válida. Lo que sí consigue:

- Frena el "curl con un JSON inventado" y la edición directa de la petición: sin el
  secreto la firma no cuadra.
- Los puntos tienen que salir de la fórmula y de números plausibles: no se puede mandar
  "999999" a pelo; el máximo real está acotado.
- Una puntuación por cuenta y día, y solo del día en curso.

Lo que **no** evita: alguien que saca el secreto, alguien que crea muchas cuentas
(no hay límite por IP en SQL puro), o alguien que juega con el juego modificado. Si un
día hace falta más, las opciones son: moderar a mano (borrar filas en *Table Editor*),
una Edge Function con límite de peticiones por IP, o guardar la repetición de la partida
(semilla + entradas) y verificarla en el servidor, que es lo único realmente fiable y
bastante más trabajo.

Para cambiar el secreto si se filtra: repite el paso 4 con uno nuevo, actualiza
`online.cfg` y publica una versión nueva (las versiones viejas, con el secreto viejo,
dejarán de poder enviar).

## Borrar una cuenta o moderar

- Desde el juego no hay botón todavía; la función `borrar_cuenta(p_token)` existe y
  `Online.borrar_cuenta()` la llama.
- A mano: *Table Editor* → `jugadores` → borrar la fila (sus puntuaciones se borran
  solas), o cambiarle el nombre.

## Ranking por mejor mano

Además del ranking por puntos hay otro por **mejor mano**: el mayor daño de un ciclo de la
fila de cartas en ese intento (`Juego.mejor_combo`, que es `Combo.resolver().total`; el juego
envía su valor redondeado, `mejor_mano`). Se pide con `tabla_manos_diaria(p_fecha, ...)` (top 50
del día) y `tabla_manos_historica(...)` (la mejor mano de cada jugador de siempre), con el
mismo formato que las otras tablas más el campo `mano`. En la pantalla del reto, pestaña
MUNDIAL, el botón VER MEJOR MANO (tecla M, X en el mando) alterna entre las dos vistas; H sigue
alternando hoy/histórico en ambas.

**Migración.** Al volver a pegar `esquema.sql` en un proyecto que ya tenía datos se añade la
columna `puntuaciones.mejor_mano` (entero, `default 0`, con `check` entre 0 y 10.000.000), se
reemplaza `enviar_puntuacion` (ahora con el parámetro opcional `p_mejor_mano` al final) y se
crean las dos funciones nuevas. Las filas viejas se quedan con mano 0 y no salen en el ranking
de manos. Los clientes que no mandan `p_mejor_mano` siguen valiendo (firma sin ese campo), así
que **no hace falta subir `Online.VERSION`** por esto.

## Cuentas con login (correo, Google, Discord, GitHub...)

Encima de la cuenta anónima por dispositivo, el jugador puede entrar con **Supabase Auth**
(pantalla del reto → CUENTA, o tecla U). Así sus puntuaciones sobreviven a reinstalar o
cambiar de ordenador y se recuperan entrando con la misma cuenta.

- **Vinculación sin perder nada.** Tras entrar, el juego llama a `vincular_cuenta(p_token)` con
  el JWT del usuario (`Authorization: Bearer <access_token>`); el servidor lee `auth.uid()` y lo
  guarda en `jugadores.auth_id`. Si la cuenta de ese usuario no existía, la cuenta anónima del
  dispositivo pasa a ser suya tal cual. Si el usuario ya tenía cuenta (de otro dispositivo),
  se **juntan**: de cada día se queda la mejor puntuación, la mejor mano es la mayor de las
  dos, la cuenta anónima se borra y el dispositivo recibe un token nuevo de la cuenta del
  usuario (su nombre se conserva; si no tenía, hereda el de la anónima). Una cuenta de
  dispositivo ya vinculada a OTRO usuario no se toca (no se puede robar una cuenta ajena).
  Si un dispositivo pierde su token (otro dispositivo lo cambió), el juego lo recupera solo con
  la sesión, sin crear otra cuenta. Cerrar sesión hace que ese dispositivo olvide la cuenta
  y empiece una anónima nueva; la cuenta sigue en el servidor.
- **Qué se guarda en el dispositivo.** Solo el *refresh token* de Supabase y el correo/proveedor
  (en `user://cuenta.cfg`). **La contraseña no se guarda nunca**: viaja una vez a Supabase
  (`/auth/v1/signup` o `/auth/v1/token?grant_type=password`) y se descarta. El access token
  vive en memoria.
- **Qué guarda el servidor.** Lo de Supabase Auth (correo o identidad OAuth) y, en `jugadores`,
  solo el `auth_id`. El nombre público sigue siendo el de siempre.

### Qué configurar en Supabase (una vez)

1. Vuelve a pegar `esquema.sql` en el SQL Editor (crea `jugadores.auth_id` y `vincular_cuenta`).
2. **Authentication → Sign In / Providers → Email**: actívalo (viene activado). Decide si exige
   confirmar el correo: con confirmación, al crear cuenta el juego avisa "CONFIRMA TU CORREO" y
   el jugador entra después de pulsar el enlace del correo. La contraseña mínima del juego es 8
   caracteres (sube *Minimum password length* a 8 en *Authentication → Sign In / Providers → Email*
   si quieres que coincidan).
3. **Authentication → URL Configuration → Redirect URLs**: añade las URL a las que puede volver
   el navegador después del proveedor. Sin esto Supabase rechaza el regreso:
   - Escritorio (Windows, Linux, macOS) y Android: el juego abre un servidor local de un solo uso
     en `127.0.0.1`; añade `http://127.0.0.1:53682/**`, `http://127.0.0.1:53683/**` y
     `http://127.0.0.1:53684/**` (usa el primer puerto libre de los tres).
   - Web (HTML5): la URL de la página del juego, por ejemplo `https://tu-sitio.com/juego/**`.
     Para probar en local, `http://localhost:8060/**` (o el puerto que uses).
   La *Site URL* puede ser cualquiera de ellas; no la uses para otra cosa distinta.
4. **Authentication → Sign In / Providers**: activa cada proveedor que quieras y pega su
   *Client ID* y *Client Secret* (estos secretos se quedan en el panel de Supabase; **no van en el
   juego ni en el repositorio**). En cada proveedor, su consola te pide una *callback URL*: es siempre
   `https://<tu-proyecto>.supabase.co/auth/v1/callback` (aparece en el propio panel).
   - **Google**: <https://console.cloud.google.com> → APIs y servicios → Credenciales → Crear
     ID de cliente de OAuth → tipo *Aplicación web*; en *URI de redireccionamiento autorizados*
     pon la callback de Supabase. Pantalla de consentimiento: configúrala (externo, con los
     ámbitos `email` y `profile`).
   - **Discord**: <https://discord.com/developers/applications> → New Application → OAuth2 → en
     *Redirects* pon la callback de Supabase; copia *Client ID* y *Client Secret*.
   - **GitHub**: <https://github.com/settings/developers> → New OAuth App → *Authorization
     callback URL* = la callback de Supabase; genera un *Client secret*.
   - Cualquier otro proveedor que soporte Supabase (Apple, Twitch, GitLab...) funciona igual: actívalo
     allí y añade su nombre a la lista del paso siguiente.
5. **Qué proveedores enseña el juego.** Por defecto Google, Discord y GitHub, más correo y
   contraseña. En `online.cfg` (sección `[online]`):

   ```ini
   proveedores="google,discord,github"   ; nombres de Supabase separados por comas; "" = ninguno
   login_correo=true                     ; false = sin correo y contraseña
   ```

   Si no hay ninguno (ni correo ni proveedores) no sale el botón CUENTA. Un proveedor que pongas
   aquí pero no actives en Supabase sale como botón y falla al pulsarlo.

### Cómo vuelve el navegador (y por qué así)

- **Escritorio / Android: PKCE con servidor local.** El juego abre su navegador (`OS.shell_open`)
  en `/auth/v1/authorize?provider=...&code_challenge=...&redirect_to=http://127.0.0.1:<puerto>/auth`
  y, hasta 3 minutos, escucha en ese puerto **solo en `127.0.0.1`**. Al volver, el navegador
  llama a `/auth?code=...`; el juego lee el código, responde una página de "ya puedes volver" y
  lo canjea en `/auth/v1/token?grant_type=pkce` con su verificador secreto. Elegido sobre el
  "copiar y pegar un código" porque no hace falta teclear nada (también en mando) y sobre un
  esquema de URL propio porque no depende de registrar nada en el sistema; el código no sirve
  sin el verificador, que no sale del juego. Si el puerto no se puede abrir, la pantalla lo
  dice (un cortafuegos o los tres puertos ocupados) y queda el correo; el botón COPIAR ENLACE
  deja el enlace en el portapapeles por si el navegador no se abre.
- **Web: redirección y fragmento.** El juego redirige la página entera a `/auth/v1/authorize?
  provider=...&redirect_to=<URL de la página>`; Supabase vuelve a la página con
  `#access_token=...&refresh_token=...` (flujo implícito). Al arrancar, el juego lee
  `window.location.hash` con `JavaScriptBridge`, guarda la sesión y borra el fragmento de la
  barra de direcciones. Un error del proveedor se enseña al abrir CUENTA. Ojo con itch.io: el
  juego va en un iframe de otro dominio y la URL de vuelta sería la del iframe; ahí es más
  fiable el correo y contraseña (o publicar el juego en una página propia).

### Límites conocidos

- Con dos dispositivos usados a la vez con la misma cuenta, cada uno invalida el token del otro
  al recuperarlo; se recuperan solos al siguiente envío (una petición de más), no se pierde nada.
- Cambiar el correo o la contraseña, o borrar la cuenta de Auth, se hace en el panel de Supabase
  (no hay pantalla en el juego). Si se borra el usuario de Auth, su `jugadores.auth_id` queda
  huérfano: bórralo a mano en *Table Editor* si quieres retirar sus puntuaciones.
- Supabase Auth (correo, proveedores OAuth) no se ha probado contra el proyecto real, ni la
  versión web en un navegador (ver "Pruebas sin Supabase": solo hay simulación local).

## Pruebas sin Supabase

- `python3 tests/prueba_sql.py`: carga `esquema.sql` en un PostgreSQL local temporal
  (con los roles `anon`/`authenticated` de imitación) y prueba permisos, nombres,
  envíos, firma y tablas.
- `tests/servidor_falso.py` imita las rutas en memoria, incluida una versión mínima de Supabase
  Auth (`/auth/v1/signup`, `/token`, `/user`, `/authorize` con un proveedor falso) y
  `vincular_cuenta`; lo usa `tests/prueba_online.gd` (login, PKCE por el servidor local, pantalla
  de cuenta y ranking por mejor mano). `prueba_sql.py` imita `auth.uid()` para probar
  `vincular_cuenta` (primer login, fusión de dos dispositivos, recuperación, no robar cuentas).

La cuenta anónima y los envíos ya se han probado contra el proyecto real (2026-12-03, con la
clave `sb_publishable_...`): registro, envío firmado desde `Online` (GDScript), firma mala
rechazada, tabla del día, CORS para itch.io y borrado de cuenta. Supabase Auth (correo y OAuth)
sigue sin probar contra el proyecto real.


# Cooperativo online (el relé)

Dos jugadores, cada uno en su casa, en la misma partida. No usa Supabase: usa un relé
propio (`servidor/rele/`, un servidor de WebSocket con Bun) que solo junta a los dos
jugadores de una sala por su código y les pasa los mensajes tal cual. No guarda nada:
ni cuentas, ni partidas. Sin `[multijugador] servidor` en `online.cfg`, el menú no enseña
el cooperativo online y no se abre ninguna conexión.

## Cómo funciona

- Uno **crea la sala** y recibe un código de cuatro letras; el otro **se une** con él.
- La partida la lleva entera el que crea la sala (el anfitrión): es su partida cooperativa
  de siempre, con el J2 manejado desde el otro ordenador. El invitado mueve a su jugador
  en local (responde al instante) y todo lo demás lo ve tal como lo dibuja el anfitrión.
- Si a uno se le corta la conexión, la partida se para en los dos y el juego intenta volver
  solo durante 20 segundos (el relé le guarda el sitio 25). Si el invitado no vuelve (o al
  anfitrión no le vuelve la conexión), el anfitrión sigue en solitario; si se va el
  anfitrión, la partida se acaba.
- Solo se juntan dos juegos con la misma versión (`Red.VERSION` en `scripts/red.gd`):
  súbela con cada versión del juego y cada vez que cambie lo que se cuentan
  (`scripts/pareja.gd`, `scripts/espejo.gd`).
- El progreso (logros, victorias, personajes) lo guarda cada uno en su ordenador. El reto
  diario no se juega online, y no se puede entrar en una partida ya empezada.

## Ponerlo en marcha

En local, para probar (dos juegos en el mismo ordenador o en la misma red):

```sh
cd servidor/rele && bun install && PORT=8080 bun servidor.ts
# en online.cfg:  [multijugador]  servidor="ws://127.0.0.1:8080"
```

En internet, en Cloud Run (cabe en la capa gratuita; sin nadie jugando no hay ninguna
instancia encendida):

```sh
gcloud auth login && gcloud config set project TU-PROYECTO
servidor/rele/desplegar.sh            # o: desplegar.sh europe-west1
```

Al terminar imprime la línea que hay que poner en `online.cfg`, sección `[multijugador]`
(`servidor="wss://casa-rele-....run.app"`). Como con la tabla mundial, hay que incluir
`online.cfg` al exportar (paso 6 de arriba). El relé corre con una sola instancia a
propósito: las salas viven en memoria y los dos jugadores tienen que caer en la misma.

Variables del relé (todas opcionales): `PORT`, `MAX_SALAS`, `GRACIA_MS` (lo que se guarda
el sitio tras un corte), `SALA_VACIA_MS` (lo que aguanta una sala sin invitado, contando
desde que se va el último), `MAX_ORDENES` (órdenes de sala por segundo y conexión; quien
pasa de ahí se queda sin conexión) y los topes de mensajes; están al principio de
`servidor.ts`. Una conexión sin tráfico 20 s se da por cortada (el juego manda un eco cada
5 s, y él mismo da la suya por muerta a los 12 s sin nada del relé y vuelve con su llave).

## Pruebas

```sh
cd servidor/rele && bun test                 # el relé solo
GODOT=/ruta/a/godot tests/prueba_pareja.sh   # el relé y dos juegos: una partida entera
```

**Relé por defecto en el repo.** `multijugador.cfg` (en la raíz, versionado) lleva la URL
del relé desplegado y se exporta con el juego, así que cualquier build —la de itch.io
incluida— trae el cooperativo online encendido sin `online.cfg`. Si existe un `online.cfg`
con otro `servidor`, manda ese; para apagar el online, deja `servidor=""` en `multijugador.cfg`.
Si cambias de URL (otro servicio o región), actualiza `multijugador.cfg` y vuelve a exportar.
