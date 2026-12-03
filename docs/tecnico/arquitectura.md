# Arquitectura

Cómo está repartido el juego en módulos, quién depende de quién, qué decisiones de diseño se
tomaron y por qué, y qué deuda técnica queda. Los nombres de archivo son de `scripts/` salvo que
se diga otra cosa.

## Vista de pájaro

El juego es una sola escena (`scenes/main.tscn`, guion `main.gd`) más un autoload (`Juego`).
`main.gd` hace de director de orquesta: crea por código las pantallas y los servicios, recibe
las señales de todos y decide qué pasa después. La lógica de verdad vive en módulos pequeños
que no se conocen entre sí más de lo imprescindible.

```mermaid
flowchart TB
    subgraph Global["Estado global"]
        Juego["<b>Juego</b> (autoload)<br/>la partida en curso, ajustes,<br/>logros, azar con semilla"]
        Progreso["<b>Progreso</b><br/>desbloqueos entre partidas<br/>(progreso.cfg)"]
        Guardado["<b>Guardado</b><br/>partida.sav al entrar en cada sala"]
    end

    subgraph Datos["Datos (solo constantes y consultas)"]
        CartasDB & ObjetosDB & PersonajesDB & LogrosDB & FrasesDB
    end

    Main["<b>main.gd</b><br/>orquesta la partida: pisos, salas,<br/>combate, tienda, eventos, jefe, final"]

    subgraph Combate["Combate"]
        Motor["<b>MotorCartas</b><br/>el ciclo de la fila"]
        Combo["<b>Combo</b><br/>función pura:<br/>fila → plan de ataque"]
        Ataques["<b>Ataques</b><br/>balas, rayos, minas, cuchillas"]
        Horda["<b>Horda</b><br/>enemigos sin físicas,<br/>rejilla espacial"]
        Enemigo["Enemigo · Jefe · jefes/*"]
        Player["<b>Player</b><br/>movimiento, voltereta, órdago"]
    end

    subgraph Mundo["Mapa y dificultad"]
        Generador["<b>GeneradorMazmorra</b><br/>el mapa del piso"]
        Director["<b>Director</b><br/>reparto de oleadas y presión"]
        Sala["<b>Sala</b><br/>dibujo y paredes"]
    end

    subgraph Sensacion["Sensación (no cambia la partida)"]
        Jugo["<b>Jugo</b> + Ambiente<br/>paradas, sacudidas, partículas"]
        Sonido["<b>Sonido</b><br/>voces con prioridad, música"]
        Cine["CinematicaJefe"]
    end

    subgraph Interfaz["Interfaz (todo por código)"]
        Hud & BarraCartas & Menu & Seleccion & Pantallas["Selector, Pantalla, paneles,<br/>colección, logros, reto, cuenta, sala"]
    end

    subgraph Red_["En línea"]
        Online["<b>Online</b><br/>tabla mundial (Supabase REST)"]
        Pareja["<b>Pareja</b><br/>protocolo del cooperativo"]
        Red["<b>Red</b><br/>WebSocket al relé"]
        Espejo["<b>Espejo</b><br/>copia del mundo al invitado"]
        Plataforma["<b>Plataforma</b><br/>Steam: logros, superposición, teclado de la Deck"]
    end

    Entrada["<b>Mando</b> · <b>Teclas</b> · <b>Idioma</b><br/>entrada y traducciones (estáticos)"]

    Main --> Juego
    Main --> Generador & Director & Sala
    Main --> Horda & Ataques & Motor & Player
    Main --> Jugo & Sonido & Cine
    Main --> Hud & BarraCartas & Menu & Seleccion & Pantallas
    Main --> Online & Pareja & Plataforma
    Motor --> Combo
    Motor --> Ataques
    Combo --> CartasDB
    Ataques --> Horda
    Horda --> Enemigo
    Horda --> Player
    Pareja --> Red
    Pareja --> Espejo
    Juego --> Progreso
    Juego --> Datos
    Main --> Guardado
```

Las flechas son "usa a". Lo que no sale para no ensuciar el dibujo: casi todos los módulos leen
`Juego` (las estadísticas del jugador, el piso, los ajustes), y todos los textos pasan por
`Idioma.t()`.

## Responsabilidades

| Módulo | Archivo | Qué hace | Qué NO hace |
|--------|---------|----------|-------------|
| Juego | `juego.gd` (autoload) | El estado de la partida (vida, oro, cartas, objetos, estadísticas, piso, modo), los ajustes, los logros y el azar con semilla. Es la fachada que usa todo lo demás | No sabe nada de la escena: se puede probar sin abrir el juego (`prueba_inventarios`) |
| Progreso | `progreso.gd` | Lo que sobrevive entre partidas: personajes, cartas y objetos abiertos, jefes vencidos, contadores, retos | No guarda la partida en curso (eso es `Guardado`) |
| main.gd | `main.gd` | Orquesta: genera el piso, entra en salas, lanza oleadas y jefes, reparte botín, abre paneles y pantallas, acaba la partida | No calcula combos, no mueve enemigos, no pinta efectos |
| Combo | `combo.gd` | Convierte una fila de cartas en un plan: qué ataques salen, con qué daño y qué aporta cada carta al total | No toca la escena ni el estado: recibe la fila y un contexto y devuelve un diccionario |
| MotorCartas | `motor_cartas.gd` | Cada ciclo (0,62 s de base) pide el plan a `Combo` y ejecuta las cartas una a una | No decide nada del combo |
| Ataques | `ataques.gd` | Convierte cada ataque del plan en proyectiles, rayos, cuchillas, minas y explosiones | No sabe qué carta lo ha pedido |
| Horda | `horda.gd` | Mueve a todos los enemigos, los separa, mira el contacto con los jugadores y responde "¿quién hay cerca de aquí?" | No usa el motor de físicas |
| Enemigo, Jefe | `enemigo.gd`, `jefe.gd`, `jefes/*.gd` | El comportamiento de cada tipo (decide hacia dónde ir) y de cada jefe (patrones de balas) | No se mueven solos: la horda los mueve |
| Player | `player.gd` | Movimiento, voltereta, órdago, golpes recibidos | |
| GeneradorMazmorra | `generador_mazmorra.gd` | El mapa del piso en una cuadrícula, en forma de árbol, y dónde van las salas especiales | |
| Director | `director.gd` | La dificultad procedural: cómo se reparte el presupuesto de cada sala en oleadas y la "presión" según cómo juegas | |
| Jugo, Ambiente | `jugo.gd`, `ambiente.gd` | Todo lo que hace que un golpe se note: paradas, sacudidas, partículas, luces, sombras, posproceso | Nunca cambia la partida: si se quita, el juego es el mismo |
| Sonido | `sonido.gd` | Efectos con prioridades y techo de volumen, música con capas que se aceleran (tres pistas de piso y dos de jefe, una por piso), salir sin dejar sonidos a medias | Todo sale de `tools/generar_sonidos.py` |
| Online | `online.gd` | La tabla mundial y las cuentas contra Supabase, por RPC firmadas | Nunca bloquea el juego: todo por señales y con tiempo máximo |
| Plataforma | `plataforma.gd` | Steam con GodotSteam: logros, pausa con la superposición y el teclado de la Deck ([steam.md](../steam.md)) | Sin el singleton `Steam` no hace nada |
| Red, Pareja, Espejo | `red.gd`, `pareja.gd`, `espejo.gd` | El cooperativo online. Ver [red.md](red.md) | |
| Mando | `mando.gd` | Cómo se lee el mando: la zona muerta, los botones de los menús, si se está usando el mando y la vibración | |
| Teclas | `teclas.gd` | Las teclas y los botones de jugar, que el jugador cambia en Opciones → Controles; se guardan en `ajustes.cfg` | Con el teclado repartido entre dos jugadores, cada mitad tiene sus teclas fijas |
| Idioma | `idioma.gd`, `idiomas/*.gd` | Las traducciones; el texto en español es la clave | |

## Decisiones de diseño y por qué

### Un solo autoload

`Juego` es el único autoload. Todo lo demás que "hay uno solo" es:

- una clase con miembros estáticos (`Progreso`, `Mando`, `Teclas`, `Idioma`, las bases de datos), o
- un nodo que crea `main.gd` por código y guarda en una variable (`Online`, `Red`, `Pareja`,
  `Sonido`, `Jugo`), con un `static var _yo` cuando hace falta llamarlo desde cualquier sitio
  (`Sonido.tocar("disparo")`).

**Por qué.** Cada autoload es estado global que vive desde el arranque y que cualquiera puede
tocar. Con uno solo, lo global es exactamente "la partida en curso" y queda claro dónde mirar. Los
servicios creados por `main.gd` nacen y mueren con la escena, así que cada prueba puede crear
la escena entera, usarla y tirarla sin arrastrar estado de la anterior. Hay además una razón
práctica: los scripts que se lanzan con `godot -s` (las pruebas) se compilan **antes** de que
existan los autoloads, así que una prueba no puede nombrar ninguna clase que use `Juego`; con un
solo autoload, la regla es fácil de seguir (las pruebas cargan esas clases con `load()`).

**Lo que cuesta.** `Juego` ha crecido hasta 1.200 líneas y más de cien funciones (ver la deuda
técnica).

### Hordas sin físicas, con rejilla espacial

Los enemigos son `Sprite2D`, no cuerpos físicos. `Horda` los mueve a mano en cada fotograma de
física y, antes de nada, los reparte en una rejilla de celdas de 32 píxeles (un diccionario
celda → enemigos que se rehace cada fotograma). Las preguntas "¿quién hay en este radio?"
(explosiones, contacto, minas) y "¿cuáles son los N más cercanos?" (rayos que apuntan solos)
solo miran las celdas que tocan, no los cien enemigos.

**Por qué.** El juego tiene que ir fluido en el navegador con más de cien enemigos y cientos de
balas. Con `CharacterBody2D` y el motor de físicas, cada enemigo es un cuerpo con su forma y sus
colisiones, y en WebAssembly (un solo hilo) eso va a tirones. Lo que hace falta en realidad es
muy poco: separarlos un poco entre sí, que no atraviesen las paredes de la sala (rectángulos
fijos) y saber cuándo tocan al jugador. Eso, a mano y con la rejilla, cuesta casi nada. El
jugador sí es un `CharacterBody2D`: es uno solo y así se desliza bien por las paredes.

### El combo como función pura

`Combo.resolver(fila, contexto)` recibe la fila de cartas y un diccionario con lo que importa del
jugador (estadísticas, fiebre, racha...) y devuelve el plan del ciclo: los ataques que salen, su
daño, y lo que aporta cada carta al total, paso a paso. No toca la escena ni el estado.

**Por qué.** Las reglas de las cartas son lo más delicado del juego (modificadores que gasta el
siguiente ataque, multiplicadores que solo afectan a lo de su izquierda, manos de póker...).
Siendo una función pura:

- se prueban sin abrir el juego (`prueba_combo` comprueba las reglas sin crear ni un nodo);
- la barra de cartas enseña el desglose "+5, x2" con el mismo plan que se ejecuta, así que lo
  que se ve es siempre lo que pasa;
- el reto diario y el cooperativo online no se descuadran: el mismo plan sale igual en todas
  partes.

`MotorCartas` es la parte "impura": pide el plan, lo ejecuta carta a carta con su ritmo y
emite las señales que pinta la barra.

### Relé en vez de P2P

El cooperativo online pasa por un relé (`servidor/rele/servidor.ts`, ~330 líneas de Bun) que
junta a dos jugadores con un código de 4 letras y reenvía lo que manda uno al otro sin
entenderlo. La partida la lleva entera el anfitrión; el invitado ve una copia ("espejo") y
manda peticiones.

**Por qué no P2P.**

- **NAT.** Entre dos casas, lo normal es que ninguno de los dos pueda recibir conexiones. P2P
  necesita STUN para descubrir direcciones y, cuando falla (NAT simétrico, redes de móvil,
  universidades), un servidor TURN que reenvíe igualmente. El relé es ese TURN, pero de 330
  líneas y sin negociación.
- **Navegador.** La versión web solo puede abrir WebSockets o WebRTC. WebRTC en Godot web
  funciona, pero hace falta señalización (otro servidor) y su comportamiento cambia entre
  navegadores. Un WebSocket a un relé funciona igual en web, escritorio y Android.
- **Simplicidad.** El relé no sabe nada del juego: no hay que actualizarlo con cada versión
  (la versión la comprueba él al unir, pero solo compara textos). Guarda el sitio 25 s a quien
  se le corta la conexión, que es lo que permite volver a la partida.

**Lo que cuesta.** Un salto más de latencia (cliente → relé → cliente) y un servidor que
mantener (está en Cloud Run, en Madrid, con una sola instancia porque las salas viven en memoria).
Como el invitado mueve a su propio jugador en local, el retraso solo se nota en lo que hace el
mundo, no en el control. El juego mide el retraso con un eco cada 5 s y lo enseña en el vestíbulo.

### Anfitrión con autoridad y espejo, no *lockstep*

Ver [red.md](red.md). En resumen: el invitado no simula nada. El anfitrión le manda 20 veces por
segundo lo que ha cambiado de lo que se ve (posición y fotograma de cada nodo), los sonidos y
efectos, y el estado. Con cientos de balas y un generador de azar compartido, el *lockstep*
(los dos simulan lo mismo con las mismas entradas) se habría descuadrado con el primer
número de coma flotante distinto entre plataformas.

### La interfaz por código, sin escenas

Solo hay dos escenas (`main.tscn` y `player.tscn`). Los menús, paneles y pantallas son
`Control` que se pintan en `_draw()` y crean sus nodos en `_ready()`.

**Por qué.** El juego es pixel art a 640×360 con una fuente de mapa de bits: casi todo es texto en
posiciones exactas. Pintado en `_draw()` se controla píxel a píxel, se ve igual en todas
partes y se puede revisar en un diff (una escena `.tscn` cambia por cualquier cosa). Además las
pruebas pueden crear cualquier pantalla con `.new()`.

### Gráficos y sonido generados

Los sprites salen de `tools/generar_sprites.py` (dibujos en texto y reglas de color sobre una
paleta) y los sonidos y la música de `tools/generar_sonidos.py` (síntesis, sin muestras).

**Por qué.** Coherencia (una paleta, un estilo), licencias limpias (nada de terceros) y
poder cambiarlo todo de golpe: si cambia la paleta, se relanza el script.

### Azar con semilla y etiqueta

Todo lo que tiene que salir igual para todos en el reto diario (el mapa, las oleadas, las tiendas,
los cofres) sale de `Juego.azar_para(semilla_de_la_sala, "etiqueta")`: un generador nuevo por
cada cosa, sembrado con la semilla de la sala y el nombre de lo que se tira. El azar del combate
(críticos, monedas) va aparte (`Juego.azar_combate`).

**Por qué.** Si todo saliera de un único generador, comprar una carta más en la tienda (una
tirada más) cambiaría todo lo que viene después, y el reto dejaría de ser igual para todos. Con
una tirada por etiqueta, lo que haces en una sala no cambia lo que hay en la siguiente
(`prueba_diario` lo comprueba jugando la misma semilla de dos maneras).

### Partículas sin nodos

Chispas, casquillos, trozos y humo no son nodos: viven en listas y cada capa las pinta de golpe
en un `_draw()` con un tope por capa. Un nodo por partícula serían miles de nodos entrando y
saliendo del árbol por segundo, que en el navegador se nota.

## Deuda técnica

Lo que se sabe que está peor de lo que debería, por orden de cuánto molesta:

1. **`main.gd` tiene ~3.000 líneas.** Hace de todo: combate, tienda, eventos, sala de apuestas,
   bote, cooperativo local... Las secciones están separadas con comentarios
   (`# ---- tienda`, `# ---- el Bote`...), y cada una podría ser un nodo hijo con su script
   (`Tienda`, `SalaApuestas`, `Bote`). No se ha hecho porque comparten mucho estado de la sala
   (`actual`, `jugadores`, `_recogibles`) y las pruebas llaman a sus funciones privadas. Lleva
   la excepción `max-file-lines` y `max-public-methods` de gdlint.
2. **`Juego` tiene más de cien funciones.** Mezcla la partida, los ajustes, los logros y las
   estadísticas del cooperativo. Los ajustes (`volumen_*`, `sacudida`, `idioma`...) podrían ir a
   una clase `Ajustes` estática, como `Progreso`. Lleva las mismas excepciones.
3. **`pareja.gd` (~1.000 líneas)** tiene el protocolo entero del cooperativo online, del lado del
   anfitrión y del invitado. Se podría partir en dos (`ParejaAnfitrion` y `ParejaInvitado`)
   con lo común en `Pareja`.
4. **Las pruebas tocan funciones privadas** (`m._menu`, `m._cruzar_puerta`...). Es cómodo y da
   pruebas muy precisas, pero cualquier cambio de nombre rompe pruebas. La alternativa sería una
   pequeña API "para pruebas" en `main.gd`.
5. **Duplicados pequeños:** la lista de botones con ratón y teclado está escrita dos veces (menú
   y vestíbulo online) con diferencias; `Dinamita` y `Mina` comparten `estallar()`.

Ya no está en la lista: las dos redes de seguridad de la 2.6 y la 2.7 (un temporizador que
cerraba la presentación del jefe pasara lo que pasara y otro al cruzar una puerta). Se han
quitado y se ha arreglado lo que sí estaba mal; el diagnóstico está en
[ciclo.md](ciclo.md#el-cuelgue-de-la-26).
