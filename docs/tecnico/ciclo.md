# El ciclo de una partida

Todo el ciclo vive en `scripts/main.gd` (la escena `main.tscn`), con el estado de la partida en
el autoload `Juego`. No hay una clase "máquina de estados": el estado es la combinación de unas
pocas variables, y las transiciones son llamadas a funciones de `main.gd`. Este documento las
dibuja juntas.

| Variable | Dónde | Qué dice |
|----------|-------|----------|
| `get_tree().paused` | árbol | El mundo está parado: menú, selector de cartas, panel, pantalla final |
| `en_combate` | `main.gd` (se copia en `Juego.en_combate`) | Hay pelea en la sala: las filas de cartas disparan y salen oleadas |
| `actual` | `main.gd` | La sala en la que se está (un `Dictionary` de `GeneradorMazmorra`) |
| `actual.limpia` | la sala | Ya se ganó su pelea (o no tenía): las puertas se abren |
| `_cambiando_sala` | `main.gd` | Se está cruzando una puerta (dura un fundido de 0,05 s) |
| `Juego.piso`, `Juego.ronda` | `Juego` | En qué piso se va (del 1 al 5) o en qué jefe del desfile |
| `Juego.diario`, `Juego.desfile`, `Juego.infinito`, `Juego.coop` | `Juego` | El modo |
| `Red.espejo` | `Red` | Este ordenador es el invitado de una partida online: ve la partida, no la lleva |

## De la portada a la partida

```mermaid
stateDiagram-v2
    [*] --> Portada
    Portada --> Seleccion: JUGAR
    Portada --> Reto: RETO DIARIO
    Portada --> SalaOnline: COOPERATIVO ONLINE
    Portada --> Partida: CONTINUAR PARTIDA (hay partida.sav)
    Portada --> Coleccion: COLECCIÓN / LOGROS
    Coleccion --> Portada
    Seleccion --> Portada: atrás
    Seleccion --> Partida: elegido(personaje, mesa, modo)
    Reto --> Partida: jugar_reto
    SalaOnline --> Partida: el anfitrión empieza
    Partida --> Pausa: Esc / Start / atrás de Android
    Pausa --> Partida: CONTINUAR
    Pausa --> Portada: PORTADA
    Partida --> Final: _acabar(gano)
    Final --> Partida: OTRA MANO / SEGUIR (infinito)
    Final --> Portada: MENÚ
    Final --> Reto: MENÚ (si era el reto)
    Portada --> [*]: SALIR
```

- **Portada** es `Menu` en la vista `PRINCIPAL`. Sus entradas cambian según haya partida
  guardada (`CONTINUAR PARTIDA`), red (`COOPERATIVO ONLINE`) y plataforma (`SALIR` no sale en la
  web, donde un juego no puede cerrar la pestaña).
- **Selección** (`Seleccion`) emite `elegido`, y `main._al_elegir_personaje` llama a
  `empezar_partida`. El reto pasa por `empezar_reto`, que pone la semilla del día.
- **Continuar** (`continuar_partida`) lee `user://partida.sav` (`Guardado`), restaura `Juego` y
  las salas del piso, y entra en la sala donde se guardó. Si la partida era en pareja, antes
  espera a que el J2 vuelva a pulsar un botón (`_empezar_espera_j2`).
- **Salir** pasa por `Sonido.salir`, que corta el audio y espera 100 ms antes de cerrar (ver
  [arquitectura.md](arquitectura.md)).

Las tres entradas acaban en `_arrancar()`: prepara a los jugadores, pone la música, genera el
primer piso (`_generar_piso`) y quita la pausa.

## Dentro de la partida

```mermaid
stateDiagram-v2
    [*] --> GenerarPiso
    GenerarPiso --> Sala: entrar_sala(INICIO)

    state Sala {
        [*] --> QueHay
        QueHay --> Combate: NORMAL sin limpiar
        QueHay --> Presentacion: JEFE sin limpiar
        QueHay --> Tranquila: INICIO, TESORO, TIENDA, EVENTO, APUESTAS o ya limpia
        Presentacion --> CombateJefe: terminada (acaba sola o se salta)
        Combate --> Limpia: _terminar_combate
        CombateJefe --> Limpia: el jefe cae
        Tranquila --> Combate: emboscada (tres pistolas en la tragaperras)
        Limpia --> [*]
        Tranquila --> [*]
    }

    Sala --> CruzarPuerta: el jugador llega a una puerta abierta
    CruzarPuerta --> Sala: entrar_sala(destino) a los 0,05 s
    Sala --> Trampilla: jefe vencido (premio y trampilla)
    Trampilla --> GenerarPiso: _bajar_piso (piso + 1)
    Trampilla --> Ganar: era el último piso
    Sala --> Perder: los jugadores caen
    Ganar --> [*]
    Perder --> [*]
```

### Generar el piso

`_generar_piso` pide a `GeneradorMazmorra.generar` un mapa de 12 + piso salas (como mucho 15)
en una cuadrícula de 7×5. Cada sala lleva su tipo y su `semilla`, y todo lo que se sortea dentro
(oleadas, cartas, premios) sale de `Juego.azar_para(semilla, "qué")`: la misma sala trae lo
mismo pase lo que pase antes. Luego el modo retoca el mapa (en extremo la tienda y las apuestas se
vuelven salas de pelea), se reparten los eventos y se entra en `INICIO`.

En el reto, la semilla del piso sale de la fecha (`reto:<fecha>:<piso>`), así que todo el mundo
juega la misma mazmorra ese día.

### Entrar en una sala

`entrar_sala(c, venimos)` es el único sitio por el que se cambia de sala (el invitado online usa
`entrar_sala_espejo`, que solo pinta). Vacía lo de la sala anterior (horda, balas, partículas,
recogibles), construye la nueva, coloca a los jugadores en la puerta por la que llegan y decide
según el tipo:

| Tipo | Qué pasa al entrar |
|------|--------------------|
| `NORMAL` | Si no está limpia, `_empezar_combate`: cierra las puertas, planifica las oleadas con `Director.plan_sala` y arranca las filas de cartas |
| `JEFE` | Si no está limpia, `_empezar_jefe`. Si ya lo está, la trampilla y lo que quede del premio |
| `TESORO` | Un cofre y un premio |
| `TIENDA` | Los artículos del Dueño |
| `EVENTO` | Una mesa con su evento (trileros, la barra, el mendigo...) |
| `APUESTAS` | La tragaperras. Sacar tres pistolas convierte la sala en una **emboscada**: dos oleadas que no cuentan como sala limpia |
| `INICIO` | Nada (en el desfile, la antesala con una carta y un objeto) |

Al final guarda el punto (`_guardar_punto` escribe `partida.sav`), así que una partida se
retoma siempre en la entrada de la última sala.

### El combate

Mientras `en_combate` es verdad, `_physics_process` llama a `_actualizar_combate`, que suelta la
siguiente oleada cuando se ha matado el porcentaje que pide el plan de la sala o se acaba su
tiempo, y llama a `_terminar_combate` cuando no queda ni oleada ni enemigo. Pasado un rato con
todo dentro, la casa "se cansa" (`_contar_cierre`): cada segundo los enemigos reciben más daño,
para que ninguna sala se eternice.

`_terminar_combate` abre las puertas, cobra la propina y el Bote, revisa logros, guarda el
progreso y deja (a veces) una carta en el suelo. Sin combate, `_physics_process` mira si algún
jugador está en una puerta abierta (`_mirar_puertas`).

### Cruzar una puerta

`_cruzar_puerta` pone `_cambiando_sala`, lanza un fundido a negro y, **a los 0,05 s de un
temporizador del árbol**, llama a `entrar_sala` y deshace el fundido. El temporizador corre
también en pausa y sin la cámara lenta (`create_timer(s, true, false, true)`); el fundido es
solo aspecto. Nada de la partida espera a que acabe una animación.

### El jefe

`_empezar_jefe` cierra las puertas, crea al jefe con su vida (piso, mesa, modo, pareja) y lo mete
ya en la horda. Luego:

1. Si la presentación está activada (`Juego.cinematica_jefe`) y el jefe tiene sprite, lanza
   `CinematicaJefe` y espera su señal `terminada`. Dura 1,5 s (1 s en el desfile), corre con su
   propio reloj (ni la pausa ni la cámara lenta la alargan) y cualquier tecla, botón o toque la
   salta. Pausar también la salta.
2. Si mientras tanto se ha dejado de luchar (se fue al menú, acabó la partida) o ha empezado otra
   pelea de jefe, no sigue: lo comprueba con `en_combate` y el contador `_peleas_jefe`.
3. El cartel con el nombre, el cine (franjas, zoom, cámara lenta) y la música del jefe, y las
   filas de cartas empiezan a disparar.

El jefe tarda 0,6 s en "nacer" (`NACER_JEFE`): hasta entonces ni pega ni se le puede dar.

Cuando cae, `_terminar_combate` deja la trampilla en el centro y un premio para cada jugador
(`_crear_salida_jefe`), y el Dueño comenta.

### Bajar de piso, ganar y perder

Coger la trampilla llama a `_bajar_piso`: rellena los órdagos, paga los intereses, cobra la
deuda y genera el piso siguiente. Si era el quinto (`Juego.PISOS_TOTALES`) y no se está en el
infinito, `_ganar`.

`_ganar` y `_perder` acaban en `_acabar(gano)`, que:

1. Para todo (`_parar_combate`: sin combate, sin enemigos, sin balas, sin filas, sin
   presentación a medias) y pausa el árbol.
2. Borra `partida.sav`: una partida acabada no se continúa.
3. Apunta el resultado en `Progreso` (rachas, desbloqueos, el récord del infinito o el del
   desfile) y, si era el reto puntuable, lo manda a la tabla mundial (`Online.enviar_reto`).
4. Enseña el epílogo (si se gana con todas las pistas de la historia vistas) o la pantalla final
   (`Pantalla.mostrar_final`).

La pantalla final ofrece **OTRA MANO** (`_otra_mano`: misma partida desde cero, sin pasar por el
menú), **SEGUIR** (`_seguir_infinito`, solo tras ganar fuera del desfile: los pisos siguientes con
todo lo que se lleva) y **MENÚ**. En el reto no ofrece nada: se vuelve a la pantalla del reto.

### El desfile de jefes

Es el mismo ciclo con otro mapa: `GeneradorMazmorra.solo_jefe` da un piso de una sola sala,
la del jefe (con la antesala delante en la primera ronda). Al vencer a un jefe no hay premio y
trampilla sino un **respiro** (`_crear_respiro`: dos corazones y elegir una carta o un objeto) y
la trampilla lleva a `_siguiente_jefe`, que sube la ronda y genera el piso siguiente. Tras el
último jefe, `_ganar`.

### Pausas

El mundo (`$Mundo` y las filas de cartas) es `PROCESS_MODE_PAUSABLE`; `main.gd`, los menús, la
presentación del jefe y los temporizadores de las transiciones corren siempre. Pausan el árbol:

| Qué | Quién lo abre | Quién lo cierra |
|-----|---------------|-----------------|
| Menú de pausa | `quizas_pausar` (Esc, Start, atrás de Android) | `_reanudar` (CONTINUAR) o `_ir_al_menu` (PORTADA) |
| Elegir carta | `abrir_selector` (carta del suelo, cofre, tienda) | `_al_elegir_carta`, `_cerrar_selector` |
| Sustituir carta | `_dar_carta` cuando no cabe | `_al_sustituir`, `_cerrar_selector` |
| Paneles de evento y apuestas | Al usar la mesa del evento o la máquina | Su señal `cerrado` |
| Esperar al J2 | `continuar_partida` de una partida en pareja | El J2 pulsa un botón, o se sigue en solitario |
| Pantalla final | `_acabar` | OTRA MANO, SEGUIR o MENÚ |

En pareja local, si se desconecta un mando se abre la pausa con un letrero que pide volver a
conectarlo. En el cooperativo online la pausa es de los dos: el que pausa avisa al otro
(`Pareja.avisar_pausa`), y el invitado no puede repetir la partida, solo esperar a que el
anfitrión elija (`_esperar_al_anfitrion`).

### Salir de una partida

`_recoger_partida` es lo que se hace siempre al dejar una partida sin acabarla (PORTADA, el
anfitrión se va, el anfitrión vuelve al vestíbulo): para el combate, cierra la presentación del
jefe si estaba a medias, cierra selectores y paneles, limpia los efectos y pausa. Después
`_ir_al_menu` abre la portada (o el vestíbulo online, si la sala sigue abierta).

## El cuelgue de la 2.6

**Qué se vio.** En la 2.6 alguien vio el juego quedarse parado. No hay pasos para repetirlo. Se
pusieron dos redes de seguridad:

- Un temporizador que cerraba la presentación del jefe medio segundo después de su duración,
  por si `_process` dejaba de correr.
- Al cruzar una puerta, esperar "lo primero de" el fundido o un temporizador de 0,5 s
  (`Juego.primero_de`), por si el fundido se quedaba pausado.

**Qué se ha comprobado.** Se quitaron las dos redes y se jugaron 20 partidas con el bot
(`tests/bot.gd`) en cuatro modos (normal, invencible, desfile y pareja), con la presentación
activada y la opción `caos=1`, que pausa y reanuda al azar: en cada fotograma, con probabilidad
0,5 mientras se cruza una puerta, 0,05 mientras sale la presentación y 0,002 el resto del tiempo. En
total hubo 766 pausas al cruzar una puerta, 81 durante la presentación y unas 1400 más en otros
momentos. **Ninguna partida se quedó parada.** La única que no terminó fue por el propio bot: con
el menú de pausa abierto pulsaba el botón A del J2 y elegía PORTADA. Ya no pasa: el bot no toca
nada mientras dura su pausa.

Además, en el código de entonces:

- El fundido de la puerta no se podía quedar pausado: lo crea `main.gd`, que es
  `PROCESS_MODE_ALWAYS`, y los tweens siguen el modo del nodo que los crea.
- La espera de la presentación siempre ha estado protegida: si está desactivada o el jefe no tiene
  sprite, ni se lanza ni se espera.

**Lo que sí estaba mal, y se ha arreglado.** Hay dos cosas que se parecen a un cuelgue, y las dos
tienen una prueba en `prueba_cinematica` que falla con el código de la 2.7:

1. La presentación medía su tiempo con el del juego. Con cámara lenta o una parada de golpe
   (`Engine.time_scale` bajo), un segundo y medio podía estirarse a muchos. Ahora lleva su propio
   reloj y dura lo mismo siempre.
2. Salir de la partida (PORTADA, el final) con la presentación a medias la dejaba en pantalla
   tapando el menú, y se comía la primera tecla. Ahora `_parar_combate` la cierra.

**Cómo ha quedado.** Sin redes, y con el mismo caos: 20 partidas más, con 984 pausas al
cruzar una puerta, 78 durante la presentación y unas 1.550 más en otros momentos. Acabaron 19. La
otra llegó al límite de 5 minutos por sala que pone el bot, en una pelea del desfile con una sola
carta de ataque. El jefe estaba a 6 de 5.519 de vida, así que la pelea iba: las cartas
disparaban, y por tanto la presentación había terminado.

Lo que cambia en el código:

- La presentación termina sola, siempre en su tiempo.
- `_empezar_jefe` solo la espera si de verdad está en curso, y al volver comprueba que sigue
  siendo la misma pelea.
- El cambio de sala lo marca un temporizador del árbol, no una animación.

`Juego.primero_de` y su clase `SignalRace` se han ido con la segunda red.

**Si vuelve a pasar,** hace falta, en este orden:

1. Qué se estaba haciendo: modo, piso, sala, si era la entrada de un jefe, si se pausó o se
   cambió de ventana.
2. El `partida.sav` de ese momento (está en `user://`, ver
   [pruebas.md](pruebas.md#aislamiento)). Con él se entra en la misma sala.
3. La salida de la consola, abriendo el juego desde un terminal.

Con eso, el bot puede repetir la sala con la misma semilla (`semilla=N caos=1 cinematica=1`).
