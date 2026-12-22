extends RefCounted
## Avisa el avance al portal "Juegos Tomas" cuando el juego corre dentro de su pagina (jugar.html).
## El portal guarda la etapa mas lejana de cada jugador. Fuera del portal no hace nada.


static func avance(paso: int, total: int, texto: String, completado := false) -> void:
	if not OS.has_feature("web"):
		return
	var datos := {"jt": "avance", "paso": paso, "total": total, "texto": texto, "completado": completado}
	JavaScriptBridge.eval("window.parent !== window && window.parent.postMessage(%s, '*')" % JSON.stringify(datos))
