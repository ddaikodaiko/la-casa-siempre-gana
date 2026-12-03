# Estado del proyecto · La Casa Siempre Gana

Última versión publicada: **2.2** (commit `26bac7c`). Archivos en `builds/` del equipo de Jaime.

## Qué incluye la 2.0
- **Mando** completo (juego, menús, fila de cartas, tragaperras, ruleta), con vibración.
- **Sala de apuestas** (tragaperras, ruleta) con monedas y corazones, nunca dinero real.
- **Enemigos raros y élites** con ocho modificadores; camareros y sprites repasados.
- **Reto diario determinista** con intento puntuable único, racha y botón de "copiar resultado".
- **Tabla mundial y cuentas** construidas (apagadas hasta que se configure Supabase; pasos en `servidor/README.md`).
- **Enganche del TOP 8** del documento `docs/hoja_de_ruta.md` (todos los 8 puntos).
- **Siete idiomas**: español, inglés, portugués de Brasil, francés, alemán, italiano y ruso (1.236 textos
  cada uno). El ruso es traducción automática y le falta la revisión de alguien nativo.
- **Cooperativo local** con dos jugadores en la misma pantalla.
- **Cooperativo online** de la PR #4 (el relé está en Cloud Run y la dirección va en `multijugador.cfg`; para montar otro, `servidor/README.md`).
- Arreglos de PRs #2 y #3 de Marcos (tope de 2 copias por carta, tienda sin cobrar por nada, deuda del coop a medias).

## Pruebas
- Cooperativo con inventarios separados: el J2 tiene `cartas2/objetos2/stats2/oro2/transformaciones2` en `Juego` y un motor y una barra de cartas propios; el botín (monedas, élites, tesoros, tienda, eventos) es por jugador. Prueba nueva: `prueba_inventarios`. Online: `Red.VERSION` 2.2-1 (subió a 2.2-2 con el Bote).
- Ranking mundial por mejor mano, login (correo + OAuth) y retos diarios sembrados: ver `servidor/README.md`.
- 23 pruebas de Godot en verde: `tests/correr_pruebas.sh` las lanza todas en paralelo (unos 8 s), cada una con su `XDG_DATA_HOME`. `prueba_pareja` es de integración (cooperativo online, dos procesos y el relé): entra con `--integracion` o con `tests/prueba_pareja.sh`. Aparte, `tests/prueba_sql.py` (PostgreSQL local). Las pruebas que abren el juego lo crean sin tabla mundial (`Online.rutas_al_crear`), haya o no un `online.cfg` en la raíz.
- **El Bote** (`scripts/bote.gd`, nivel en `Juego.bote`): peldaños de 0 a 6; +1 por sala normal o jefe, -1 por golpe. Se cobra quedándose encima 0,6 s. Los premios salen de la semilla de la sala (etiqueta `bote`). Los golpes que se pagan con monedas (Heredera) o con el seguro no lo bajan. `Red.VERSION` 2.2-2. Prueba: `prueba_bote`.
- **Reglas de personaje:** van como estadísticas en `efecto` (`personajes_db.gd`), así que se guardan, viajan al invitado y en pareja cada uno lleva la suya. Las 13 cartas de jefe de la Crupier (`"jefe"` en `cartas_db.gd`) quedan fuera de `CartasDB.baraja()`. El Tahúr es el personaje del reto diario: su regla también cambia el reto. `Red.VERSION` 2.2-3. Prueba: `prueba_personajes`.
- **Desfile de jefes** (Boss Rush): `Juego.desfile` y `Juego.ronda` (1-13). Empieza en una antesala (ronda 0) con una carta y un objeto. El piso va de 1 a 3 con la ronda (con 5, doce recompensas no bastaban y los jefes se eternizaban), así que todo lo que crece con el piso sigue como en una partida normal, y encima los jefes llevan x1,4. Cada ronda es una sola sala (`GeneradorMazmorra.solo_jefe`). Siempre en la Mesa Blanca, sin Contrato, sin Bote; no abre colección, no cuenta como partida ni como victoria y no da los logros de ganar. `Red.VERSION` 2.2-4. Prueba: `prueba_desfile`; el bot lo juega con `desfile=1`.
- **La historia del Dueño** (`frases_db.gd`, `rotulo_dueno.gd`, `epilogo.gd`): 48 bienvenidas, tres comentarios por jefe y tres pistas (a las 5, 10 y 20 partidas, una por partida). Con las tres oídas, ganar lleva antes del marcador un final alternativo. Lo oído va en `Progreso.vistos` (`bienvenidas`, `tras_jefe`, `pistas`). Al invitado le llegan los ids y las ve en su idioma. `Red.VERSION` 2.2-5. Prueba: `prueba_historia`.
- **Hora de cerrar:** si la última oleada dura más de 45 s, cada segundo sube un 6 % el daño que recibe y los vampíricos dejan de curar. Antes, con una fila floja, un vampírico podía hacer una sala imposible de acabar.
- El bot en cooperativo (`coop=1`) tarda unos minutos por partida y solo escribe al final; `traza=1` enseña por dónde va.
- Bot en solitario gana una partida completa en modo invencible.

## Lo que falta
Mejoras pedidas pero sin empezar (se lanzaron agentes y el límite de uso los cortó nada más arrancar; tenían 0-6 líneas cada uno). Al retomar, el plan está en los prompts de los agentes dentro de este documento:

1. ~~**Personajes con mecánica propia.**~~ Hechos (decisiones en `docs/hoja_de_ruta_pendientes.md`; prueba `prueba_personajes`).
2. **Ediciones de carta estilo Balatro.** Normal, Foil (+6 fijo), Holo (+4 mult), Policromo (×1.4), Negativo (+1 ranura efectiva). Migrar `Juego.cartas` a `Array[Dictionary]`.
3. ~~**Narrativa del Dueño.**~~ Hecha (decisiones en `docs/hoja_de_ruta_pendientes.md`; prueba `prueba_historia`).
4. ~~**Boss Rush.**~~ Hecho: el desfile de jefes (prueba `prueba_desfile`).
5. ~~**12 logros secretos.**~~ Hechos (`LogrosDB` con `"secreto"` y `"pista"`; prueba `prueba_secretos`).

## Después de /clear
Para retomar la sesión:
1. Lee este documento y `docs/hoja_de_ruta.md`.
2. El repo en `~/repo` es `main` de GitHub: `jcamara1240-hub/la-casa-siempre-gana`.
3. Para lanzar los cinco agentes Opus de los pendientes, hazlo cada uno en su worktree (rama partiendo de `main`) con el prompt de la sesión anterior. Si los diste por perdidos, están escritos en los mensajes de usuario a Claude; si no, aquí tienes el resumen de cada uno.
4. La clave del keystore de Android está en `~/claves/`. Nunca va al repo.
5. El relé del cooperativo online está desplegado en Cloud Run (`/salud` responde). La tabla mundial y las cuentas siguen apagadas hasta configurar Supabase. Los pasos de ambos, en `servidor/README.md`.

## Convenciones
- Commits a nombre de **Jaime <jcamara1240-hub@users.noreply.github.com>**, sin "Co-Authored-By: Claude", sin "Generated with Claude Code", sin enlace de sesión. Sin rastro de IA en el repo ni en comentarios.
- Código y comentarios en **español**. Textos visibles por `Idioma.t()` con traducción EN y los cuatro idiomas secundarios (pt, fr, de, it).
- Godot 4.7, GDScript, renderer Compatibility, viewport 640×360.
- No autoloads nuevos. No tocar `project.godot` salvo imprescindible. No tocar `export_presets.cfg` salvo para subir versión.
- Pruebas: `GODOT=$G tests/correr_pruebas.sh` (todas) o `tests/correr_pruebas.sh prueba_X` (una). Cada prueba extiende `tests/base.gd` (`_correr`, `_ok`, `_terminar`). Scripts de test no deben nombrar clases que usen `Juego` directamente (los autoloads cargan después).
- Estilo: `gdlint scripts/` sin avisos (configuración en `gdlintrc`).
