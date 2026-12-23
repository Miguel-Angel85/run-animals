extends RefCounted
## Avisa el avance al portal "Juegos Tomas" cuando el juego corre dentro de su pagina (jugar.html).
## El portal guarda la etapa mas lejana de cada jugador. Fuera del portal no hace nada.
## El envio lo hace tools/web/portal.js, que solo acepta como destino una pagina del mismo sitio.


static func avance(paso: int, total: int, texto: String, completado := false) -> void:
	if not OS.has_feature("web"):
		return
	var datos := {"jt": "avance", "paso": paso, "total": total, "texto": texto, "completado": completado}
	var puente := JavaScriptBridge.get_interface("JTPortal")
	if puente != null:
		puente.avance(JSON.stringify(datos))
