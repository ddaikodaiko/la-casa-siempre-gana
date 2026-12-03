extends SceneTree
## Lo común a todas las pruebas (tests/prueba_*.gd las extienden con extends "res://tests/base.gd"):
## arrancan en _correr(), cuando los autoloads ya están en el árbol; cuentan los fallos con _ok()
## y acaban con _terminar(), que sale con 1 si algo ha fallado (así lo ve tests/correr_pruebas.sh).
## No nombra ninguna clase que use Juego: este script se compila antes que los autoloads.

var _fallos := 0
## Lo que va delante de cada línea (prueba_pareja pone ahí si es el anfitrión o el invitado).
var _prefijo := ""


func _initialize() -> void:
	_correr.call_deferred()


## La prueba en sí. Cada una la escribe a su manera y llama a _terminar() al acabar.
func _correr() -> void:
	_terminar()


func _ok(condicion: bool, que: String) -> void:
	print(_prefijo + ("bien: " if condicion else "MAL:  ") + que)
	if not condicion:
		_fallos += 1


func _terminar() -> void:
	print(_prefijo + "FALLOS: %d" % _fallos)
	quit(1 if _fallos > 0 else 0)
