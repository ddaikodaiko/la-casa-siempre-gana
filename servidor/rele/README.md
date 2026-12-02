# Relé del cooperativo online

El cooperativo online de La Casa Siempre Gana no usa `localhost` ni P2P: los dos
jugadores se conectan a un pequeño servicio WebSocket (este relé) y el relé reenvía los
paquetes de uno al otro. No guarda nada: cada sala vive en memoria mientras los dos
siguen conectados y se olvida cuando se cierran.

El código está en `servidor.ts` (unas 400 líneas de TypeScript). No necesita base de
datos, no guarda logs de partidas, no cobra por sala.

## ¿Para quién es esto?

El juego ya trae configurado un relé público (en `multijugador.cfg`) para que el
cooperativo funcione de serie. **No tienes que desplegar nada si solo vas a jugar**.

Despliega tu propio relé si:

- Quieres que el cooperativo siga funcionando sin depender del relé público.
- Vas a publicar un fork o una modificación del juego y prefieres tu propio
  servicio.
- Tienes un lag muy alto con el relé público (está en Madrid; si juegas desde
  Asia o América o te vendría mejor un servidor más cerca).

## Desplegar en Google Cloud Run (barato o gratis)

Precio aproximado: **0 €/mes** si no hay partidas, **menos de 1 €/mes** con
decenas de partidas semanales. Cloud Run cobra solo por tiempo de ejecución y
tiene una capa gratuita generosa.

Requisitos:

- Una cuenta de Google Cloud con la API de Cloud Run habilitada.
- `gcloud` instalado y autenticado (`gcloud auth login` + `gcloud config set project TU-PROYECTO`).

Pasos:

```bash
cd servidor/rele
./desplegar.sh                # región por defecto: europe-southwest1 (Madrid)
# o especifica otra:
./desplegar.sh us-central1
```

El script imprime al final la URL del relé, lista para pegar en `online.cfg`:

```ini
[multijugador]
servidor="wss://casa-rele-xxxxxxxxxx.europe-southwest1.run.app"
```

## Desplegar en otro sitio

El relé es una imagen Docker estándar sobre [Bun](https://bun.sh); se puede
desplegar en Fly.io, Railway, Render, DigitalOcean App Platform, un VPS propio o
cualquier plataforma que corra contenedores. Lo único que necesita es:

- Exponer el puerto `8080` (o el que marque la variable `PORT`).
- Soportar WebSocket (`wss://` requiere TLS; las plataformas gestionadas lo hacen
  solas, un VPS necesita un reverse proxy con certificado).
- Poder correr un único proceso (las salas están en memoria; si varias réplicas
  reciben clientes de la misma sala, no se ven entre sí). En Cloud Run esto se
  consigue con `--max-instances=1 --session-affinity`.

## Apuntar el juego a tu relé

Un fichero `online.cfg` junto al ejecutable, o en `user://online.cfg` (la carpeta de
guardado del juego), con:

```ini
[multijugador]
servidor="wss://tu-dominio-o-ip:puerto"
```

tiene prioridad sobre el `multijugador.cfg` del juego. Dejar `servidor=""` apaga
el cooperativo online.

## Apagar el cooperativo online por completo

Edita `online.cfg` con:

```ini
[multijugador]
servidor=""
```

El menú de cooperativo seguirá mostrando la pantalla local (dos jugadores en el
mismo ordenador), pero no la opción online.
