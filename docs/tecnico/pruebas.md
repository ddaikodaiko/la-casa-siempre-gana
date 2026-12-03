# Pruebas

Las pruebas son scripts de Godot que se lanzan con `-s`: cargan el juego de verdad (la escena
`main.tscn` y el autoload `Juego`), montan una situación, la hacen avanzar fotograma a fotograma
y miran el resultado. No hay framework de pruebas; hay una base común de unas pocas líneas.

```sh
GODOT=/ruta/a/godot tests/correr_pruebas.sh                  # la batería estándar, en paralelo (~10 s)
GODOT=/ruta/a/godot tests/correr_pruebas.sh prueba_bote      # una o varias por su nombre
GODOT=/ruta/a/godot tests/correr_pruebas.sh -j 4             # como mucho 4 a la vez
GODOT=/ruta/a/godot tests/correr_pruebas.sh --integracion    # y además el cooperativo online de verdad
```

## La base: `tests/base.gd`

Todas las pruebas (y el bot, las capturas y el tráiler) empiezan por
`extends "res://tests/base.gd"`, que es un `SceneTree` con tres cosas:

- `_correr()`: lo que hace la prueba. Se llama en diferido, cuando los autoloads ya están.
- `_ok(condicion, "qué")`: imprime `bien:` o `MAL:` y cuenta los fallos.
- `_terminar()`: imprime `FALLOS: N`, suelta el audio y sale con 0 si no ha fallado nada o con 1
  si algo ha fallado.

Soltar el audio (`_soltar_audio`) es parar todas las voces y esperar 100 ms de reloj de verdad
antes de salir. El hilo de audio libera lo que se estaba sonando en su siguiente mezcla; si se
sale antes, Godot avisa de objetos sin liberar. Es lo mismo que hace el juego al cerrar
(`Sonido.salir`).

Dos reglas que no son obvias:

- **Una prueba no nombra clases que usen `Juego`** (por ejemplo `var m: Main`). El script de la
  prueba se compila antes que los autoloads, y la clase no compilaría. Se usan `load()` y
  variables sin tipo, o `get()`.
- **Con `-s`, `Juego` apaga la presentación de los jefes**, para que las pruebas no esperen
  segundo y medio en cada jefe. Las que la quieren la encienden a mano
  (`prueba_cinematica`, y el bot con `cinematica=1`).

## Aislamiento

Godot guarda los datos del jugador en `user://`, que en Linux es
`$XDG_DATA_HOME/godot/app_userdata/La Casa Siempre Gana/` (por defecto bajo
`~/.local/share`). Ahí están:

| Archivo | Qué |
|---------|-----|
| `progreso.cfg` | Desbloqueos, logros, récords, colección |
| `ajustes.cfg` | Idioma, volúmenes, pantalla, accesibilidad |
| `partida.sav` | La partida a medias (se borra al acabarla) |
| `cuenta.cfg` | La sesión de la cuenta online |
| `online.cfg` | Opcional: configuración de la tabla mundial que manda sobre la de `res://` |

Muchas pruebas escriben progreso y partidas. Para que no toquen las de quien las lanza, ni se
pisen entre ellas al ir en paralelo, `correr_pruebas.sh` da a cada una su propio `XDG_DATA_HOME`,
una carpeta temporal que se borra al acabar. Lanzando una prueba a mano, conviene hacer lo
mismo:

```sh
XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . -s res://tests/prueba_bote.gd
```

`prueba_enganche`, que cambia el progreso y los ajustes a propósito, además los guarda antes y
los devuelve al acabar, por si alguien la lanza sin aislar.

**La red, también aislada.** Si en la raíz del proyecto hay un `online.cfg` de verdad (el de
quien publica el juego), las pruebas no deben usarlo: harían peticiones a Supabase y
mandarían puntuaciones de prueba a la tabla mundial. Las pruebas que arrancan la escena entera
(`prueba_diario`, `prueba_mando`, `prueba_enganche`, `prueba_online`, `prueba_salir`) ponen
antes de nada

```gdscript
load("res://scripts/online.gd").rutas_al_crear = ["user://no_existe_online.cfg"]
```

y el nodo `Online` se crea sin configuración: sin tabla, sin cuentas, ni una petición.
`prueba_online` sí habla con un servidor, pero con el falso de `tests/servidor_falso.py` en
localhost.

## El lanzador: `tests/correr_pruebas.sh`

- Lanza cada `tests/prueba_*.gd` en un proceso de Godot, en paralelo (`xargs -P`, tantas como
  núcleos), con `--headless --fixed-fps 60`.
- Salta las que llevan en la cabecera `## batería: integración` (ahora solo `prueba_pareja`),
  salvo con `--integracion`.
- Cada prueba tiene un tope de 180 s y de 2 MB de log: una colgada que suelte un error por
  fotograma no llena el disco.
- El resultado es el código de salida de Godot. Si alguna falla, imprime sus primeras líneas
  `MAL`/`SCRIPT ERROR` y deja todos los logs en una carpeta temporal; si van todas bien, la
  borra.
- Avisa si algún log tiene objetos sin liberar al salir (`aviso: X deja N objetos sin
  liberar`). No es un fallo, pero no debería salir nunca.

## Qué cubre cada prueba

La batería estándar son 29 pruebas con unas 1.460 comprobaciones; tarda unos 10 s en un
ordenador de 12 hilos.

| Prueba | Comprobaciones | Qué cubre |
|--------|---------------:|-----------|
| `prueba_accesibilidad` | 33 | La sacudida de pantalla en tres niveles (SÍ, SUAVE, NO): el menú los recorre, se guardan y la suave mueve la pantalla menos. Los subtítulos de los sonidos: se encienden en Opciones, solo salen los que avisan de algo, como mucho tres y se van solos. Las pantallas de controles y de QUÉ HAY NUEVO: se llega desde Opciones (también en pausa), se vuelve, todo está traducido y cabe en los seis idiomas |
| `prueba_apuestas` | 112 | La sala de apuestas: generación, tragaperras, ruleta, emboscada, guardado y controles |
| `prueba_bote` | 44 | El Bote: sube al limpiar, baja con los golpes, se cobra quedándose encima y se guarda |
| `prueba_cinematica` | 40 | La presentación del jefe: cuándo sale, cuánto dura (también a cámara lenta), cómo se salta, que salir de la partida la cierra, que sin ella la pelea arranca en el acto y que cruzar una puerta en pausa entra igual en la sala |
| `prueba_combo` | — | Las reglas de póker de `Combo` sin abrir el juego, que cada carta y objeto tiene su dibujo y que todas las llamadas `Idioma.t("...")` del código están traducidas. Solo imprime lo que falla |
| `prueba_coop` | 131 | Cooperativo local: dos jugadores en la misma sala con eventos de dos dispositivos |
| `prueba_desfile` | 69 | El desfile de jefes: cuándo aparece, el orden, el respiro, la puntuación, el récord y la pareja |
| `prueba_diario` | 24 | El reto diario es el mismo para todos (mazmorra, oleadas, tiendas, eventos, jefes) juegue como juegue cada uno, y otro día es otro |
| `prueba_dificultad_pareja` | 16 | En pareja los enemigos son más rápidos y los élites pegan doble; en solitario, igual que siempre |
| `prueba_enganche` | 126 | Otra mano y el siguiente desbloqueo, la racha del reto, el resultado para compartir, las frases del Dueño, requisitos visibles, pistas de transformación, pegatinas de mesa y el Contrato de la Casa |
| `prueba_historia` | 65 | La historia del Dueño: bienvenidas, comentarios tras cada jefe, pistas y final alternativo |
| `prueba_idiomas` | 70 | Cada idioma tiene los mismos textos que el inglés, los mismos `%d`/`%s` y sus glifos en la fuente; el selector recorre los siete y se guarda |
| `prueba_interfaz` | 3 | Arrastrar una carta con el ratón, que en combate no se arrastra, y cruzar cada puerta andando |
| `prueba_inventarios` | 80 | En pareja, cada uno con sus cartas, objetos, estadísticas, oro y transformaciones |
| `prueba_jefes_pareja` | 24 | Jefes en pareja: más ritmo, ataque extra al más lejano y furia con poca vida |
| `prueba_mando` | 87 | El mando con eventos inventados: menús, colección y reto, la partida, el órdago, el modo cartas y los paneles de evento |
| `prueba_mecanicas` | 89 | Voltereta, órdago, mesas volcables, fiebre y los enemigos con reglas propias |
| `prueba_menu` | 24 | Recorrer el menú con ratón y teclado |
| `prueba_modos` | 38 | Imposible, infinito y el refuerzo de vida de los jefes |
| `prueba_musica` | 12 | Todas las pistas cargan, cada capa dura lo mismo que su pista, cada piso (y cada jefe del desfile) tiene la suya, al bajar suena la del piso nuevo y al invitado online le llega la concreta |
| `prueba_online` | 98 | La tabla mundial y las cuentas contra `servidor_falso.py`, y el modo sin configurar: nada visible y ni una petición |
| `prueba_personajes` | 93 | La regla de cada personaje hace lo que dice, solo a quien la lleva |
| `prueba_progreso` | 54 | Personajes, desbloqueos, transformaciones, deudas y eventos |
| `prueba_rangos` | 55 | Raros y élites: probabilidades, modificadores, botín, logros y que el azar es reproducible |
| `prueba_salir` | 1 | Cerrar la ventana en plena partida, con sonido, sale con 0 y sin dejar audio vivo |
| `prueba_secretos` | 34 | Cada logro secreto se consigue cuando toca y no antes, y la pantalla no los destripa |
| `prueba_steam` | 22 | Steam con un GodotSteam falso: nombres de los logros, envío al arrancar y al conseguirlos, la superposición pausa, el teclado de la Deck en los campos de texto, y sin GodotSteam no pasa nada |
| `prueba_teclas` | 43 | Cambiar teclas y botones: el intercambio cuando chocan, las de fábrica que siguen, lo que no se puede coger, que se guarda, la pantalla del menú con teclado y mando, y que en la partida mandan las nuevas (moverse, rodar, órdago, la ayuda de interactuar) |
| `prueba_tactil` | 8 | El joystick y los botones de la pantalla táctil con toques simulados |

### Integración: `prueba_pareja`

El cooperativo online de punta a punta (116 comprobaciones): `tests/prueba_pareja.sh` arranca
el relé en local (Bun) y dos juegos, uno de anfitrión y otro de invitado, cada uno con su
`XDG_DATA_HOME`, como dos ordenadores. El anfitrión crea la sala, el invitado entra con el
código, juegan, se cae la conexión y vuelven. Va aparte porque necesita Bun y un puerto libre,
y tarda más.

## Fuera de Godot

| Qué | Cómo | Qué prueba |
|-----|------|------------|
| `tests/servidor_falso.py` | Lo arranca `prueba_online` | No es una prueba: imita en memoria las funciones de Supabase que usa el juego (con la misma lógica que `servidor/esquema.sql`) y lo mínimo de GoTrue |
| `tests/prueba_sql.py` | `python3 tests/prueba_sql.py` | `servidor/esquema.sql` contra un PostgreSQL local y temporal: sintaxis, permisos de `anon` y `authenticated` y la lógica de las funciones. Sin PostgreSQL instalado, lo dice y no falla |
| `servidor/rele/servidor.test.ts` | `cd servidor/rele && bun test` | El relé: crear y unirse, sala llena, versión distinta, código inventado, cortes y reconexión, ráfagas de órdenes y caducidad de las salas |
| `gdlint` | `gdlint scripts/` | Estilo, sin avisos (ver el [README](README.md#estilo)) |

## El bot: `tests/bot.gd`

Juega partidas enteras como un jugador: esquiva, recoge, elige cartas, compra, juega los eventos y
cruza las puertas andando. No comprueba reglas concretas: sirve para ver que una partida se
puede acabar, medir el balance (cuánto dura cada sala, cuánto daño se recibe) y buscar estados de
los que el juego no sale. Imprime una línea por partida
(`partida N: GANA vida=… oro=… cartas=… piso=… t=…`).

```sh
godot --headless --fixed-fps 60 --path . -s res://tests/bot.gd -- modo=normal partidas=20
```

| Opción | Qué hace |
|--------|----------|
| `modo=normal\|invencible\|extremo\|imposible` | La dificultad. En invencible no se puede perder (sirve para recorrer el juego entero) |
| `mesa=N` | La mesa (dificultad de 0 a 4) |
| `partidas=N` | Cuántas seguidas |
| `pisos=N` | Para al llegar al piso N + 1 |
| `coop=1` | Con un J2 en el "mando 1" que también esquiva, rueda y lanza órdagos |
| `desfile=1` | El desfile de jefes |
| `cinematica=1` | Con la presentación de los jefes, como en el juego |
| `caos=1` | Pausa y reanuda al azar, sobre todo al cruzar puertas y en plena presentación |
| `semilla=N` | Fija el azar del caos |
| `mirar=1` | No toca nada mientras sale la presentación (si no, la primera tecla la salta) |
| `traza=1` | Imprime el estado de cada sala y, cada 10 s, el de la pelea |
| `capturas=DIR` | Guarda imágenes de tiendas, tesoros, combates y jefes (necesita pantalla) |

Si una sala dura más de 5 minutos o una puerta abierta no se deja cruzar, el bot imprime
el estado completo (`sala interminable…`, `no se pudo cruzar la puerta…`) y sale con un
código distinto de 0. Así se buscó el cuelgue de la 2.6 (ver
[ciclo.md](ciclo.md#el-cuelgue-de-la-26)).

## Capturas y tráiler

`tests/capturas.gd` monta situaciones concretas (una tienda, un jefe, un combo gordo) y guarda
una imagen de cada una. `tests/trailer.gd` monta las escenas del tráiler dentro del juego real
y se graba con `--write-movie`. Ninguno de los dos es una prueba: los dos necesitan pantalla y
sirven para el material de las tiendas (`media/`).
