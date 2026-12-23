extends Node
## Autoload "Game": recuerda que etapa se esta jugando al cambiar de escena (0 = carrera, 1 = subida, 2 = circulo).

var stage := 0
var from_d := 6.0      # metro de salida (solo pruebas:  -- autotest etapa=2 desde=220)

var test_args: PackedStringArray = []      # opciones de prueba de la linea de comandos; en la web se ignoran


func _enter_tree() -> void:
	if not OS.has_feature("web"):
		test_args = OS.get_cmdline_user_args()
	for a in test_args:      # pruebas:  -- autotest etapa=2
		if a.begins_with("etapa="):
			stage = clampi(int(a.trim_prefix("etapa=")) - 1, 0, 2)
		elif a.begins_with("desde="):
			from_d = float(a.trim_prefix("desde="))
