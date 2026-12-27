extends RefCounted
## Mando para celular, el mismo archivo en todos los juegos de Juegos Tomas.
## Izquierda: palanca fija, y encima CORRER y SEGUIR (corre solo, sin tener el dedo puesto).
## Derecha: atacar al centro y alrededor apuntar, saltar, agacharse y los botones propios de cada juego.
## Aprieta las mismas acciones que el teclado, asi el juego no distingue de donde viene la orden.
## Cada juego entrega su `estilo`: tinte, gorro, ataque, mira y las acciones (ver el HUD).

const BLANCO := Color(1, 1, 1, 0.96)
const RADIO := 88.0
const FIJOS := ["run", "crouch", "aim"]            # se tocan una vez para activar y otra para soltar
## Lugar y radio de cada boton, en unidades de pantalla medidas desde su esquina de abajo.
const LUGARES := {
	"run": [Vector2(90, -296), 44.0], "auto": [Vector2(210, -296), 44.0],
	"fire": [Vector2(-185, -185), 76.0], "jump": [Vector2(-82, -318), 58.0],
	"crouch": [Vector2(-325, -82), 54.0], "aim": [Vector2(-312, -322), 54.0],
	"a": [Vector2(-345, -203), 46.0], "b": [Vector2(-198, -340), 46.0], "c": [Vector2(-66, -78), 40.0],
}
const NOMBRES := {"run": "CORRER", "auto": "SEGUIR", "fire": "ATACAR", "jump": "SALTAR", "crouch": "AGACHARSE", "aim": "APUNTAR"}
## Figuras: cabeza y despues los trazos (espalda, piernas y brazos), mirando a la derecha.
const FIGURAS := {
	"run": [Vector2(0.30, -0.70), [[Vector2(0.18, -0.44), Vector2(-0.08, 0.04)], [Vector2(-0.08, 0.04), Vector2(0.34, 0.20), Vector2(0.20, 0.68)],
		[Vector2(-0.08, 0.04), Vector2(-0.30, 0.38), Vector2(-0.74, 0.34)], [Vector2(0.16, -0.38), Vector2(0.44, -0.12), Vector2(0.72, -0.32)], [Vector2(0.16, -0.38), Vector2(-0.24, -0.32), Vector2(-0.36, -0.02)]]],
	"auto": [Vector2(0.52, -0.52), [[Vector2(0.32, -0.32), Vector2(-0.10, 0.00)], [Vector2(-0.10, 0.00), Vector2(0.34, 0.12), Vector2(0.30, 0.58)],
		[Vector2(-0.10, 0.00), Vector2(-0.42, 0.26), Vector2(-0.86, 0.14)], [Vector2(0.28, -0.28), Vector2(0.56, 0.00), Vector2(0.86, -0.14)], [Vector2(0.28, -0.28), Vector2(-0.12, -0.40), Vector2(-0.40, -0.20)]]],
	"jump": [Vector2(0.16, -0.70), [[Vector2(0.08, -0.44), Vector2(-0.10, 0.02)], [Vector2(-0.10, 0.02), Vector2(0.32, 0.00), Vector2(0.24, 0.42)],
		[Vector2(-0.10, 0.02), Vector2(-0.28, 0.36), Vector2(-0.64, 0.30)], [Vector2(0.06, -0.38), Vector2(0.44, -0.44), Vector2(0.62, -0.80)], [Vector2(0.06, -0.38), Vector2(-0.30, -0.36), Vector2(-0.50, -0.64)]]],
	"crouch": [Vector2(0.20, -0.34), [[Vector2(0.06, -0.10), Vector2(-0.30, 0.30)], [Vector2(-0.30, 0.30), Vector2(0.20, 0.24), Vector2(0.14, 0.74)],
		[Vector2(-0.30, 0.30), Vector2(-0.10, 0.68), Vector2(-0.56, 0.74)], [Vector2(0.04, -0.04), Vector2(0.38, 0.12), Vector2(0.68, -0.02)]]],
}

var estilo := {}
var u := 1.0
var tam := Vector2(1280, 720)
var sube := 0.0                # cuanto se levanta todo desde el borde de abajo
var arma := ""                 # tipo del arma que lleva: cambia el dibujo de atacar (estilo "armas")
var extras: Array = []         # [lugar "a", "b" o "c", accion, nombre, dibujo, cuanto esta listo (0 a 1)]
var vec := Vector2.ZERO        # palanca, de -1 a 1
var gira := Vector2.ZERO       # lo que se arrastro para mirar; el juego lo lee y lo deja en cero
var dedos := {}                # indice del dedo -> boton, "palanca" o "mirar"
var fijo := {"run": false, "crouch": false, "aim": false}
var auto := false
var _encima := false           # el dedo de la palanca llego hasta CORRER
var _ult := Vector2(0, -1)
var _centro := Vector2.ZERO
var _punta := Vector2.ZERO
var _apretadas := {}
var _uso := 0.0
var _antes := 0


func _init(como: Dictionary) -> void:
	estilo = como
	if estilo.get("lado", false):
		_ult = Vector2(1, 0)


## Unidad de medida: la pantalla acostada mide 1280 x 720 y de pie 720 x 1280.
static func unidad(size: Vector2) -> float:
	if size.x >= size.y:
		return minf(size.x / 1280.0, size.y / 720.0)
	return minf(size.x / 720.0, size.y / 1280.0)


func medir(size: Vector2, unidad: float, levanta := 0.0) -> void:
	tam = size
	u = unidad
	sube = levanta


func accion(id: String) -> String:
	for x: Array in extras:
		if x[0] == id:
			return x[1]
	return String((estilo.get("acciones", {}) as Dictionary).get(id, ""))


## Botones a la vista: id -> [centro, radio].
func botones() -> Dictionary:
	var out := {}
	for id: String in LUGARES:
		if id == "auto" or accion(id) != "":
			var p: Vector2 = LUGARES[id][0]
			out[id] = [Vector2(tam.x if p.x < 0.0 else 0.0, tam.y - sube) + p * u, float(LUGARES[id][1]) * u]
	return out


func casa() -> Vector2:
	return Vector2(150.0 * u, tam.y - sube - 150.0 * u)


# ------------------------------------------------------------------ dedos
## Dedo que baja. Devuelve true si el mando lo uso.
func toca(i: int, p: Vector2) -> bool:
	var b := botones()
	var mejor := ""
	var dm := INF
	for id: String in b:
		var d := p.distance_to(b[id][0]) / float(b[id][1])
		if d < 1.18 and d < dm:
			dm = d
			mejor = id
	if mejor != "":
		dedos[i] = mejor
		_aprieta(mejor)
	elif p.x < tam.x * 0.45 and not "palanca" in dedos.values():
		dedos[i] = "palanca"
		auto = false
		_centro = casa() if p.distance_to(casa()) < RADIO * 1.5 * u else p
		_palanca(p)
	elif not estilo.get("lado", false) and p.x >= tam.x * 0.45:
		dedos[i] = "mirar"
	else:
		return false
	_aplica()
	return true


func mueve(i: int, p: Vector2, rel: Vector2) -> void:
	match String(dedos.get(i, "")):
		"":
			return
		"palanca":
			_palanca(p)
			_aplica()
		"mirar", "fire", "aim":           # tambien se puede girar arrastrando desde atacar o apuntar
			gira += rel / u


func suelta(i: int) -> void:
	if not dedos.has(i):
		return
	var id := String(dedos[i])
	dedos.erase(i)
	if id == "palanca":
		vec = Vector2.ZERO
		_encima = false
		fijo["run"] = false
	_aplica()


func suelta_todo() -> void:
	if dedos.is_empty() and _apretadas.is_empty() and vec == Vector2.ZERO:
		return
	dedos.clear()
	vec = Vector2.ZERO
	gira = Vector2.ZERO
	auto = false
	_encima = false
	for f: String in fijo:
		fijo[f] = false
	_aplica()


func corriendo() -> bool:
	return fijo["run"] or auto or _encima


func _aprieta(id: String) -> void:
	match id:
		"auto":
			auto = not auto
			fijo["run"] = false
			vec = _ult if auto else Vector2.ZERO
			if auto:
				fijo["crouch"] = false
		"run", "crouch", "aim":
			fijo[id] = not (corriendo() if id == "run" else fijo[id])
			if id == "run":
				if auto:
					auto = false
					vec = Vector2.ZERO
				if fijo["run"]:
					fijo["crouch"] = false
			elif id == "crouch" and fijo["crouch"]:
				fijo["run"] = false
				if auto:
					auto = false
					vec = Vector2.ZERO
		"jump":
			fijo["crouch"] = false


func _palanca(p: Vector2) -> void:
	_punta = p
	var v := (p - _centro) / (RADIO * 0.85 * u)
	vec = v.limit_length(1.0) if v.length() > 0.15 else Vector2.ZERO
	if vec.length() > 0.4:
		_ult = vec.normalized()
		if estilo.get("lado", false) and absf(vec.x) > 0.3:
			_ult = Vector2(signf(vec.x), 0)
	for f: String in estilo.get("al_caminar", []):      # botones que se sueltan solos al caminar
		if absf(vec.x) > 0.5:
			fijo[f] = false
	# llevar el dedo hasta CORRER, o bien afuera del circulo, tambien hace correr
	_encima = p.distance_to(_centro) > RADIO * 1.75 * u
	if _encima:
		fijo["crouch"] = false


## Aprieta y suelta las acciones segun los dedos, los botones fijos y la palanca.
func _aplica() -> void:
	var q := {}
	for id: String in dedos.values():
		if not id in FIJOS and accion(id) != "":
			q[accion(id)] = 1.0
	for f: String in fijo:
		if (corriendo() if f == "run" else fijo[f]) and accion(f) != "":
			q[accion(f)] = 1.0
	var ejes: Array = estilo.get("ejes", [])          # izquierda, derecha, arriba, abajo
	if not ejes.is_empty():
		var alto: float = estilo.get("alto", 0.6)      # cuanto hay que inclinar para que valga arriba o abajo
		var f := [-vec.x, vec.x, -vec.y, vec.y]
		for k in 4:
			if String(ejes[k]) != "" and float(f[k]) > (0.2 if k < 2 else alto):
				q[ejes[k]] = 1.0 if k >= 2 and alto > 0.3 else minf(1.0, float(f[k]) * 1.15)
	for a: String in _apretadas:
		if not q.has(a):
			Input.action_release(a)
	for a: String in q:
		if not _apretadas.has(a) or _apretadas[a] != q[a]:
			Input.action_press(a, q[a])
	_apretadas = q


# ------------------------------------------------------------------ dibujo
func pinta(ci: CanvasItem) -> void:
	var ahora := Time.get_ticks_msec()
	_uso += clampf((ahora - _antes) / 1000.0, 0.0, 0.1)
	_antes = ahora
	var tinte: Color = estilo.get("tinte", Color(1.0, 0.72, 0.36))
	_pinta_palanca(ci, tinte)
	var b := botones()
	var abajo: Array = dedos.values()
	for id: String in b:
		var c: Vector2 = b[id][0]
		var r: float = b[id][1]
		var on: bool = id in abajo
		if id == "auto":
			on = auto
		elif id in FIJOS:
			on = corriendo() and not auto if id == "run" else fijo[id]
		var listo := 1.0
		var dibujo := id
		var nombre := String((estilo.get("nombres", {}) as Dictionary).get(id, NOMBRES.get(id, "")))
		for x: Array in extras:
			if x[0] == id:
				nombre = x[2]
				dibujo = x[3]
				listo = clampf(x[4], 0.0, 1.0)
		if on:
			r *= 0.95
		ci.draw_circle(c, r, Color(tinte.darkened(0.25), 0.62) if on else Color(0.05, 0.05, 0.08, 0.40))
		ci.draw_arc(c, r * 0.97, 0, TAU, 44, tinte if on else Color(1, 1, 1, 0.42), (4.0 if on else 2.4) * u, true)
		if listo < 1.0:
			ci.draw_arc(c, r * 0.86, -PI / 2, -PI / 2 + TAU * listo, 36, tinte, 4.0 * u, true)
		var col := BLANCO if listo >= 1.0 else Color(1, 1, 1, 0.45)
		icono(ci, dibujo, c, r * 0.64, col)
		if _uso < 14.0 and nombre != "":      # los nombres se muestran al comienzo
			_letra(ci, nombre, c + Vector2(0, -r - 8.0 * u if id in ["run", "auto"] else r + 15.0 * u), Color(1, 1, 1, clampf(14.0 - _uso, 0.0, 1.0)))


func _letra(ci: CanvasItem, s: String, p: Vector2, col: Color) -> void:
	var f := ThemeDB.fallback_font
	var fs := maxi(9, int(14.0 * u))
	p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5
	ci.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(3, int(5.0 * u)), Color(0.04, 0.04, 0.08, col.a * 0.8))
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _pinta_palanca(ci: CanvasItem, tinte: Color) -> void:
	var usa := "palanca" in dedos.values()
	var c := _centro if usa else casa()
	var r := RADIO * u
	var k := (_punta - c).limit_length(r * 0.85) if usa else (_ult * r * 0.85 if auto else Vector2.ZERO)
	ci.draw_circle(c, r, Color(0.05, 0.05, 0.08, 0.34))
	var partes := int(estilo.get("partes", 8))
	for i in partes:                 # aro en tramos
		var a := TAU * i / partes
		ci.draw_arc(c, r, a + 0.03, a + TAU / partes - 0.03, 10, Color(tinte, 0.95 if usa or auto else 0.7), 6.0 * u, true)
	for i in 4:
		var d := Vector2.from_angle(PI / 2 * i)
		var n := d.orthogonal()
		var q := c + d * r * 0.74
		ci.draw_polyline(PackedVector2Array([q + n * 11.0 * u - d * 7.0 * u, q, q - n * 11.0 * u - d * 7.0 * u]), Color(1, 1, 1, 0.55), 3.4 * u, true)
	for i in 2:                      # flechas que suben hacia CORRER
		var q := c - Vector2(0, r + (12.0 + i * 12.0) * u)
		ci.draw_polyline(PackedVector2Array([q + Vector2(-10, 5) * u, q, q + Vector2(10, 5) * u]), Color(1, 1, 1, 0.5 if _encima else 0.28), 3.0 * u, true)
	ci.draw_circle(c + k, 36.0 * u, Color(1, 1, 1, 0.62 if usa or auto else 0.40))
	ci.draw_arc(c + k, 36.0 * u, 0, TAU, 36, Color(1, 1, 1, 0.85), 2.4 * u, true)


## Trazo grueso de puntas redondas.
func _t(ci: CanvasItem, c: Vector2, s: float, p: Array, col: Color, w := 0.17) -> void:
	for i in p.size():
		var a: Vector2 = c + (p[i] as Vector2) * s
		ci.draw_circle(a, w * s * 0.5, col)
		if i > 0:
			ci.draw_line(c + (p[i - 1] as Vector2) * s, a, col, w * s, true)


func _poli(ci: CanvasItem, c: Vector2, s: float, p: Array, col: Color) -> void:
	var out := PackedVector2Array()
	for q: Vector2 in p:
		out.append(c + q * s)
	ci.draw_colored_polygon(out, col)


func icono(ci: CanvasItem, que: String, c: Vector2, s: float, col: Color) -> void:
	if FIGURAS.has(que):
		var f: Array = FIGURAS[que]
		for p: Array in f[1]:
			_t(ci, c, s, p, col, 0.20 if p.size() == 2 else 0.16)
		var h: Vector2 = c + (f[0] as Vector2) * s
		ci.draw_circle(h, 0.17 * s, col)
		_gorro(ci, h, s, col)
		match que:
			"run":
				_t(ci, c, s, [Vector2(-1.0, -0.42), Vector2(-0.62, -0.42)], col, 0.08)
				_t(ci, c, s, [Vector2(-1.1, -0.16), Vector2(-0.66, -0.16)], col, 0.08)
			"auto":
				for i in 3:
					_t(ci, c, s, [Vector2(-1.16 + i * 0.12, -0.50 + i * 0.24), Vector2(-0.62 + i * 0.05, -0.50 + i * 0.24)], col, 0.08)
			"jump":
				for i in 3:
					_t(ci, c, s, [Vector2(-0.30 - i * 0.22, 0.62 + i * 0.13), Vector2(-0.38 - i * 0.22, 0.67 + i * 0.13)], col, 0.11)
			"crouch":
				_t(ci, c, s, [Vector2(-0.62, -0.78), Vector2(-0.62, -0.34)], col, 0.11)
				_t(ci, c, s, [Vector2(-0.80, -0.50), Vector2(-0.62, -0.30), Vector2(-0.44, -0.50)], col, 0.11)
		return
	if que == "aim":
		_mira(ci, c, s, col)
		return
	_objeto(ci, String((estilo.get("armas", {}) as Dictionary).get(arma, estilo.get("ataque", "espada"))) if que == "fire" else que, c, s, col)


## Lo que lleva en la cabeza: distingue al personaje de cada juego.
func _gorro(ci: CanvasItem, h: Vector2, s: float, col: Color) -> void:
	match String(estilo.get("gorro", "")):
		"cintillo":      # cintillo con las puntas al viento
			_t(ci, h, s, [Vector2(-0.14, -0.10), Vector2(-0.36, -0.02), Vector2(-0.50, -0.12)], col, 0.07)
			_t(ci, h, s, [Vector2(-0.14, -0.06), Vector2(-0.34, 0.10)], col, 0.07)
		"melena":        # pelo largo y cintillo
			_poli(ci, h, s, [Vector2(0.10, -0.18), Vector2(-0.18, -0.18), Vector2(-0.42, 0.02), Vector2(-0.44, 0.24), Vector2(-0.10, 0.12)], col)
		"marino":        # gorro de marinero
			_poli(ci, h, s, [Vector2(-0.24, -0.12), Vector2(-0.20, -0.34), Vector2(0.22, -0.34), Vector2(0.24, -0.12)], col)
			_t(ci, h, s, [Vector2(-0.26, -0.12), Vector2(0.26, -0.12)], col, 0.07)
		"chupalla":      # sombrero de paja
			_t(ci, h, s, [Vector2(-0.42, -0.10), Vector2(0.42, -0.10)], col, 0.09)
			_poli(ci, h, s, [Vector2(-0.20, -0.10), Vector2(-0.16, -0.34), Vector2(0.16, -0.34), Vector2(0.20, -0.10)], col)
		"trenzas":
			_t(ci, h, s, [Vector2(-0.12, 0.0), Vector2(-0.32, 0.12), Vector2(-0.44, 0.34)], col, 0.10)
			ci.draw_circle(h + Vector2(-0.44, 0.38) * s, 0.08 * s, col)
		"piel":          # tocado triangular
			_poli(ci, h, s, [Vector2(-0.20, -0.08), Vector2(0.03, -0.46), Vector2(0.22, -0.08)], col)
		"casco":         # burbuja de astronauta
			ci.draw_arc(h, 0.29 * s, 0, TAU, 26, col, 0.06 * s, true)
			_t(ci, h, s, [Vector2(-0.38, 0.28), Vector2(-0.44, 0.60)], col, 0.18)
		"explorador":
			_t(ci, h, s, [Vector2(-0.32, -0.08), Vector2(0.34, -0.08)], col, 0.08)
			ci.draw_circle(h + Vector2(0, -0.10) * s, 0.21 * s, col)
		"visera":
			_t(ci, h, s, [Vector2(0.0, -0.10), Vector2(0.36, -0.08)], col, 0.10)
			_t(ci, h, s, [Vector2(0.0, -0.21), Vector2(0.0, -0.22)], col, 0.10)
		"punta":         # mechon parado
			_poli(ci, h, s, [Vector2(-0.18, -0.06), Vector2(-0.26, -0.32), Vector2(-0.06, -0.20), Vector2(0.02, -0.40), Vector2(0.10, -0.18), Vector2(0.24, -0.28), Vector2(0.17, -0.02)], col)
		"cuernos":
			_poli(ci, h, s, [Vector2(-0.16, -0.06), Vector2(-0.30, -0.42), Vector2(-0.02, -0.16)], col)
			_poli(ci, h, s, [Vector2(0.02, -0.16), Vector2(0.26, -0.42), Vector2(0.17, -0.04)], col)
		"antena":
			_poli(ci, h, s, [Vector2(-0.22, -0.20), Vector2(0.24, -0.20), Vector2(0.24, 0.18), Vector2(-0.22, 0.18)], col)
			_t(ci, h, s, [Vector2(0.0, -0.18), Vector2(-0.04, -0.40)], col, 0.06)
			ci.draw_circle(h + Vector2(-0.04, -0.42) * s, 0.08 * s, col)
		"orejas":
			_poli(ci, h, s, [Vector2(-0.18, -0.02), Vector2(-0.20, -0.38), Vector2(0.0, -0.15)], col)
			_poli(ci, h, s, [Vector2(0.0, -0.15), Vector2(0.18, -0.38), Vector2(0.18, 0.0)], col)


## Mira: el marco y el centro cambian en cada juego.
func _mira(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var lados := int(estilo.get("marco", 0))
	if lados < 3:
		ci.draw_arc(c, s * 0.80, 0, TAU, 40, col, s * 0.13, true)
	else:
		var p := PackedVector2Array()
		for i in lados + 1:
			p.append(c + Vector2.from_angle(TAU * i / lados - PI / 2) * s * 0.88)
		ci.draw_polyline(p, col, s * 0.13, true)
	match String(estilo.get("centro", "cruz")):
		"cruz":
			for i in 4:
				var d := Vector2.from_angle(PI / 2 * i)
				_t(ci, c, s, [d * 0.22, d * 0.98], col, 0.10)
		"punto":
			ci.draw_circle(c, s * 0.15, col)
			for i in 4:
				var d := Vector2.from_angle(PI / 2 * i)
				_t(ci, c, s, [d * 0.56, d * 1.06], col, 0.12)
		"ojo":
			var p := PackedVector2Array()
			for i in 25:
				var x := -0.52 + 1.04 * i / 24.0
				p.append(c + Vector2(x, -0.30 * cos(x / 0.52 * PI / 2)) * s)
			for i in 25:
				var x := 0.52 - 1.04 * i / 24.0
				p.append(c + Vector2(x, 0.30 * cos(x / 0.52 * PI / 2)) * s)
			ci.draw_polyline(p, col, s * 0.10, true)
			ci.draw_circle(c, s * 0.14, col)
		"arriba":
			_poli(ci, c, s, [Vector2(0, -0.52), Vector2(0.34, -0.10), Vector2(-0.34, -0.10)], col)
			_t(ci, c, s, [Vector2(0, -0.1), Vector2(0, 0.42)], col, 0.18)


## Ataques y poderes.
func _objeto(ci: CanvasItem, que: String, c: Vector2, s: float, col: Color) -> void:
	match que:
		"lanza":
			_t(ci, c, s, [Vector2(-0.80, 0.80), Vector2(0.40, -0.40)], col, 0.13)
			_poli(ci, c, s, [Vector2(0.90, -0.90), Vector2(0.62, -0.18), Vector2(0.38, -0.38), Vector2(0.18, -0.62)], col)
			_t(ci, c, s, [Vector2(0.12, -0.34), Vector2(0.34, -0.12)], col, 0.11)
		"cuchillas":     # dos hojas cruzadas
			for x: float in [-1.0, 1.0]:
				_poli(ci, c, s, [Vector2(0.86 * x, -0.88), Vector2(0.66 * x, -0.18), Vector2(-0.18 * x, 0.52), Vector2(-0.38 * x, 0.32), Vector2(0.36 * x, -0.50)], col)
				_t(ci, c, s, [Vector2(-0.36 * x, 0.42), Vector2(-0.70 * x, 0.76)], col, 0.18)
		"sable":
			_poli(ci, c, s, [Vector2(0.86, -0.90), Vector2(0.70, -0.24), Vector2(0.20, 0.28), Vector2(-0.26, 0.54), Vector2(-0.40, 0.34), Vector2(0.10, 0.02), Vector2(0.50, -0.42)], col)
			_t(ci, c, s, [Vector2(-0.58, 0.20), Vector2(-0.18, 0.68)], col, 0.12)
			_t(ci, c, s, [Vector2(-0.38, 0.46), Vector2(-0.76, 0.80)], col, 0.18)
		"hacha":
			_t(ci, c, s, [Vector2(-0.62, 0.86), Vector2(0.42, -0.76)], col, 0.14)
			_poli(ci, c, s, [Vector2(0.10, -0.62), Vector2(0.52, -0.94), Vector2(0.94, -0.46), Vector2(0.84, 0.10), Vector2(0.38, -0.20), Vector2(0.06, -0.26)], col)
		"farol":
			ci.draw_arc(c + Vector2(0, -0.52) * s, 0.26 * s, PI, TAU, 14, col, 0.09 * s, true)
			_poli(ci, c, s, [Vector2(-0.36, -0.50), Vector2(0.36, -0.50), Vector2(0.24, -0.32), Vector2(-0.24, -0.32)], col)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.28, -0.32) * s, c + Vector2(-0.36, 0.40) * s, c + Vector2(0.36, 0.40) * s, c + Vector2(0.28, -0.32) * s]), col, 0.10 * s, true)
			_poli(ci, c, s, [Vector2(-0.42, 0.40), Vector2(0.42, 0.40), Vector2(0.42, 0.60), Vector2(-0.42, 0.60)], col)
			_poli(ci, c, s, [Vector2(0.0, -0.20), Vector2(0.16, 0.10), Vector2(0.0, 0.30), Vector2(-0.16, 0.10)], col)
			for x: float in [-1.0, 1.0]:
				_t(ci, c, s, [Vector2(0.62 * x, -0.10), Vector2(0.88 * x, -0.20)], col, 0.09)
				_t(ci, c, s, [Vector2(0.62 * x, 0.18), Vector2(0.88 * x, 0.26)], col, 0.09)
		"huella":        # rastro de guanaco
			for q: Vector2 in [Vector2(-0.34, 0.40), Vector2(0.32, -0.30)]:
				for x: float in [-1.0, 1.0]:
					_poli(ci, c, s, [q + Vector2(0.05 * x, 0.28), q + Vector2(0.04 * x, -0.26), q + Vector2(0.16 * x, -0.42), q + Vector2(0.28 * x, -0.10), q + Vector2(0.24 * x, 0.24)], col)
		"rayo":          # pistola de rayos
			_poli(ci, c, s, [Vector2(-0.70, -0.42), Vector2(0.34, -0.42), Vector2(0.34, -0.04), Vector2(-0.18, -0.04), Vector2(-0.34, 0.62), Vector2(-0.70, 0.62), Vector2(-0.56, -0.04), Vector2(-0.70, -0.10)], col)
			for i in 3:
				_t(ci, c, s, [Vector2(0.44 + i * 0.17, -0.42 + i * 0.05), Vector2(0.44 + i * 0.17, -0.04 - i * 0.05)], col, 0.09)
			ci.draw_arc(c + Vector2(-0.12, 0.06) * s, 0.18 * s, -0.2, PI * 0.8, 10, col, 0.08 * s, true)
		"ballesta":
			_t(ci, c, s, [Vector2(-0.72, 0.72), Vector2(0.60, -0.60)], col, 0.13)
			_poli(ci, c, s, [Vector2(0.92, -0.92), Vector2(0.70, -0.38), Vector2(0.38, -0.70)], col)
			var p := PackedVector2Array()
			for i in 15:
				p.append(c + Vector2(-0.24, 0.24) * s + Vector2.from_angle(-PI / 4 - 1.25 + 2.5 * i / 14.0) * 0.80 * s)
			ci.draw_polyline(p, col, 0.12 * s, true)
			ci.draw_line(p[0], c + Vector2(-0.34, 0.34) * s, col, 0.05 * s, true)
			ci.draw_line(p[14], c + Vector2(-0.34, 0.34) * s, col, 0.05 * s, true)
		"honda":
			_t(ci, c, s, [Vector2(-0.10, 0.86), Vector2(-0.10, 0.20), Vector2(-0.52, -0.40)], col, 0.18)
			_t(ci, c, s, [Vector2(-0.10, 0.20), Vector2(0.32, -0.40)], col, 0.18)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-0.52, -0.40) * s, c + Vector2(-0.10, -0.12) * s, c + Vector2(0.32, -0.40) * s]), col, 0.06 * s, true)
			ci.draw_circle(c + Vector2(0.62, -0.68) * s, 0.20 * s, col)
			_t(ci, c, s, [Vector2(0.22, -0.72), Vector2(0.34, -0.71)], col, 0.07)
		"espada":
			_poli(ci, c, s, [Vector2(0.88, -0.88), Vector2(0.80, -0.50), Vector2(-0.18, 0.42), Vector2(-0.42, 0.18), Vector2(0.50, -0.80)], col)
			_t(ci, c, s, [Vector2(-0.62, 0.06), Vector2(-0.06, 0.62)], col, 0.14)
			_t(ci, c, s, [Vector2(-0.40, 0.40), Vector2(-0.78, 0.78)], col, 0.18)
		"palo":
			_poli(ci, c, s, [Vector2(0.74, -0.92), Vector2(0.92, -0.72), Vector2(0.62, -0.34), Vector2(-0.70, 0.86), Vector2(-0.86, 0.70), Vector2(0.34, -0.62)], col)
			_t(ci, c, s, [Vector2(0.22, -0.40), Vector2(0.10, -0.74)], col, 0.13)
			for i in 2:
				ci.draw_arc(c + Vector2(-0.5, 0.5) * s, (1.05 + i * 0.26) * s, -0.24, 0.24, 8, col, 0.08 * s, true)
		"garra":
			for i in 3:
				var x := -0.46 + i * 0.44
				_poli(ci, c, s, [Vector2(x + 0.34, -0.86), Vector2(x + 0.16, 0.10), Vector2(x - 0.30, 0.84), Vector2(x - 0.06, 0.02)], col)
		"cohete":
			_poli(ci, c, s, [Vector2(0.86, -0.86), Vector2(0.74, -0.24), Vector2(0.02, 0.46), Vector2(-0.46, -0.02), Vector2(0.24, -0.74)], col)
			_poli(ci, c, s, [Vector2(-0.36, -0.12), Vector2(-0.88, 0.06), Vector2(-0.44, 0.30)], col)
			_poli(ci, c, s, [Vector2(0.12, 0.36), Vector2(-0.06, 0.88), Vector2(-0.30, 0.44)], col)
			_t(ci, c, s, [Vector2(-0.52, 0.52), Vector2(-0.82, 0.82)], col, 0.16)
			ci.draw_circle(c + Vector2(0.30, -0.30) * s, 0.15 * s, Color(0.1, 0.1, 0.16, col.a))
		"empujon":
			_poli(ci, c, s, [Vector2(-0.30, -0.44), Vector2(0.24, -0.44), Vector2(0.34, -0.20), Vector2(0.34, 0.30), Vector2(0.16, 0.50), Vector2(-0.30, 0.50)], col)
			_t(ci, c, s, [Vector2(-0.86, 0.04), Vector2(-0.30, 0.04)], col, 0.34)
			for i in 3:
				var d := Vector2.from_angle(-0.7 + i * 0.7)
				_t(ci, c, s, [d * 0.62 + Vector2(0.06, 0), d * 0.92 + Vector2(0.06, 0)], col, 0.11)
		"pistola":       # pistola antigua
			_poli(ci, c, s, [Vector2(-0.44, -0.44), Vector2(0.92, -0.44), Vector2(0.92, -0.20), Vector2(0.10, -0.08), Vector2(-0.20, 0.10), Vector2(-0.52, 0.66), Vector2(-0.88, 0.50), Vector2(-0.60, -0.10)], col)
			_t(ci, c, s, [Vector2(-0.34, -0.46), Vector2(-0.50, -0.72)], col, 0.13)
			ci.draw_arc(c + Vector2(0.02, 0.04) * s, 0.18 * s, -0.4, PI * 0.8, 10, col, 0.08 * s, true)
		"bomba":
			ci.draw_circle(c + Vector2(-0.12, 0.20) * s, 0.60 * s, col)
			_t(ci, c, s, [Vector2(0.24, -0.30), Vector2(0.44, -0.62), Vector2(0.72, -0.62)], col, 0.13)
			for i in 3:
				var d := Vector2.from_angle(-1.1 + i * 0.9)
				_t(ci, c, s, [Vector2(0.72, -0.62) + d * 0.18, Vector2(0.72, -0.62) + d * 0.34], col, 0.07)
		"boleadora":
			for q: Vector2 in [Vector2(-0.60, 0.50), Vector2(0.66, 0.40), Vector2(0.10, -0.66)]:
				_t(ci, c, s, [Vector2(0.02, 0.10), q], col, 0.08)
				ci.draw_circle(c + q * s, 0.25 * s, col)
		"rama":          # rama con espinas
			_t(ci, c, s, [Vector2(-0.74, 0.80), Vector2(-0.18, 0.26), Vector2(0.18, -0.28), Vector2(0.78, -0.82)], col, 0.15)
			for q: Array in [[Vector2(-0.40, 0.46), Vector2(-0.70, 0.16)], [Vector2(-0.06, 0.08), Vector2(-0.34, -0.24)], [Vector2(0.24, -0.34), Vector2(0.02, -0.70)], [Vector2(-0.20, 0.30), Vector2(0.18, 0.44)], [Vector2(0.10, -0.14), Vector2(0.50, 0.00)], [Vector2(0.46, -0.52), Vector2(0.84, -0.40)]]:
				var d: Vector2 = (q[1] - q[0]).orthogonal() * 0.22
				_poli(ci, c, s, [q[0] + d, q[1], q[0] - d], col)
		"antorcha":
			_t(ci, c, s, [Vector2(-0.50, 0.86), Vector2(0.06, 0.04)], col, 0.20)
			_poli(ci, c, s, [Vector2(0.52, -0.94), Vector2(0.72, -0.34), Vector2(0.52, 0.02), Vector2(0.10, 0.16), Vector2(-0.20, -0.10), Vector2(-0.16, -0.44), Vector2(0.10, -0.34), Vector2(0.22, -0.70)], col)
		"pico":
			_t(ci, c, s, [Vector2(-0.62, 0.80), Vector2(0.30, -0.36)], col, 0.15)
			_poli(ci, c, s, [Vector2(-0.52, -0.70), Vector2(0.10, -0.76), Vector2(0.58, -0.42), Vector2(0.84, 0.36), Vector2(0.40, -0.12), Vector2(0.02, -0.46)], col)
		"viento":        # aliento o soplo
			for i in 3:
				var y := -0.42 + i * 0.42
				_t(ci, c, s, [Vector2(-0.80 + i * 0.12, y), Vector2(0.30, y)], col, 0.12)
				ci.draw_arc(c + Vector2(0.30, y - 0.16 * (1 if i < 2 else -1)) * s, 0.16 * s, -PI / 2, PI / 2, 10, col, 0.12 * s, true)
		"estrella":
			var p := []
			for i in 10:
				p.append(Vector2.from_angle(TAU * i / 10 - PI / 2) * (0.92 if i % 2 == 0 else 0.40))
			_poli(ci, c, s, p, col)
		"luna":          # paso al otro mundo
			var p := []
			for i in 17:
				p.append(Vector2.from_angle(PI * 0.35 + PI * 1.3 * i / 16.0) * 0.86)
			for i in 17:
				p.append(Vector2(0.34, 0) + Vector2.from_angle(PI * 1.60 - PI * 1.2 * i / 16.0) * 0.64)
			_poli(ci, c, s, p, col)
		"llama":
			_poli(ci, c, s, [Vector2(0.08, -0.94), Vector2(0.52, -0.22), Vector2(0.62, 0.28), Vector2(0.36, 0.76), Vector2(-0.30, 0.80), Vector2(-0.62, 0.34), Vector2(-0.52, -0.16), Vector2(-0.24, 0.08), Vector2(-0.20, -0.44)], col)
			_poli(ci, c, s, [Vector2(0.04, 0.02), Vector2(0.28, 0.40), Vector2(0.10, 0.70), Vector2(-0.18, 0.66), Vector2(-0.24, 0.38)], Color(0.1, 0.08, 0.12, 0.75 * col.a))
		"codo":
			_t(ci, c, s, [Vector2(-0.70, 0.70), Vector2(0.46, 0.06), Vector2(-0.22, -0.58)], col, 0.30)
			for i in 3:
				var d := Vector2.from_angle(-0.8 + i * 0.7)
				_t(ci, c, s, [Vector2(0.46, 0.06) + d * 0.28, Vector2(0.46, 0.06) + d * 0.50], col, 0.10)
		"barril":
			_poli(ci, c, s, [Vector2(-0.42, -0.76), Vector2(0.42, -0.76), Vector2(0.62, 0.0), Vector2(0.42, 0.76), Vector2(-0.42, 0.76), Vector2(-0.62, 0.0)], col)
			for y: float in [-0.36, 0.36]:
				ci.draw_line(c + Vector2(-0.56, y) * s, c + Vector2(0.56, y) * s, Color(0.1, 0.1, 0.16, col.a), 0.11 * s, true)
		"paso":          # impulso
			for i in 2:
				var x := -0.40 + i * 0.56
				_t(ci, c, s, [Vector2(x - 0.22, -0.56), Vector2(x + 0.30, 0.0), Vector2(x - 0.22, 0.56)], col, 0.20)
		"cambio":        # cambiar de arma
			for x: float in [-1.0, 1.0]:
				ci.draw_arc(c, 0.66 * s, 0.35 if x > 0 else PI + 0.35, PI - 0.35 if x > 0 else TAU - 0.35, 16, col, 0.15 * s, true)
				_poli(ci, c, s, [Vector2(-0.92 * x, 0.18 * x), Vector2(-0.36 * x, 0.14 * x), Vector2(-0.66 * x, -0.26 * x)], col)
		"robot":
			_poli(ci, c, s, [Vector2(-0.56, -0.40), Vector2(0.56, -0.40), Vector2(0.56, 0.52), Vector2(-0.56, 0.52)], col)
			for x: float in [-0.26, 0.26]:
				ci.draw_circle(c + Vector2(x, -0.02) * s, 0.12 * s, Color(0.1, 0.1, 0.16, col.a))
				_t(ci, c, s, [Vector2(x * 3.0, -0.10), Vector2(x * 3.0, 0.24)], col, 0.14)
			_t(ci, c, s, [Vector2(0, -0.40), Vector2(0, -0.78)], col, 0.10)
			ci.draw_circle(c + Vector2(0, -0.82) * s, 0.12 * s, col)
