# La Casa Siempre Gana · documentación técnica

El README de la raíz es el de los jugadores. Este es el del código: cómo está montado el juego,
por qué, cómo se prueba y cómo se publica. Está pensado para alguien que llega al proyecto sin
haberlo visto (o para el que lo escribió, seis meses después).

| Documento | Qué cuenta |
|-----------|------------|
| [arquitectura.md](arquitectura.md) | Los módulos, quién llama a quién, las decisiones de diseño y su porqué, y la deuda técnica |
| [ciclo.md](ciclo.md) | La máquina de estados de una partida: menú, selección, pisos, salas, jefe, recompensa y final |
| [red.md](red.md) | El cooperativo online: cliente ↔ relé ↔ cliente, formato de los paquetes y reconexión |
| [pruebas.md](pruebas.md) | Qué cubre cada una de las pruebas, cómo se aíslan y cómo se lanzan |
| [../balance.md](../balance.md) | Las constantes de juego que importan y por qué valen lo que valen |
| [../steam.md](../steam.md) | Steam: GodotSteam, los logros, el guardado en la nube y la Steam Deck |

## En una frase

Un roguelike de acción (*bullet heaven* con cartas) hecho en Godot 4.7 con GDScript: el jugador
pone cartas en una fila, la fila se resuelve como una mano de póker cada pocos segundos y dispara
sola, y él se dedica a esquivar. Cinco pisos de salas generadas, un jefe por piso, cooperativo
local y online, reto diario con tabla mundial.

## Pila

| Pieza | Qué es |
|-------|--------|
| Motor | Godot 4.7, renderer *Compatibility* (OpenGL ES 3 / WebGL 2) para que vaya igual en el navegador, el móvil y el escritorio |
| Lenguaje | GDScript con tipos, sin C#: así exporta a Web sin más |
| Resolución | 640×360 lógicos, escalado entero (`stretch/scale_mode="integer"`) para que el pixel art no se emborrone |
| Gráficos y sonido | Generados por código: `tools/generar_sprites.py` y `tools/generar_sonidos.py` (Python, sin muestras ni packs externos) |
| Tabla mundial y cuentas | Supabase (PostgreSQL + PostgREST + GoTrue). Ver [`servidor/README.md`](../../servidor/README.md) |
| Cooperativo online | Un relé WebSocket propio en Bun/TypeScript (`servidor/rele/`), desplegado en Cloud Run |
| Estilo | `gdlint` (gdtoolkit 4) sin avisos en `scripts/`, configuración en `gdlintrc` |

## Carpetas

```
scenes/          main.tscn (la partida entera) y player.tscn. El resto de la interfaz se crea por código.
scripts/         todo el juego (un archivo por clase; los jefes en scripts/jefes/, los idiomas en scripts/idiomas/)
shaders/         el posproceso (viñeta, fiebre, al límite) y el contorno de raros y élites
assets/          sprites, fuente y sonidos YA generados (los fuentes son los scripts de tools/)
tests/           pruebas automáticas, el bot que juega partidas y los scripts de capturas y tráiler
tools/           generadores de gráficos y sonidos, y el comprobador de traducciones
servidor/        esquema SQL de Supabase y el relé del cooperativo online
docs/            estado del proyecto, balance y esta documentación
builds/          lo exportado (no va al repositorio)
media/           material de las tiendas (capturas, cápsulas de Steam, tráiler)
```

## Abrir y jugar

1. Godot 4.7 normal (no la versión .NET).
2. Importar `project.godot` y F5.

Sin `online.cfg` en la raíz el juego funciona entero sin red: no aparecen ni la tabla mundial
ni las cuentas, y no se hace ni una petición. Para el cooperativo online basta con la sección
`[multijugador]` de `multijugador.cfg`, que sí está en el repositorio. Para la tabla mundial hay
que copiar `online.ejemplo.cfg` a `online.cfg` y rellenarlo (ver `servidor/README.md`).
**`online.cfg` lleva el secreto de las firmas y nunca va al repositorio** (está en `.gitignore`).

## Pruebas

```sh
GODOT=/ruta/a/godot tests/correr_pruebas.sh                  # las 27 de la batería estándar, en paralelo (~10 s)
GODOT=/ruta/a/godot tests/correr_pruebas.sh prueba_bote      # una sola
GODOT=/ruta/a/godot tests/correr_pruebas.sh --integracion    # y además el cooperativo online de verdad
godot --headless --fixed-fps 60 --path . -s res://tests/bot.gd -- modo=normal partidas=20
```

Si el proyecto tiene clases nuevas (`class_name`), antes hay que importarlo una vez
(`godot --headless --path . --import`) para que Godot las registre. Todo lo demás, en
[pruebas.md](pruebas.md).

## Estilo

```sh
pip install "gdtoolkit==4.*"
gdlint scripts/
```

Cero avisos. La configuración (`gdlintrc`) es la de gdtoolkit salvo el largo de línea (120, con el
tabulador contando 4). Las excepciones están marcadas en el propio código con su motivo: las
tablas de traducciones, dos claves de traducción que no caben en una línea y el tamaño de
`Juego`, `main.gd`, `jugo.gd` y `pareja.gd` (ver la deuda técnica en
[arquitectura.md](arquitectura.md#deuda-técnica)).

Convenciones del código: todo en español (nombres, comentarios, mensajes de commit); los textos
que ve el jugador pasan por `Idioma.t("TEXTO EN ESPAÑOL")`, que hace de clave; un solo autoload
(`Juego`); nada de escenas para la interfaz (se crea por código).

## Traducciones

El español es el texto original y la clave. `scripts/idioma.gd` tiene la tabla del inglés y
`scripts/idiomas/<código>.gd` las de portugués, francés, alemán, italiano y ruso. Si a un idioma le
falta un texto, se ve en inglés; si tampoco está en inglés, en español.

```sh
python3 tools/faltan_traducciones.py    # qué le falta a cada idioma
```

`prueba_combo` busca en el código todas las llamadas `Idioma.t("...")` y avisa si alguna no está
en la tabla del inglés; `prueba_idiomas` comprueba que todos los idiomas tienen los mismos textos
que el inglés, los mismos `%d`/`%s` y glifos en la fuente.

Las fuentes pixel (`assets/fuente/pixel.fnt` y `pixel2.fnt`) salen de `tools/generar_sprites.py`
(`GLIFOS`, `ACENTOS` y `MARCAS`) y tienen el alfabeto latino y el cirílico, solo en mayúsculas:
las minúsculas usan el mismo dibujo. Un idioma con otro alfabeto (el chino, por ejemplo) necesita
otra fuente; estas letras de 5 píxeles no dan para él.

## Exportar

Los presets están en `export_presets.cfg`: **Web**, **Windows**, **Linux** y **Android**. Cada
uno lleva dentro `online.cfg` y `multijugador.cfg` (filtro `include_filter`) y deja fuera
`tests/`, `tools/`, `media/` y `builds/`.

```sh
godot --headless --path . --export-release "Web" builds/web/index.html
godot --headless --path . --export-release "Windows" builds/windows/LaCasaSiempreGana.exe
godot --headless --path . --export-release "Linux" builds/linux/LaCasaSiempreGana.x86_64
godot --headless --path . --export-release "Android" builds/android/LaCasaSiempreGana.apk
```

- Hacen falta las plantillas de exportación de la 4.7 (Editor → Gestionar plantillas).
- Linux y Windows llevan el `.pck` dentro del ejecutable (`embed_pck`): un solo archivo.
- Android firma con un keystore que **no** está en el repositorio (`*.keystore` en `.gitignore`):
  se configura en Editor → Ajustes del editor → Exportar → Android, o con las variables
  `GODOT_ANDROID_KEYSTORE_RELEASE_*`.
- Windows lleva el icono `icon.ico` (sale de `icon.png` con `python3 tools/generar_icono.py`) y
  la versión en las propiedades del `.exe` (`application/file_version` y `product_version`).
- Cada versión sube `version/name` y `version/code` en los presets, las dos versiones de
  Windows, `Online.VERSION` si cambia algo que afecte a la tabla mundial y `Red.VERSION` si
  cambia algo del cooperativo online.

Para itch.io se suben tres zips (web, windows y linux). Antes de publicar una versión que cambie
el reto diario, el servidor tiene que aceptarla: ver "Nueva versión del juego" en
`servidor/README.md`.

## Servidores

| Qué | Dónde | Cómo se prueba sin él |
|-----|-------|-----------------------|
| Tabla mundial, cuentas, retos | Supabase, proyecto propio. Esquema en `servidor/esquema.sql` | `tests/servidor_falso.py` hace de Supabase en localhost para `prueba_online`; `tests/prueba_sql.py` prueba el SQL contra un PostgreSQL local |
| Relé del cooperativo online | `servidor/rele/servidor.ts` en Cloud Run (una sola instancia: todo vive en memoria) | `tests/prueba_pareja.sh` lo arranca en local con dos juegos; `bun test` en `servidor/rele/` |
