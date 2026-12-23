extends RefCounted
## Datos y geometria del recorrido de cada etapa. Todo el juego trabaja en coordenadas de pista:
##   d = metros recorridos por el centro (en el circulo sigue sumando en la 2a vuelta), x = lateral (+ derecha).
## world() pasa de pista a mundo y track_of() al reves; asi la IA, la camara y el HUD sirven para cualquier forma.
##
## Campos de una etapa: sections (tramos: best = animal recomendado, marcado con "!" en el HUD), profile (altura del
## suelo [d, y]), floors (donde hay suelo), voids (donde no: con lanes = carriles de plataformas) e items (obstaculos;
## los construye track.gd). En el circulo, floors / voids / items se dan para UNA vuelta.

const TRACK_W := 14.0
const STEP_X := 5.75         # escaleras a los lados del muro
const PAD_LANES := [-4.5, 0.0, 4.5]
const COUNT := 3
const NAMES := ["LA CARRERA", "LA SUBIDA", "EL CÍRCULO"]

var index := 0
var name := ""
var finish_d := 410.0
var wall_d := -100.0         # cara frontal del muro
var circle := false
var radius := 45.0
var laps := 1
var lap_len := 0.0
var sections: Array = []
var profile: Array = [[-200.0, 0.0], [1000.0, 0.0]]
var steps: Array = []        # [desde, hasta] de los escalones
var floors: Array = []
var voids: Array = []
var items: Array = []
var max_time := 200.0
var sky_top := Color(0.33, 0.5, 0.98)
var sky_horizon := Color(0.98, 0.78, 0.93)
var floor_a := Color(0.95, 0.5, 0.78)
var floor_b := Color(0.68, 0.52, 0.98)


static func make(i: int) -> RefCounted:
	var l = load("res://scripts/world/level_data.gd").new()
	l.index = i
	l.name = NAMES[i]
	match i:
		0: l._carrera()
		1: l._subida()
		2: l._circulo()
	return l


static func _sec(id: String, from: float, title: String, best: String, alt: String, hint: String) -> Dictionary:
	return {"id": id, "from": from, "name": title, "best": best, "alt": alt, "hint": hint}


# ---------------------------------------------------------------- etapa 1
func _carrera() -> void:
	finish_d = 410.0
	wall_d = 185.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "perro", ""),
		_sec("hurdles", 22.0, "VALLAS", "perro", "gato", "Salta las vallas. El PERRO es el mas rapido"),
		_sec("sweepers", 92.0, "BARRAS GIRATORIAS", "gato", "mono", "Salta las barras. El GATO tiene doble salto"),
		_sec("wall", 170.0, "EL MURO", "mono", "pajaro", "El MONO trepa el muro. Sin mono: escaleras a los lados"),
		_sec("platforms", 196.0, "PLATAFORMAS", "pajaro", "gato", "Cuidado con el vacio! El PAJARO vuela (mantener SALTO)"),
		_sec("pushers", 268.0, "EMPUJADORES", "gato", "perro", "Esquiva los bloques. Al GATO casi no lo mueven"),
		_sec("sprint", 348.0, "SPRINT FINAL", "perro", "perro", "Corre a la META! El PERRO vuela por el suelo"),
	]
	floors = [[-12.0, 205.0], [262.0, 444.0]]
	voids = [{"from": 205.0, "to": 262.0, "lanes": PAD_LANES}]
	for k in 5:
		items.append({"t": "hurdle", "d": 34.0 + k * 12.0})
	items.append({"t": "sweeper", "d": 108.0, "speed": 1.7, "arms": 1})
	items.append({"t": "sweeper", "d": 132.0, "speed": -1.9, "arms": 2})
	items.append({"t": "sweeper", "d": 156.0, "speed": 2.4, "arms": 1})
	items.append({"t": "wall", "d": 185.0, "tops": [1.0, 2.0, 3.2]})
	items.append({"t": "pads", "d": 209.5, "rows": 9, "len": 3.0, "bob": 0.0})
	for c in [[284.0, 1.3, 0.0], [298.0, 1.7, 2.0], [312.0, 1.5, 4.0], [324.0, 2.0, 1.0], [336.0, 1.2, 3.0]]:
		items.append({"t": "pusher", "d": c[0], "speed": c[1], "phase": c[2]})


# ---------------------------------------------------------------- etapa 2: cuesta arriba hasta la cima
func _subida() -> void:
	finish_d = 410.0
	wall_d = 300.0
	max_time = 240.0
	sky_top = Color(0.25, 0.62, 0.95)
	sky_horizon = Color(1.0, 0.86, 0.66)
	floor_a = Color(0.3, 0.62, 0.3)
	floor_b = Color(0.82, 0.58, 0.25)
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "perro", ""),
		_sec("ramp", 22.0, "LA RAMPA", "perro", "gato", "¡Cuesta arriba! Salta las vallas"),
		_sec("steps", 90.0, "ESCALONES", "mono", "gato", "Salta de escalón en escalón. El MONO salta alto"),
		_sec("balls", 141.0, "BOLAS RODANTES", "gato", "mono", "Esquiva o salta las bolas que bajan rodando"),
		_sec("platforms", 217.0, "PLATAFORMAS QUE FLOTAN", "pajaro", "gato", "¡Suben y bajan! El PAJARO vuela (mantener SALTO)"),
		_sec("wall", 278.0, "EL GRAN MURO", "mono", "pajaro", "El MONO trepa. Sin mono: escaleras a los lados"),
		_sec("sweepers", 312.0, "BARRAS EN LA CUMBRE", "gato", "mono", "Salta las barras. El GATO tiene doble salto"),
		_sec("sprint", 349.0, "A LA CIMA", "perro", "perro", "¡Último esfuerzo! La META esta arriba"),
	]
	profile = [[-12.0, 0.0], [25.0, 0.0], [85.0, 15.0], [95.0, 15.0], [131.0, 24.0], [145.0, 24.0], [215.0, 38.0],
		[225.0, 38.0], [275.5, 39.8], [300.0, 39.8], [300.0, 44.8], [350.0, 44.8], [395.0, 56.0], [444.0, 56.0]]
	steps = [95.0, 131.0]
	floors = [[-12.0, 225.0], [275.5, 444.0]]
	voids = [{"from": 225.0, "to": 275.5, "lanes": PAD_LANES}]
	items = [
		{"t": "hurdle", "d": 38.0, "x": -3.0, "w": 8.0}, {"t": "hurdle", "d": 50.0, "x": 3.0, "w": 8.0},
		{"t": "hurdle", "d": 62.0}, {"t": "hurdle", "d": 74.0},
		{"t": "steps", "d": 95.0, "n": 9, "len": 4.0, "rise": 1.0},
		{"t": "balls", "from": 146.0, "to": 214.0, "n": 8, "speed": 8.5},
		{"t": "pads", "d": 229.25, "rows": 8, "len": 3.5, "bob": 0.3},
		{"t": "wall", "d": 300.0, "tops": [1.0, 2.0, 3.0, 4.0, 5.0]},
		{"t": "sweeper", "d": 322.0, "speed": 1.8, "arms": 1}, {"t": "sweeper", "d": 340.0, "speed": -2.0, "arms": 2},
		{"t": "hurdle", "d": 364.0}, {"t": "hurdle", "d": 380.0},
	]


# ---------------------------------------------------------------- etapa 3: circulo, 2 vueltas
func _circulo() -> void:
	circle = true
	radius = 45.0
	laps = 2
	lap_len = TAU * radius       # 282,7 m
	finish_d = lap_len * laps + 12.0
	max_time = 260.0
	sky_top = Color(0.42, 0.3, 0.85)
	sky_horizon = Color(1.0, 0.66, 0.72)
	floor_a = Color(0.22, 0.5, 0.82)
	floor_b = Color(0.85, 0.42, 0.3)
	var one := [
		_sec("start", 0.0, "SALIDA", "perro", "perro", ""),
		_sec("hurdles", 30.0, "VALLAS EN CURVA", "perro", "gato", "Por dentro el camino es más corto"),
		_sec("sweepers", 88.0, "BARRAS GIRATORIAS", "gato", "mono", "Salta las barras. El GATO tiene doble salto"),
		_sec("gaps", 145.0, "HUECOS", "pajaro", "gato", "Salta los huecos antes del borde"),
		_sec("pushers", 195.0, "EMPUJADORES", "gato", "perro", "Esquiva los bloques. Al GATO casi no lo mueven"),
		_sec("sprint", 248.0, "CURVA FINAL", "perro", "perro", "¡A toda velocidad!"),
	]
	for k in laps:
		for s in one:
			var c: Dictionary = s.duplicate()
			c["from"] = float(s["from"]) + lap_len * k
			if k > 0 and c["id"] == "start":
				c["name"] = "ÚLTIMA VUELTA"
				c["hint"] = "Una vuelta más y llegas a la META"
			sections.append(c)
	floors = [[182.5 - lap_len, 155.0], [158.5, 167.0], [170.5, 179.0]]
	voids = [{"from": 155.0, "to": 158.5}, {"from": 167.0, "to": 170.5}, {"from": 179.0, "to": 182.5}]
	for k in 4:
		items.append({"t": "hurdle", "d": 40.0 + k * 12.0})
	items.append({"t": "sweeper", "d": 104.0, "speed": 1.8, "arms": 1})
	items.append({"t": "sweeper", "d": 128.0, "speed": -1.9, "arms": 2})
	for c in [[207.0, 1.4, 0.0], [221.0, 1.8, 2.0], [235.0, 1.5, 4.0]]:
		items.append({"t": "pusher", "d": c[0], "speed": c[1], "phase": c[2]})


# ---------------------------------------------------------------- consultas
func section_at(d: float) -> int:
	for i in range(sections.size() - 1, -1, -1):
		if d >= float(sections[i]["from"]):
			return i
	return 0


func lap_at(d: float) -> int:
	return clampi(int(floor((d - 12.0) / lap_len)) + 1, 1, laps) if circle else 1


## Altura del suelo en d (en los vacios, la linea recta entre ambos bordes).
func floor_y(d: float) -> float:
	for i in range(profile.size() - 1, 0, -1):
		var a: Array = profile[i - 1]
		var b: Array = profile[i]
		if d >= float(a[0]) and float(b[0]) > float(a[0]):
			return lerpf(a[1], b[1], clampf((d - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0))
	return profile[0][1]


## Pendiente (m de subida por m) de las rampas lisas; 0 en llano, vacios y escalones.
func slope(d: float) -> float:
	if steps.size() == 2 and d > float(steps[0]) - 4.0 and d < float(steps[1]):
		return 0.0
	if not void_at(d, 0.0).is_empty():
		return 0.0
	for i in range(1, profile.size()):
		var a: Array = profile[i - 1]
		var b: Array = profile[i]
		if d >= float(a[0]) and d < float(b[0]):
			return (float(b[1]) - float(a[1])) / (float(b[0]) - float(a[0]))
	return 0.0


## Vacio en d (o que empieza dentro de "before" metros); {} si hay suelo.
func void_at(d: float, before: float) -> Dictionary:
	var dd := fposmod(d, lap_len) if circle else d
	for v in voids:
		if dd > float(v["from"]) - before and dd < float(v["to"]):
			return v
	return {}


func world(d: float, x: float, y: float) -> Vector3:
	if not circle:
		return Vector3(x, y, -d)
	var a := d / radius
	return Vector3(-radius + (radius + x) * cos(a), y, -(radius + x) * sin(a))


## Giro (rotation.y) de la pista en d: el -Z local apunta hacia adelante y el +X a la derecha.
func yaw(d: float) -> float:
	return d / radius if circle else 0.0


func basis_at(d: float) -> Basis:
	return Basis(Vector3.UP, yaw(d))


## Mundo -> pista (d, x). near = d anterior, para seguir sumando al dar otra vuelta.
func track_of(pos: Vector3, near: float) -> Vector2:
	if not circle:
		return Vector2(-pos.z, pos.x)
	var v := Vector2(pos.x + radius, -pos.z)
	var d := v.angle() * radius
	d += roundf((near - d) / lap_len) * lap_len
	return Vector2(d, v.length() - radius)
