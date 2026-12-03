# El cooperativo online

Dos jugadores, cada uno en su casa, juegan la misma partida. Este documento cuenta quién
habla con quién, qué se mandan, en qué formato y qué pasa cuando se corta la conexión.

Piezas:

| Pieza | Dónde | Qué hace |
|-------|-------|----------|
| Relé | `servidor/rele/servidor.ts` (Bun, Cloud Run) | Junta a dos jugadores con un código y reenvía lo que manda uno al otro. No entiende la partida |
| Red | `scripts/red.gd` | El cable: la conexión WebSocket, las órdenes de sala, empaquetar y desempaquetar, volver tras un corte |
| Pareja | `scripts/pareja.gd` | El protocolo: qué le cuenta el anfitrión al invitado y qué le pide el invitado al anfitrión |
| Espejo | `scripts/espejo.gd` | La copia del mundo: del anfitrión salen los cambios de los nodos visibles y el invitado los reproduce con nodos de pega |

## Quién manda

La partida es la del cooperativo **local** y la lleva entera el **anfitrión**: su `Juego`, su
horda, sus cartas. El jugador 2 de esa partida es un muñeco que se pone donde dice el invitado.

El **invitado** no simula nada del mundo. Mueve a su propio jugador en local (así el control
responde al instante, sin esperar a la red) y todo lo demás lo ve "en espejo". Lo que hace que
cambie la partida (rodar, volcar una mesa, comprar, elegir carta, tocar un panel) viaja como
**petición** y el anfitrión decide. Si algo de lo que llega no cuadra (una sala que ya no es la
suya, un índice fuera de rango, un tipo que no toca), se ignora: nunca se rompe.

```mermaid
flowchart LR
    subgraph A["Anfitrión (simula todo)"]
        AJ["Juego, horda, cartas,<br/>jefes, tienda..."]
        AP["Pareja"]
        AE["Espejo.capturar()"]
        AR["Red"]
    end
    subgraph R["Relé (Cloud Run)"]
        RS["sala K7QF<br/>asiento 0 ↔ asiento 1"]
    end
    subgraph I["Invitado (solo pinta)"]
        IR["Red"]
        IP["Pareja"]
        IE["Espejo.aplicar()"]
        IY["su jugador,<br/>movido en local"]
    end
    AJ --> AE --> AP --> AR
    AR -- "A_TIC 20/s<br/>(binario)" --> RS
    RS -- "tal cual" --> IR --> IP --> IE
    IY --> IP
    IP -- "I_YO 30/s, peticiones" --> IR
    IR --> RS
    RS --> AR
    AR --> AP --> AJ
```

## Una partida, de principio a fin

```mermaid
sequenceDiagram
    autonumber
    participant A as Anfitrión
    participant R as Relé
    participant I as Invitado
    A->>R: {"t":"crear","nombre":"ANA","version":"2.2-5"}
    R-->>A: {"t":"sala","codigo":"K7QF","llave":"…"}
    Note over A: enseña el código K7QF
    I->>R: {"t":"unirse","codigo":"K7QF","nombre":"LUIS","version":"2.2-5"}
    R-->>I: {"t":"unido","codigo":"K7QF","nombre":"ANA","llave":"…"}
    R-->>A: {"t":"entra","nombre":"LUIS"}
    I->>R: [I_PERSONAJE, "crupier"]
    R->>A: (reenvío)
    A->>R: [A_VESTIBULO, {fase}]
    R->>I: (reenvío)
    Note over A: elige personaje, mesa y modo
    A->>R: [A_EMPEZAR, juego completo, nombres]
    R->>I: (reenvío)
    loop cada sala
        A->>R: [A_SALA, n_sala, pos, salas, venimos, p1, p2, piso]
        R->>I: (reenvío)
        par 20 veces por segundo
            A->>R: [A_TIC, n_sala, jugadores, espejo, eventos, estado, jefe]
            R->>I: (reenvío)
        and 30 veces por segundo
            I->>R: [I_YO, n_sala, pos, dir, ratón]
            R->>A: (reenvío)
        and cuando toca
            I->>R: [I_RODAR / I_ACCION / I_ELEGIR / ...]
            R->>A: (reenvío)
        end
    end
    A->>R: [A_FIN, gano]
    R->>I: (reenvío)
    A->>R: {"t":"eco","n":…} cada 5 s
    R-->>A: {"t":"eco","n":…}
```

## Formato de los mensajes

Hay dos clases de mensaje en el mismo WebSocket:

- **Órdenes de sala**: texto JSON, entre cada jugador y el relé. El relé las entiende.
- **Mensajes de la partida**: binario, de un jugador al otro. El relé no los abre.

### Órdenes de sala (JSON)

| Sentido | Orden | Cuándo |
|---------|-------|--------|
| cliente → relé | `{"t":"crear","nombre","version"}` | Crear sala |
| | `{"t":"unirse","codigo","nombre","version"}` | Entrar en una sala con su código |
| | `{"t":"volver","codigo","llave"}` | Recuperar el sitio tras un corte |
| | `{"t":"salir"}` | Irse a propósito (el relé no guarda el sitio) |
| | `{"t":"eco","n"}` | Cada 5 s: mantiene viva la conexión y mide el retraso |
| relé → cliente | `{"t":"sala","codigo","llave"}` | Al que crea |
| | `{"t":"unido","codigo","nombre","llave"}` | Al que se une |
| | `{"t":"entra","nombre"}` | Al anfitrión, cuando entra el invitado |
| | `{"t":"espera"}` / `{"t":"vuelve"}` | El otro se ha quedado sin conexión / ha vuelto |
| | `{"t":"vuelto","solo"}` | Al que vuelve (`solo`: el otro no está ahora) |
| | `{"t":"sale"}` | El otro se ha ido del todo |
| | `{"t":"error","motivo"}` | `no_existe`, `llena`, `version`, `peticion`, `lleno` |

Los códigos son 4 letras de `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (sin 0/O ni 1/I/L: se dictan de
viva voz). La `llave` es lo que permite volver al mismo asiento tras un corte. Solo se unen dos
juegos con la misma `Red.VERSION`.

### Mensajes de la partida (binario)

Cada mensaje es un `Array` de GDScript (`[tipo, datos...]`) serializado con `var_to_bytes`, **sin
objetos** (solo números, textos, vectores, arrays y diccionarios), con un byte delante:

```
byte 0 = 0  →  var_to_bytes(m) tal cual                         (mensajes de menos de 200 bytes)
byte 0 = 1  →  u32 tamaño original  +  zstd(var_to_bytes(m))     (el resto)
```

Al recibir, `Red.desempaquetar()` rechaza lo que no tiene sentido: tamaño declarado mayor que el
tope (4 MB descomprimido; 16 KB si viene del invitado, que solo manda peticiones), descompresión
que no da el tamaño declarado, o algo que no es un `Array` que empieza por un entero. Se
deserializa con `bytes_to_var` (que no crea objetos), así que un mensaje malicioso no puede
ejecutar nada.

Tipos (constantes en `pareja.gd`):

| Del anfitrión | Contenido | Frecuencia |
|---------------|-----------|------------|
| `A_VESTIBULO` (1) | `{fase}`: en qué paso del vestíbulo está | Al cambiar |
| `A_EMPEZAR` (2) | El estado completo de `Juego` y los nombres | Al empezar |
| `A_SALA` (3) | Número de sala, posición, el mapa del piso, por dónde se entra, posiciones de los dos, piso | Al cambiar de sala (y al rehacerlo todo) |
| `A_TIC` (4) | Jugadores, cambios del espejo, eventos de la cola (sonidos, efectos, carteles...), cambios del estado | 20 por segundo |
| `A_FIN` (5) | Si se ha ganado | Al acabar |
| `A_PORTADA` (6) | El anfitrión ha vuelto al vestíbulo | Al salir de la partida |

| Del invitado | Contenido | Frecuencia |
|--------------|-----------|------------|
| `I_YO` (20) | Sala, posición, dirección y ratón | 30 por segundo |
| `I_RODAR` (21) | Dirección de la voltereta | Al rodar |
| `I_ACCION` (22) | `"interactuar"` u `"ordago"` | Al pulsar |
| `I_ELEGIR` (23) | La carta elegida (o `""` para saltar) | En el selector |
| `I_SUSTITUIR` (24) | La ranura a cambiar (o -1) | Con la fila llena |
| `I_TECLA` / `I_RATON` (25/26) | Teclas y clics en paneles que maneja él | En paneles |
| `I_PAUSA` (27) | Pausa o sigue | Al pausar |
| `I_PERSONAJE` (28) | El personaje que elige | En el vestíbulo |
| `I_VOLCAR` (29) | Mesa y dirección | Al volcar una mesa |
| `I_COLA` (30) | Sus propios sonidos y efectos (los de su voltereta, por ejemplo) | Cuando hay |

### Qué viaja en el espejo

`Espejo.capturar()` recorre los nodos que se ven (horda, ataques, recogibles, efectos) y
saca solo lo que ha cambiado desde el último tic:

- nodos nuevos o con otra pinta (textura, color, escala): todo lo necesario para dibujarlos;
- nodos que se han movido: id, posición y fotograma, empaquetados en 9 bytes;
- nodos que ya no están: su id.

El invitado aplica eso con nodos "de pega", sin lógica, que se dibujan igual. El estado
(`Juego`, puertas, mesas, avisos, paneles) va como un diccionario del que también solo viaja lo
que cambia (`_cambios(_estado())`).

Los efectos del jugo y los sonidos no se copian como nodos: cada vez que el anfitrión pide uno
(`Sonido.tocar`, `Jugo.sacudir`...), se apunta en `Red.cola` y viaja en el siguiente tic. Al
invitado le llegan con sus argumentos comprobados uno a uno (`Pareja.ARGS_FX`: tipo y rango),
así un mensaje raro no puede pedir una cámara lenta eterna ni un millón de partículas.

## Cortes y reconexión

```mermaid
stateDiagram-v2
    [*] --> APAGADO
    APAGADO --> CONECTANDO: crear / unirse
    CONECTANDO --> CONECTADO: WebSocket abierto
    CONECTANDO --> APAGADO: 10 s sin abrir (error "sin_conexion")
    CONECTADO --> EN_SALA: "sala" o "unido" (guarda la llave)
    CONECTADO --> APAGADO: "error" (no_existe, llena, version...)
    EN_SALA --> VOLVIENDO: socket cerrado o 12 s sin nada del relé
    VOLVIENDO --> VOLVIENDO: reintento cada 2 s con {"t":"volver", llave}
    VOLVIENDO --> EN_SALA: "vuelto"
    VOLVIENDO --> APAGADO: 20 s sin volver
    EN_SALA --> APAGADO: salir / "sale" (si soy el invitado)
```

- **Detectar el corte.** Un WebSocket puede quedarse medio abierto sin avisar. Por eso cada
  jugador manda un eco cada 5 s, y si en 12 s no llega nada del relé (ni el eco) se da la
  conexión por muerta y se cierra a mano.
- **Volver.** El relé guarda el asiento 25 s (`GRACIA_MS`) a quien se le corta sin decir
  "salir". El juego reintenta cada 2 s durante 20 s con su llave. Si vuelve antes de que el
  relé haya notado el corte (su conexión vieja sigue medio abierta), el relé suelta la vieja.
- **Mientras tanto.** Al otro le llega `"espera"` y la partida se pausa para los dos
  (`Pareja._llevar_pausa`), con un letrero.
- **Al volver.** Al otro le llega `"vuelve"`. El anfitrión no intenta averiguar qué se ha
  perdido: se lo cuenta todo otra vez (`_contarlo_todo()`: un `A_SALA` nuevo y, si está, el
  final). El invitado tira lo que tenía en el espejo y lo rehace.
- **Si se pierde un mensaje** (no cabía o falló el envío), `Red.falta_algo` se pone a `true` y
  el anfitrión hace lo mismo que tras un corte, como mucho una vez por segundo.
- **Si el corte es definitivo.** Si se va el invitado, el anfitrión sigue la partida en
  solitario. Si se va el anfitrión, el invitado vuelve al menú con un aviso (sin anfitrión no
  hay partida).

## Límites y protecciones del relé

| Límite | Valor | Por qué |
|--------|-------|---------|
| Tamaño de mensaje | 256 KB | El juego no manda nada de más de 240 KB (y comprime todo lo que pasa de 200 bytes) |
| Bytes por segundo y conexión | 400 KB | Muy por encima de lo que manda el juego: el espejo solo lleva lo que cambia |
| Órdenes de texto por segundo | 10 | El juego manda una cada 5 s (el eco) |
| Salas a la vez | 200 | Una sola instancia con todo en memoria |
| Sala sin invitado | 10 min | Se libera el código |
| Vida máxima de una sala | 6 h | |
| Conexión callada | 20 s | El juego manda eco cada 5 s |

Pasarse de las órdenes por segundo cierra la conexión con el código 1008. Todo esto se prueba en
`servidor/rele/servidor.test.ts` (`bun test`), y el cooperativo entero, con el relé de verdad y dos
juegos, en `tests/prueba_pareja.sh`.

## Versionado

`Red.VERSION` (ahora `2.2-5`) es "la versión del juego y, detrás, la de lo que se cuentan los dos
ordenadores". El relé solo junta dos juegos con la misma. Hay que subirla con cada cambio en
`pareja.gd` o `espejo.gd`, y con cualquier cambio de reglas que haga que dos juegos simulen
distinto (el invitado aplica parte de la lógica de su propio jugador).
