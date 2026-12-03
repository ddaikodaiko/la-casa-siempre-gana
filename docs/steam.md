# Steam

Lo que hay en el juego para Steam y lo que falta hacer en Steamworks. El código está listo y no
hace nada mientras no esté GodotSteam: el mismo proyecto exporta para itch.io, la web y Android
sin tocar nada.

## GodotSteam

Todo lo de Steam pasa por `scripts/plataforma.gd` (`Plataforma`, un nodo hijo de `main`), que
busca el singleton `Steam` de [GodotSteam](https://godotsteam.com). Si no existe, o Steam no
arranca (el cliente no está abierto, otro App ID), se queda quieto y el juego sigue igual.

Para activarlo:

1. Bajar **GodotSteam GDExtension** para Godot 4.7 (la versión "GDExtension", no la del editor
   compilado) y copiar su carpeta `addons/godotsteam/` al proyecto. Las bibliotecas de Steam
   (`steam_api64.dll`, `libsteam_api.so`) van dentro y Godot las copia al exportar.
2. Para probar desde el editor, un `steam_appid.txt` en la raíz con el App ID. **No se sube a
   Steam**: el ejecutable lanzado desde Steam ya sabe su App ID. Conviene añadirlo a
   `.gitignore` y a los filtros de exportación.
3. Exportar con los presets de siempre ("Windows" y "Linux").

`Plataforma` llama a `steamInitEx()` sin argumentos, que vale para las dos firmas que ha tenido
en GodotSteam 4, y a `run_callbacks()` en cada fotograma.

## Logros (punto 13)

Cada logro del juego (`LogrosDB.LOGROS`) es uno de Steam con su id en mayúsculas:
`pez_volador` → `PEZ_VOLADOR`. Cuando el juego da un logro (`Juego.logro_obtenido`),
`Plataforma` llama a `setAchievement` y `storeStats`. Al arrancar manda todos los que ya están en
`progreso.cfg`, así que los conseguidos antes de tener Steam, o sin conexión, llegan igual.
Steam ignora los que ya tiene.

En Steamworks (Stats & Achievements) hay que dar de alta los 53, con el **API Name** exacto de
la tabla. Los secretos van con **Hidden** activado: Steam no enseña su nombre hasta
conseguirlos, igual que el juego. La tabla sale de
`godot --headless --path . -s res://tools/logros_steam.gd`, que con `-- csv` da también las
descripciones en los dos idiomas, para pegarlas en la localización de Steamworks.

Cada logro necesita dos iconos (conseguido y sin conseguir). En el juego todos usan el mismo
trofeo (`assets/objetos/trofeo.png`); para Steam hacen falta dibujos propios, o al menos el
trofeo en color y en gris.

`prueba_steam` lo comprueba con un GodotSteam falso: nombres válidos y sin repetir, envío al
arrancar y al conseguirlos, ninguno dos veces y nada sin Steam.

| API | Nombre | Name | Oculto |
|-----|--------|------|:------:|
| `PRIMERA_SANGRE` | Primera Sangre | First Blood |  |
| `CIEN` | Limpieza de Sala | Room Service |  |
| `MIL` | Exterminador | Exterminator |  |
| `CINCO_MIL` | Plaga | Plague |  |
| `PEZ` | Pescado Frito | Fried Fish |  |
| `TRES_JEFES` | Cazador de Jefes | Boss Hunter |  |
| `TODOS_JEFES` | Dueño del Casino | Casino Owner |  |
| `SIN_TOCAR` | Intocable | Untouchable |  |
| `GANAR` | Desbancado | Bank Broken |  |
| `TRES_VICTORIAS` | Cliente Vetado | Banned Customer |  |
| `TODOS_GANAN` | Equipo Completo | Full Roster |  |
| `MESA_ORO` | Mesa de Oro | Gold Table |  |
| `EXTREMO` | Un Solo Corazón | One Heart |  |
| `COMBO_100` | Buena Mano | Good Hand |  |
| `COMBO_1000` | Escalera Real | Royal Flush |  |
| `COMBO_5000` | Rompebancos | Bank Buster |  |
| `RICO` | Bolsillos Llenos | Deep Pockets |  |
| `OBJETOS` | Coleccionista | Collector |  |
| `TRANSFORMACION` | Otra Persona | New Person |  |
| `TODAS_TRANSF` | Mil Caras | Thousand Faces |  |
| `FILA_LLENA` | Mesa Completa | Full House Table |  |
| `TRILERO` | Ojo de Halcón | Hawk Eye |  |
| `DOBLE_CINCO` | Nervios de Acero | Nerves of Steel |  |
| `DEUDOR` | Moroso | Deadbeat |  |
| `MENDIGO` | Buen Corazón | Big Heart |  |
| `RETO` | Cita Diaria | Daily Date |  |
| `CARTAS` | La Baraja Entera | The Whole Deck |  |
| `AFEITADO` | Afeitado Apurado | Close Shave |  |
| `ROJO_VIVO` | Al Rojo Vivo | Red Hot |  |
| `MAL_PERDEDOR` | Mal Perdedor | Sore Loser |  |
| `SIN_DESPEINARSE` | Sin Despeinarse | Cool as Ice |  |
| `ROCES` | A Flor de Piel | Skin Deep |  |
| `DESATADO` | Sin Freno | No Brakes |  |
| `SERVICIO` | Servicio Rápido | Fast Service |  |
| `PREMIO_GORDO` | Premio Gordo | Jackpot! |  |
| `A_LA_RUINA` | A la Ruina | Gone Bust |  |
| `CAZADOR_RAROS` | Cazarrarezas | Rarity Hunter |  |
| `ELITE_LIMPIO` | Trato VIP | VIP Treatment |  |
| `BOTES` | Cliente de Caja | Cashier Regular |  |
| `PLENO` | Pleno | Full Pot |  |
| `AVARICIA` | La Avaricia Rompe el Saco | Greed Bursts the Sack |  |
| `DEUDA_SALDADA` | Deuda Saldada | Debt Settled | sí |
| `TRES_SIETES` | Siete, Siete, Siete | Seven, Seven, Seven | sí |
| `BOLA_AMANADA` | La Bola Amañada | The Rigged Ball | sí |
| `SIN_HUELLAS` | Sin Dejar Huellas | Leave No Trace | sí |
| `PEZ_VOLADOR` | El Pez Volador | The Flying Fish | sí |
| `ULTIMO_BAILE` | Último Baile | Last Dance | sí |
| `MANO_VACIA` | Mano Vacía | Empty Hand | sí |
| `GOLPE_PERFECTO` | El Golpe Perfecto | The Perfect Heist | sí |
| `MATEMATICAS` | Matemáticas de Casino | Casino Math | sí |
| `CASA_PIERDE` | La Casa Pierde | The House Loses | sí |
| `AMIGOS_INTIMOS` | Amigos Íntimos | Close Friends | sí |
| `CLIENTE_HABITUAL` | Cliente Habitual | Regular Customer | sí |

## Guardado en la nube (punto 14)

Con **Steam Auto-Cloud** no hace falta código: Steam sube y baja archivos de una carpeta al
cerrar y al abrir el juego. Se configura en Steamworks → Application → Steam Cloud:

- Cuota: 1 MB y 10 archivos de sobra (el progreso ocupa unos pocos KB).
- Rutas (Root Paths):

| Root | Subdirectory | Pattern | OS |
|------|--------------|---------|----|
| `WinAppDataRoaming` | `Godot/app_userdata/La Casa Siempre Gana` | `progreso.cfg` | Todos |
| `WinAppDataRoaming` | `Godot/app_userdata/La Casa Siempre Gana` | `partida.sav` | Todos |

- Un **Root Override** para Linux: `WinAppDataRoaming` pasa a `LinuxXdgDataHome`, cambiando
  `Godot` por `godot` en la ruta. Así un mismo archivo es el de Windows y el de la versión de
  Linux (la que se juega en la Deck), y la partida empezada en un PC sigue en la Deck.

Las rutas son las de `user://` en Godot: `%APPDATA%\Godot\app_userdata\<nombre>` en Windows y
`~/.local/share/godot/app_userdata/<nombre>` en Linux. El nombre es `config/name` de
`project.godot`; si cambia, cambia la carpeta.

Se sincronizan el progreso (desbloqueos, logros, récords, colección) y la partida a medias.
**No** se sincronizan:

- `ajustes.cfg`: pantalla completa, volumen y sacudida dependen de cada aparato. La Deck y un PC
  no quieren lo mismo.
- `cuenta.cfg`: es la sesión de la cuenta online de ese aparato.
- `online.cfg`: si existe en `user://`, es una configuración local.

Si se juega en dos ordenadores a la vez sin conexión, Steam pregunta al abrir cuál quedarse.

## Steam Deck (punto 18)

Lo que pide Valve para "Verificado" y cómo está el juego. Se ha comprobado en el código y con
pruebas; queda pasarlo en una Deck de verdad.

| Requisito | Estado |
|-----------|--------|
| **Mando completo**: todo se puede hacer con el mando, sin ratón ni teclado | Sí. Menús, partida, paneles, modo cartas y cooperativo. `prueba_mando` (87 comprobaciones) |
| **Iconos del mando**: los botones que se ven son los del mando que se usa | Sí. `Mando` pone los nombres de Xbox, PlayStation o Switch según el mando. La Deck tiene ABXY como el de Xbox, que es lo que sale por defecto |
| **Teclado en pantalla** al escribir texto | Sí. En la Deck, al entrar en un campo de texto `Plataforma` llama a `showFloatingGamepadTextInput` (el teclado de correo en el campo de correo). Lo usan la cuenta (correo y contraseña), el nombre en la tabla del reto y el código de la sala online |
| **Resolución** 1280×800 | Sí. 640×360 con escalado entero: ×2 (1280×720) con dos franjas de 40 px |
| **Texto legible**: al menos 9 px de alto a 1280×800 | Sí. La fuente es de 8 px lógicos, 16 px en la Deck |
| **Sin lanzadores** ni ventanas antes del juego | Sí |
| **Versión nativa**, sin Proton | Sí. Preset "Linux" x86_64 |
| **Superposición de Steam**: el juego no sigue corriendo debajo | Sí. Abrirla pausa la partida, como Esc (`prueba_steam`) |
| **Rendimiento**: 30 fps estables | Por comprobar en una Deck. El renderer *Compatibility* a 640×360 debería ir muy por encima |
| **Suspender y volver** | Por comprobar en una Deck. Godot no hace nada especial; al volver, la partida sigue donde estaba |

Para pasarlo en Steam, en Steamworks → Steam Deck Compatibility se pide la revisión cuando la
versión esté subida.
