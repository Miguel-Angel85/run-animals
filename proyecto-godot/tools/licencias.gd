extends SceneTree
## Escribe las licencias de terceros en un archivo de texto. La usa export_web.py:  godot --headless -s tools/licencias.gd -- <salida.txt>

func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(load("res://scripts/ui/credits.gd").terceros())
	f.close()
	quit()
