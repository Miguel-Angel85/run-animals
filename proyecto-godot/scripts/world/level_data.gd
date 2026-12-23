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
const COUNT := 10
const NAMES := ["LA CARRERA", "LA SUBIDA", "EL CÍRCULO", "EL HIELO", "LA SELVA", "LOS RÁPIDOS", "EL VOLCÁN", "BOSQUE NOCTURNO", "LA FÁBRICA", "EL CASTILLO"]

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
var zones: Array = []         # suelo especial: {from, to, kind: "ice" / "water" / "belt", vx, vd (arrastre en m/s), color, arrow}
var sway := 0.0              # la pista serpentea: metros hacia los lados...
var sway_len := 180.0        # ...cada tantos metros
var theme := ""              # decorado (track.gd)
var sea := Color(0, 0, 0, 0) # color del mar / lava / niebla de abajo
var sun := 0.95
var ambient := 0.55
var night := false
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
		3: l._hielo()
		4: l._selva()
		5: l._rapidos()
		6: l._volcan()
		7: l._bosque()
		8: l._fabrica()
		9: l._castillo()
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


# ---------------------------------------------------------------- piezas de las etapas 4 a 10
## Vacio con filas de 3 plataformas cada 6 m (kind: ver trick_pad.gd). Ocupa rows * 6 + 2,5 m; devuelve donde termina.
func _pads(from: float, rows: int, kind: String) -> float:
	var to := from + rows * 6.0 + 2.5
	voids.append({"from": from, "to": to, "lanes": PAD_LANES})
	items.append({"t": "pads", "d": from + 4.25, "rows": rows, "len": 3.5, "bob": 0.0, "kind": kind,
		"lanes": [-3.6, 3.6] if kind == "raft" else PAD_LANES})
	return to


## Hueco ancho: se salta de una vez con un salto largo, o en dos por las plataformas de los lados.
func _gap(from: float, w: float) -> void:
	voids.append({"from": from, "to": from + w, "lanes": [-4.5, 4.5]})
	items.append({"t": "pads", "d": from + w * 0.5, "rows": 1, "len": w - 5.0, "bob": 0.0, "kind": "static", "lanes": [-4.5, 4.5]})


func _zone(kind: String, from: float, to: float, vx := 0.0, vd := 0.0) -> void:
	var col := {"ice": Color(0.45, 0.72, 0.92), "water": Color(0.12, 0.42, 0.85), "belt": Color(0.24, 0.25, 0.33)}
	var arrow := Color(0.75, 0.9, 1.0) if kind == "water" else Color(1.0, 0.8, 0.2)
	zones.append({"kind": kind, "from": from, "to": to, "vx": vx, "vd": vd, "color": col[kind], "arrow": arrow})


func _row(type: String, ds: Array, extra := {}) -> void:
	for i in ds.size():
		var it := {"t": type, "d": ds[i], "phase": i * 1.7}
		it.merge(extra, true)
		items.append(it)


## Cierra la etapa: META y suelo en todo lo que no es vacio.
func _close(finish: float) -> void:
	finish_d = finish
	max_time = 260.0
	floors = []
	var a := -12.0
	for v in voids:
		floors.append([a, v["from"]])
		a = v["to"]
	floors.append([a, finish + 34.0])


# ---------------------------------------------------------------- etapa 4: hielo
func _hielo() -> void:
	theme = "ice"
	sky_top = Color(0.35, 0.6, 0.95)
	sky_horizon = Color(0.85, 0.93, 1.0)
	floor_a = Color(0.62, 0.72, 0.85)
	floor_b = Color(0.5, 0.6, 0.8)
	sea = Color(0.2, 0.45, 0.7)
	wall_d = 326.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("lake", 22.0, "LAGO CONGELADO", "pinguino", "gato", "¡Resbala! El PINGÜINO se desliza sin patinar"),
		_sec("balls", 98.0, "BOLAS DE NIEVE", "gato", "ciervo", "Esquiva o salta las bolas que bajan rodando"),
		_sec("platforms", 168.0, "PLACAS QUE SE ROMPEN", "pajaro", "gato", "¡No te quedes quieto! El hielo se cae al pisarlo"),
		_sec("slide", 230.0, "EL TOBOGÁN", "pinguino", "gato", "Cuesta abajo sobre hielo. Cuidado con los carámbanos"),
		_sec("wall", 305.0, "MURO DE HIELO", "mono", "pajaro", "El MONO trepa. Sin mono: escaleras a los lados"),
		_sec("sprint", 340.0, "PISTA DE PATINAJE", "pinguino", "leopardo", "Último tramo resbaloso hasta la META"),
	]
	profile = [[-12.0, 0.0], [102.0, 0.0], [162.0, 11.0], [238.0, 11.0], [298.0, -4.0], [450.0, -4.0]]
	_zone("ice", 26.0, 94.0)
	_zone("ice", 236.0, 300.0)
	_zone("ice", 344.0, 394.0)
	_row("hurdle", [38.0, 82.0])
	_row("sweeper", [52.0], {"speed": 1.6, "arms": 1})
	_row("sweeper", [69.0], {"speed": -1.6, "arms": 1})
	items.append({"t": "balls", "from": 104.0, "to": 161.0, "n": 7, "speed": 8.0, "r": 0.8, "colors": [Color(0.95, 0.97, 1.0)]})
	_pads(178.0, 8, "crumble")
	_row("pendulum", [254.0, 270.0, 286.0], {"style": "ice", "speed": 1.7})
	items.append({"t": "wall", "d": 326.0, "tops": [1.0, 2.0, 3.2]})
	_row("hurdle", [358.0, 376.0])
	_close(400.0)


# ---------------------------------------------------------------- etapa 5: selva
func _selva() -> void:
	theme = "jungle"
	sky_top = Color(0.2, 0.6, 0.75)
	sky_horizon = Color(0.85, 0.95, 0.6)
	floor_a = Color(0.32, 0.56, 0.24)
	floor_b = Color(0.6, 0.46, 0.26)
	sea = Color(0.12, 0.4, 0.25)
	sway = 9.0
	sway_len = 170.0
	wall_d = 246.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("hurdles", 22.0, "TRONCOS CAÍDOS", "ciervo", "perro", "Salta los troncos. El CIERVO salta lejos"),
		_sec("swing", 74.0, "TRONCOS COLGANTES", "leopardo", "gato", "Espera a que el tronco pase y cruza"),
		_sec("gaps", 150.0, "BARRANCOS", "ciervo", "buho", "El CIERVO los cruza de un salto; los demás, por los lados"),
		_sec("wall", 224.0, "MURO DE LIANAS", "mono", "pajaro", "El MONO trepa por las lianas. Sin mono: escaleras"),
		_sec("balls", 260.0, "COCOS RODANTES", "gato", "ciervo", "Los cocos bajan por la ladera: esquiva o salta"),
		_sec("platforms", 318.0, "COPAS DE LOS ÁRBOLES", "buho", "pajaro", "Suben y bajan. El BÚHO planea (mantener SALTO)"),
		_sec("sprint", 384.0, "SENDERO FINAL", "leopardo", "perro", "¡A fondo! El LEOPARDO acelera si no choca"),
	]
	profile = [[-12.0, 0.0], [264.0, 0.0], [312.0, 10.0], [480.0, 10.0]]
	_row("log", [36.0, 48.0, 60.0])
	_row("pendulum", [92.0, 106.0, 120.0, 134.0], {"style": "log", "speed": 1.7})
	_gap(162.0, 8.0)
	_gap(184.0, 8.0)
	_gap(206.0, 8.0)
	items.append({"t": "wall", "d": 246.0, "tops": [1.2, 2.4, 3.6, 4.6]})
	items.append({"t": "balls", "from": 266.0, "to": 311.0, "n": 7, "speed": 8.0, "r": 0.6, "colors": [Color(0.45, 0.28, 0.15), Color(0.55, 0.36, 0.2)]})
	_pads(326.0, 8, "bob")
	_row("log", [400.0, 414.0])
	_close(430.0)


# ---------------------------------------------------------------- etapa 6: rio
func _rapidos() -> void:
	theme = "river"
	sky_top = Color(0.3, 0.65, 1.0)
	sky_horizon = Color(0.9, 0.97, 1.0)
	floor_a = Color(0.75, 0.62, 0.38)
	floor_b = Color(0.62, 0.5, 0.32)
	sea = Color(0.1, 0.4, 0.75)
	sway = 11.0
	sway_len = 210.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("current", 22.0, "LA CORRIENTE", "pinguino", "gato", "El agua te arrastra de lado. El PINGÜINO nada rápido"),
		_sec("waves", 102.0, "LAS OLAS", "gato", "pinguino", "Salta cada ola cuando se acerque"),
		_sec("platforms", 174.0, "LAS BALSAS", "pajaro", "gato", "Se mueven de lado: salta cuando estén cerca"),
		_sec("steps", 242.0, "LA CASCADA", "mono", "gato", "Sube los escalones contra la corriente"),
		_sec("sweepers", 284.0, "REMOLINOS", "gato", "ciervo", "Salta las barras sin que te lleve el agua"),
		_sec("gaps", 332.0, "SALTOS DEL RÍO", "ciervo", "buho", "El CIERVO cruza de un salto; los demás, por los lados"),
		_sec("sprint", 384.0, "CORRIENTE A FAVOR", "pinguino", "leopardo", "¡El río te empuja hacia la META!"),
	]
	profile = [[-12.0, 0.0], [250.0, 0.0], [274.0, 6.0], [390.0, 6.0], [424.0, 1.0], [480.0, 1.0]]
	steps = [250.0, 274.0]
	_zone("water", 28.0, 60.0, 2.6)
	_zone("water", 66.0, 98.0, -2.6)
	_zone("water", 106.0, 170.0, 0.0, -1.0)
	_zone("water", 290.0, 328.0, 1.6)
	_zone("water", 388.0, 426.0, 0.0, 3.0)
	_row("hurdle", [44.0], {"x": -3.0, "w": 8.0})
	_row("hurdle", [82.0], {"x": 3.0, "w": 8.0})
	items.append({"t": "waves", "from": 107.0, "to": 169.0, "n": 4, "speed": 5.0})
	_pads(184.0, 8, "raft")
	items.append({"t": "steps", "d": 250.0, "n": 6, "len": 4.0, "rise": 1.0})
	_row("sweeper", [300.0], {"speed": 1.7, "arms": 1})
	_row("sweeper", [318.0], {"speed": -1.8, "arms": 2})
	_gap(344.0, 8.0)
	_gap(366.0, 8.0)
	_close(436.0)


# ---------------------------------------------------------------- etapa 7: volcan
func _volcan() -> void:
	theme = "volcano"
	sky_top = Color(0.28, 0.12, 0.2)
	sky_horizon = Color(0.95, 0.42, 0.2)
	floor_a = Color(0.36, 0.28, 0.34)
	floor_b = Color(0.5, 0.34, 0.32)
	sea = Color(1.0, 0.35, 0.05)
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("jets", 22.0, "CHORROS DE LAVA", "gato", "perro", "Si burbujea, va a salir lava: cambia de carril"),
		_sec("rocks", 96.0, "LLUVIA DE ROCAS", "leopardo", "perro", "Las sombras avisan donde caerá cada roca"),
		_sec("platforms", 168.0, "SUELO QUE SE DESMORONA", "pajaro", "gato", "Las piedras se caen al pisarlas. ¡No pares!"),
		_sec("steps", 234.0, "ESCALERA DE PIEDRA", "mono", "gato", "Salta de escalón en escalón"),
		_sec("balls", 286.0, "BOLAS DE FUEGO", "gato", "ciervo", "Bajan rodando desde el cráter: esquiva o salta"),
		_sec("gaps", 360.0, "GRIETAS", "ciervo", "buho", "El CIERVO cruza de un salto; los demás, por los lados"),
		_sec("sprint", 404.0, "EL CRÁTER", "leopardo", "perro", "Un último chorro de lava y la META"),
	]
	profile = [[-12.0, 0.0], [100.0, 0.0], [160.0, 10.0], [242.0, 10.0], [278.0, 19.0], [292.0, 19.0], [352.0, 30.0], [490.0, 30.0]]
	steps = [242.0, 278.0]
	_row("jets", [38.0, 51.0, 64.0, 77.0])
	_row("rock", [106.0, 113.0, 120.0, 127.0, 134.0, 141.0, 148.0, 155.0])
	_pads(178.0, 8, "crumble")
	items.append({"t": "steps", "d": 242.0, "n": 9, "len": 4.0, "rise": 1.0})
	items.append({"t": "balls", "from": 293.0, "to": 351.0, "n": 8, "speed": 8.5, "r": 0.65, "colors": [Color(1.0, 0.35, 0.08), Color(1.0, 0.6, 0.1)]})
	_gap(370.0, 7.5)
	_gap(390.0, 7.5)
	_row("jets", [418.0], {"phase": 0.8})
	_close(440.0)


# ---------------------------------------------------------------- etapa 8: bosque de noche
func _bosque() -> void:
	theme = "night"
	night = true
	sun = 0.22
	ambient = 0.3
	sky_top = Color(0.03, 0.04, 0.14)
	sky_horizon = Color(0.16, 0.12, 0.34)
	floor_a = Color(0.3, 0.36, 0.55)
	floor_b = Color(0.4, 0.3, 0.55)
	sea = Color(0.06, 0.07, 0.2)
	sway = 10.0
	sway_len = 190.0
	wall_d = 234.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "buho", ""),
		_sec("ghosts", 22.0, "FANTASMAS", "buho", "gato", "Cruzan de lado a lado. El BÚHO ve en la oscuridad"),
		_sec("platforms", 90.0, "PLATAFORMAS FANTASMA", "pajaro", "gato", "Aparecen y desaparecen: si parpadea, salta ya"),
		_sec("swing", 156.0, "TRONCOS EN LA NIEBLA", "gato", "leopardo", "Espera a que el tronco pase y cruza"),
		_sec("wall", 212.0, "EL MURO OSCURO", "mono", "pajaro", "El MONO trepa. Sin mono: escaleras a los lados"),
		_sec("gaps", 246.0, "EL ABISMO", "buho", "ciervo", "El BÚHO planea muy lejos (mantener SALTO)"),
		_sec("dance", 302.0, "BAILE DE FANTASMAS", "gato", "leopardo", "Mira su ritmo y pasa entre ellos"),
		_sec("sprint", 360.0, "HACIA LA LUZ", "leopardo", "perro", "¡Corre a la META!"),
	]
	_row("ghosts", [40.0, 54.0, 68.0, 82.0], {"speed": 1.0})
	_pads(100.0, 8, "blink")
	_row("pendulum", [172.0, 186.0, 200.0], {"style": "log", "speed": 1.6})
	items.append({"t": "wall", "d": 234.0, "tops": [1.0, 2.0, 3.2]})
	_gap(258.0, 9.0)
	_gap(282.0, 9.0)
	_row("ghosts", [316.0, 328.0, 340.0, 352.0], {"speed": 1.35})
	_row("hurdle", [374.0])
	_close(396.0)


# ---------------------------------------------------------------- etapa 9: fabrica
func _fabrica() -> void:
	theme = "factory"
	sky_top = Color(0.5, 0.45, 0.85)
	sky_horizon = Color(1.0, 0.85, 0.6)
	floor_a = Color(0.85, 0.5, 0.2)
	floor_b = Color(0.3, 0.55, 0.62)
	sea = Color(0.55, 0.45, 0.65)
	wall_d = 322.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("belts", 22.0, "CINTAS TRANSPORTADORAS", "leopardo", "perro", "Las flechas muestran hacia dónde te llevan"),
		_sec("hammers", 114.0, "MARTILLOS", "gato", "perro", "Golpean por turnos: cruza cuando suban"),
		_sec("tramps", 176.0, "TRAMPOLINES", "ciervo", "buho", "Pisa el trampolín y vuela sobre el hueco"),
		_sec("pushers", 248.0, "EMPUJADORES", "gato", "perro", "Esquiva los bloques. Al GATO casi no lo mueven"),
		_sec("wall", 300.0, "LA CAJA GIGANTE", "mono", "pajaro", "Usa el trampolín del centro, trepa o sube por los lados"),
		_sec("sweepers", 336.0, "MEZCLADORAS", "gato", "ciervo", "Salta las barras con la cinta en contra"),
		_sec("sprint", 386.0, "CINTA RÁPIDA", "leopardo", "perro", "¡La cinta te lanza hacia la META!"),
	]
	_zone("belt", 28.0, 56.0, 0.0, -3.5)
	_zone("belt", 58.0, 84.0, 0.0, 4.0)
	_zone("belt", 86.0, 97.0, 3.5)
	_zone("belt", 98.0, 109.0, -3.5)
	_zone("belt", 340.0, 380.0, 0.0, -2.0)
	_zone("belt", 388.0, 416.0, 0.0, 5.0)
	_row("hurdle", [42.0, 72.0])
	_row("hammers", [128.0, 140.0, 152.0, 164.0])
	for d in [188.0, 210.0, 232.0]:
		voids.append({"from": d, "to": d + 7.0})
		items.append({"t": "tramp", "d": d - 0.9, "w": 14.0, "power": 14.0})
	for c in [[262.0, 1.4, 0.0], [275.0, 1.8, 2.0], [288.0, 1.5, 4.0]]:
		items.append({"t": "pusher", "d": c[0], "speed": c[1], "phase": c[2]})
	items.append({"t": "wall", "d": 322.0, "tops": [1.3, 2.6, 4.0]})
	items.append({"t": "tramp", "d": 319.4, "w": 5.0, "power": 14.5})
	_row("sweeper", [350.0], {"speed": 1.8, "arms": 1})
	_row("sweeper", [368.0], {"speed": -1.9, "arms": 2})
	_close(424.0)


# ---------------------------------------------------------------- etapa 10: castillo
func _castillo() -> void:
	theme = "castle"
	sky_top = Color(0.35, 0.25, 0.65)
	sky_horizon = Color(1.0, 0.7, 0.5)
	floor_a = Color(0.5, 0.48, 0.62)
	floor_b = Color(0.62, 0.36, 0.42)
	sea = Color(0.15, 0.3, 0.5)
	wall_d = 352.0
	sections = [
		_sec("start", 0.0, "SALIDA", "perro", "leopardo", ""),
		_sec("balls", 22.0, "LOS CAÑONES", "gato", "ciervo", "Las balas vienen de frente: esquiva o salta"),
		_sec("doors", 94.0, "LAS PUERTAS", "leopardo", "perro", "Suben y bajan: busca la que está abierta"),
		_sec("swing", 150.0, "LAS HACHAS", "gato", "leopardo", "Espera a que el hacha pase y cruza"),
		_sec("platforms", 214.0, "EL PUENTE QUE SE CAE", "pajaro", "gato", "Las tablas se caen al pisarlas. ¡No pares!"),
		_sec("steps", 280.0, "LA TORRE", "mono", "gato", "Sube los escalones hasta la muralla"),
		_sec("wall", 328.0, "LA MURALLA", "mono", "pajaro", "El MONO trepa. Sin mono: escaleras a los lados"),
		_sec("hall", 366.0, "SALÓN DE LAS TRAMPAS", "gato", "leopardo", "Martillos, fuego y fantasmas: mira antes de cruzar"),
		_sec("gaps", 424.0, "EL FOSO", "ciervo", "buho", "El CIERVO cruza de un salto; los demás, por los lados"),
		_sec("sprint", 450.0, "HASTA EL TRONO", "leopardo", "perro", "¡La última subida! La corona te espera"),
	]
	profile = [[-12.0, 0.0], [290.0, 0.0], [326.0, 9.0], [454.0, 9.0], [484.0, 17.0], [530.0, 17.0]]
	steps = [290.0, 326.0]
	items.append({"t": "balls", "from": 30.0, "to": 90.0, "n": 8, "speed": 11.0, "r": 0.55, "colors": [Color(0.15, 0.15, 0.2)]})
	_row("doors", [110.0, 124.0, 138.0])
	_row("pendulum", [164.0, 177.0, 190.0, 203.0], {"style": "axe", "speed": 1.8})
	_pads(224.0, 8, "crumble")
	items.append({"t": "steps", "d": 290.0, "n": 9, "len": 4.0, "rise": 1.0})
	items.append({"t": "wall", "d": 352.0, "tops": [1.2, 2.4, 3.6, 4.8]})
	_row("hammers", [380.0])
	_row("jets", [394.0])
	_row("ghosts", [408.0], {"speed": 1.2})
	_gap(434.0, 8.0)
	_row("hurdle", [466.0, 478.0])
	_close(494.0)
	max_time = 290.0


# ---------------------------------------------------------------- consultas
## ¿Hay un trampolin de lado a lado justo delante de d?
func tramp_ahead(d: float) -> bool:
	for it in items:
		if it["t"] == "tramp" and float(it["w"]) > 10.0 and float(it["d"]) > d - 0.9 and float(it["d"]) < d + 4.0:
			return true
	return false


## Suelo especial en d ({} si es normal).
func zone_at(d: float) -> Dictionary:
	for z in zones:
		if d >= float(z["from"]) and d < float(z["to"]):
			return z
	return {}


## Serpenteo de la pista: desplazamiento lateral en d (parte derecha y sin giro).
func _bend(d: float) -> float:
	return sway * (1.0 - cos(TAU * d / sway_len)) if sway > 0.0 else 0.0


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
	if sway > 0.0:
		var g := -yaw(d)
		return Vector3(_bend(d) + x * cos(g), y, -d + x * sin(g))
	if not circle:
		return Vector3(x, y, -d)
	var a := d / radius
	return Vector3(-radius + (radius + x) * cos(a), y, -(radius + x) * sin(a))


## Giro (rotation.y) de la pista en d: el -Z local apunta hacia adelante y el +X a la derecha.
func yaw(d: float) -> float:
	if sway > 0.0:
		return -atan(sway * TAU / sway_len * sin(TAU * d / sway_len))
	return d / radius if circle else 0.0


func basis_at(d: float) -> Basis:
	return Basis(Vector3.UP, yaw(d))


## Mundo -> pista (d, x). near = d anterior, para seguir sumando al dar otra vuelta.
func track_of(pos: Vector3, near: float) -> Vector2:
	if sway > 0.0:
		var dd := -pos.z
		var xx := 0.0
		for k in 4:       # aproximaciones sucesivas: el lateral es perpendicular a la pista
			var a := yaw(dd)
			xx = (pos.x - _bend(dd)) * cos(a) + (-pos.z - dd) * sin(a)
			dd = -pos.z - xx * sin(a)
		return Vector2(dd, xx)
	if not circle:
		return Vector2(-pos.z, pos.x)
	var v := Vector2(pos.x + radius, -pos.z)
	var d := v.angle() * radius
	d += roundf((near - d) / lap_len) * lap_len
	return Vector2(d, v.length() - radius)
