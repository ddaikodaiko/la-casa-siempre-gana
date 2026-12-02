# Balance del juego

Dónde viven los números y por qué valen lo que valen. Útil para ajustar la dificultad
sin tener que rastrear constantes por todo el código y para explicar en la memoria qué
criterios hemos seguido.

## Hordas y salas normales

`scripts/main.gd`

| Constante | Valor | Qué controla |
| --- | --- | --- |
| `VIDA_ENEMIGOS` | 0,85 | Multiplicador de vida base. Antes 0,66 (demasiado fácil). |
| `PRESUPUESTO_EXTRA` | 1,8 | Cuántos enemigos extra por sala respecto a la ronda 1. |
| `PRESUPUESTO_MAX` | 320 | Tope para que no se desborde el presupuesto en pisos altos. |
| `MAX_ENEMIGOS` | 105 | Tope duro en pantalla para que no suba la carga de CPU. |
| `PROPINA_BASE` + `PROPINA_POR_OLEADA` | 2,5 + 1,4 | Umbral de tiempo para dar propina por limpieza rápida. |
| `CADENA_VENTANA` + `CADENA_REMATE` | 0,6 s · 5 | Bajas rápidas en racha para "remate". |

## Jefes

`scripts/main.gd` (multiplicadores globales) + `scripts/jefes/*.gd` (sprites, patrones
de ataque y vida base por jefe).

| Constante | Valor | Qué controla |
| --- | --- | --- |
| `VIDA_JEFE_NORMAL` | 2,0 | Multiplicador de vida en modo normal. Antes 1,4. |
| `VIDA_JEFE_EXTREMO` | 3,0 | Modo extremo e imposible. |
| `VIDA_JEFE_DESFILE` | 1,4 | Más blandos porque son 13 seguidos. |
| `COOP_VIDA_JEFE` | 1,8 | Vida extra con J2 en pantalla. |

La vida base de cada jefe se calcula como
`(1 + (piso - 1) * 0,9) * (1,4 si mesa >= 4 else 1)` y luego se multiplica por los
coeficientes de arriba. Está en `main._empezar_jefe`.

Los patrones de ataque son constantes dentro de cada `scripts/jefes/<nombre>.gd` y están
nombradas por lo que hacen: `CADENCIA_RAFAGA`, `BALAS_POR_RONDA`, etc. Si hay que
rebalancear un jefe concreto, se toca ahí.

## Cooperativo

`scripts/main.gd`

| Constante | Valor | Qué controla |
| --- | --- | --- |
| `COOP_PRESUPUESTO` | 1,7 | Más enemigos por sala con J2. |
| `COOP_VIDA_ENEMIGOS` | 1,15 | Enemigos un poco más duros. |
| `COOP_ELITES` | 1,6 | Más élites en pareja. |
| `COOP_ULTIMOS` | 6 | Enemigos restantes antes de "desesperarse". |
| `REANIMAR_SEG` | 3,0 s | Tiempo que el J1 debe estar al lado del J2 caído. |
| `REANIMAR_VIDA` | 2 | Vida con la que resucita. |
| `VIDA_AL_LIMPIAR` | 1 | Si nadie lo levanta, vuelve con medio corazón al terminar la sala. |

## Tienda y recompensas

| Constante | Valor | Qué controla |
| --- | --- | --- |
| `PRECIO_CORAZON` | 18 | Precio base de un corazón en la tienda. |
| `PRECIO_RANURA` | 25 | Precio base de una ranura extra. |
| `BOTIN_ELITE_CARTA` | 0,2 | Probabilidad de que un élite deje carta. |
| `BOTIN_ELITE_CORAZON` | 0,3 | Probabilidad de que un élite deje corazón. |
| `CURA_DESFILE` | 4 | Dos corazones entre jefe y jefe del desfile. |

## Director de dificultad

`scripts/director.gd`

El director ajusta `presion` entre partidas según cómo fueron las salas anteriores
(golpes recibidos, tiempo de limpieza, muertes de J2). Sus constantes:

- `PRESION_INICIAL`, `PRESION_MIN`, `PRESION_MAX`: límites.
- Factores de subida y bajada por evento.

El objetivo es que la dificultad real percibida por el jugador se mantenga en una
banda estrecha independientemente de su skill, sin que el presupuesto suba sin parar
ni se quede corto.

## Reglas para mover un valor

1. **Documentar por qué**: cualquier cambio de constante va con un comentario en el
   commit explicando qué problema arregla ("los jefes se caían en dos ataques",
   "faltan monedas en el piso 3", etc.).
2. **Pasar la batería de pruebas**: `prueba_dificultad_pareja`, `prueba_mecanicas` y
   `prueba_rangos` miran los márgenes esperados. Si fallan, o el cambio es incorrecto
   o hay que actualizar los márgenes del test con razón explícita.
3. **Probar en las tres dificultades**: normal, extremo e imposible. El cambio no
   debe convertir imposible en normal o normal en imposible.
