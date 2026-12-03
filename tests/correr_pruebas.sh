#!/usr/bin/env bash
# La batería estándar de pruebas de Godot, en paralelo y sin tocar tus partidas guardadas
# (cada prueba con su propio XDG_DATA_HOME).
#
#   GODOT=/ruta/a/godot tests/correr_pruebas.sh                 la batería estándar
#   GODOT=/ruta/a/godot tests/correr_pruebas.sh -j 4            como mucho 4 a la vez
#   GODOT=/ruta/a/godot tests/correr_pruebas.sh --integracion   y además las de red de verdad
#   GODOT=/ruta/a/godot tests/correr_pruebas.sh prueba_bote prueba_combo   solo esas
#
# Las pruebas de integración (las que necesitan algo más que Godot, como el relé del
# cooperativo online) llevan en su cabecera la línea "## batería: integración" y no entran
# en la estándar. prueba_pareja.gd se lanza con tests/prueba_pareja.sh (relé + dos juegos).
# Sale con 1 si falla alguna; entonces deja el log de cada una en la carpeta que imprime al final.
# Si el proyecto tiene clases nuevas (class_name), importa antes: godot --headless --path . --import
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
JOBS="$(nproc 2>/dev/null || echo 4)"
INTEGRACION=0
ELEGIDAS=()
while [ $# -gt 0 ]; do
	case "$1" in
		-j) JOBS="$2"; shift 2 ;;
		--integracion) INTEGRACION=1; shift ;;
		*) ELEGIDAS+=("${1%.gd}"); shift ;;
	esac
done

LOGS="$(mktemp -d)"
PRUEBAS=()
for f in tests/prueba_*.gd; do
	n="$(basename "$f" .gd)"
	if [ ${#ELEGIDAS[@]} -gt 0 ]; then
		[[ " ${ELEGIDAS[*]} " == *" $n "* ]] || continue
	elif grep -q "^## batería: integración" "$f"; then
		continue
	fi
	PRUEBAS+=("$n")
done

# Una prueba: su carpeta de datos, su log, su tiempo y su resultado (código de salida).
una() {
	local n="$1" ini fin codigo
	ini=$(date +%s)
	# Con tope de tiempo y de log: una prueba colgada que suelta un error por fotograma no
	# llena el disco.
	XDG_DATA_HOME="$LOGS/datos_$n" timeout 180 "$GODOT" --headless --fixed-fps 60 --path . \
		-s "res://tests/$n.gd" 2>&1 | head -c 2000000 >"$LOGS/$n.log"
	codigo=${PIPESTATUS[0]}
	fin=$(date +%s)
	echo "$codigo $((fin - ini)) $n" >"$LOGS/$n.resultado"
}
export -f una
export GODOT LOGS

INICIO=$(date +%s)
printf '%s\n' "${PRUEBAS[@]}" | xargs -P "$JOBS" -I{} bash -c 'una "$@"' _ {}

FALLOS=0
for n in "${PRUEBAS[@]}"; do
	read -r codigo segundos _ <"$LOGS/$n.resultado"
	if [ "$codigo" -eq 0 ]; then
		printf '  bien  %4ss  %s\n' "$segundos" "$n"
	else
		printf '  MAL   %4ss  %s (salida %s)\n' "$segundos" "$n" "$codigo"
		grep -E "^MAL|FALLOS|SCRIPT ERROR|Parse Error" "$LOGS/$n.log" | head -5 | sed 's/^/        /'
		FALLOS=$((FALLOS + 1))
	fi
done

if [ "$INTEGRACION" -eq 1 ]; then
	if GODOT="$GODOT" tests/prueba_pareja.sh >"$LOGS/prueba_pareja.log" 2>&1; then
		echo "  bien         prueba_pareja (integración: relé + dos juegos)"
	else
		echo "  MAL          prueba_pareja (integración: relé + dos juegos)"
		tail -5 "$LOGS/prueba_pareja.log" | sed 's/^/        /'
		FALLOS=$((FALLOS + 1))
	fi
fi

# Lo que Godot dice al cerrar: objetos sin liberar (casi siempre sonidos que seguían sonando).
for n in "${PRUEBAS[@]}"; do
	fugas="$(grep -oE "[0-9]+ ObjectDB instances were leaked" "$LOGS/$n.log" | grep -oE "^[0-9]+")"
	[ -n "$fugas" ] && echo "  aviso: $n deja $fugas objetos sin liberar al salir (mira su log con --verbose)"
done

if [ "$FALLOS" -eq 0 ]; then
	rm -rf "$LOGS"
	echo "${#PRUEBAS[@]} pruebas en $(($(date +%s) - INICIO)) s, todas bien."
else
	echo "${#PRUEBAS[@]} pruebas en $(($(date +%s) - INICIO)) s, $FALLOS con fallos. Logs: $LOGS"
	exit 1
fi
