extends Node3D
## Construye la pista de la etapa (scripts/world/level_data.gd) con figuras de colores: suelo, obstaculos, META y decorado.
## Capa 1 = mundo solido, capa 3 = obstaculos que empujan (Area3D).
## at(d) pone el "cursor" en ese metro de la pista: lo que se agrega despues va en coordenadas locales (-Z = adelante).

const Level := preload("res://scripts/world/level_data.gd")
const BobPad := preload("res://scripts/world/bob_pad.gd")
const Balls := preload("res://scripts/world/balls.gd")
const Trap := preload("res://scripts/world/trap.gd")
const TrickPad := preload("res://scripts/world/trick_pad.gd")
const Doors := preload("res://scripts/world/doors.gd")
const Waves := preload("res://scripts/world/waves.gd")
const Flow := preload("res://scripts/world/flow.gd")
const Trampoline := preload("res://scripts/world/trampoline.gd")
const SweeperScene := preload("res://scenes/world/sweeper.tscn")
const PusherScene := preload("res://scenes/world/pusher.tscn")

const W := Level.TRACK_W
const RIM := Color(1.0, 0.85, 0.25)
const BASE := Color(0.5, 0.42, 0.85)

var level: RefCounted
var cur: Node3D = self
var _mats := {}
var confetti: CPUParticles3D
var signs: Array = []
var player: CharacterBody3D = null      # lo asigna main.gd (de noche: linterna, y el buho ve mejor)
var _env: Environment
var _lamp: OmniLight3D = null


func _ready() -> void:
	level = Level.make(Game.stage)
	($Sun as DirectionalLight3D).rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	var sky: ProceduralSkyMaterial = ($WorldEnvironment as WorldEnvironment).environment.sky.sky_material
	sky.sky_top_color = level.sky_top
	sky.sky_horizon_color = level.sky_horizon
	sky.ground_horizon_color = level.sky_horizon
	sky.ground_bottom_color = Color(0.5, 0.55, 0.95) if not level.night else Color(0.05, 0.06, 0.16)
	_env = ($WorldEnvironment as WorldEnvironment).environment
	_env.ambient_light_energy = level.ambient
	($Sun as DirectionalLight3D).light_energy = level.sun
	for f in level.floors:
		if level.index == 0:
			_floor(f[0], f[1])
		else:
			_floor_strip(f[0], f[1])
	if not level.circle:
		_start()
	for it in level.items:
		match it["t"]:
			"hurdle": _hurdle(it)
			"sweeper": _sweeper(it)
			"wall": _wall(it)
			"pads": _pads(it)
			"pusher": _pusher(it)
			"steps": _steps(it)
			"balls": _balls(it)
			"log": _log(it)
			"pendulum", "jets", "hammers", "ghosts", "rock": _trap(it)
			"doors": _doors(it)
			"waves": _waves(it)
			"tramp": _tramp(it)
	for z in level.zones:
		if float(z["vx"]) != 0.0 or float(z["vd"]) != 0.0:
			var f := Flow.new()
			f.level = level
			f.zone = z
			add_child(f)
	_finish()
	_signs()
	_decor()


func at(d: float, y: float = INF) -> void:
	cur = Node3D.new()
	cur.position = level.world(d, 0.0, level.floor_y(d) if y == INF else y)
	cur.rotation.y = level.yaw(d)
	add_child(cur)


func mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.6
		_mats[k] = m
	return _mats[k]


func box(center: Vector3, size: Vector3, c: Color, solid := true) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(c)
	if not solid:
		mi.position = center
		cur.add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.position = center
	cur.add_child(sb)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(mi)
	return sb


func sphere(center: Vector3, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat(c)
	mi.position = center
	cur.add_child(mi)


func label(text: String, pos: Vector3, px: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.pixel_size = px
	l.font_size = 96
	l.outline_size = 24
	l.modulate = c
	l.outline_modulate = Color(0.25, 0.1, 0.45)
	cur.add_child(l)
	return l


## Suelo recto y plano: tramos de 10 m con colores alternos, base oscura debajo y bordes amarillos.
func _floor(from_d: float, to_d: float) -> void:
	at(0.0)
	var d := from_d
	var i := 0
	while d < to_d:
		var n := minf(10.0, to_d - d)
		box(Vector3(0.0, -0.5, -(d + n * 0.5)), Vector3(W, 1.0, n), level.floor_a if i % 2 == 0 else level.floor_b)
		d += n
		i += 1
	var span := to_d - from_d
	var cz := -(from_d + span * 0.5)
	box(Vector3(0.0, -1.6, cz), Vector3(W + 0.6, 1.2, span), BASE, false)
	for s in [-1.0, 1.0]:
		box(Vector3((W * 0.5 + 0.1) * s, 0.0, cz), Vector3(0.35, 0.3, span), RIM, false)


## Suelo con rampas o curvas: una sola malla que sigue la pista (con su colision).
func _floor_strip(from_d: float, to_d: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := PackedVector3Array()
	var cuts := []      # [d0, d1, y0, y1]
	var pts: Array = level.profile
	for i in range(1, pts.size()):
		var pa: float = pts[i - 1][0]
		var pb: float = pts[i][0]
		var a := maxf(pa, from_d)
		var b := minf(pb, to_d)
		if b - a < 0.001:
			continue
		var n := maxi(1, int(ceil((b - a) / 2.0)))
		for k in n:
			var d0 := lerpf(a, b, float(k) / n)
			var d1 := lerpf(a, b, float(k + 1) / n)
			cuts.append([d0, d1, lerpf(pts[i - 1][1], pts[i][1], (d0 - pa) / (pb - pa)), lerpf(pts[i - 1][1], pts[i][1], (d1 - pa) / (pb - pa))])
	var h := W * 0.5
	for idx in cuts.size():
		var c: Array = cuts[idx]
		var d0: float = c[0]
		var d1: float = c[1]
		var y0: float = c[2]
		var y1: float = c[3]
		var col: Color = level.floor_a if posmod(int(floor((d0 + 0.01) / 10.0)), 2) == 0 else level.floor_b
		var zone: Dictionary = level.zone_at((d0 + d1) * 0.5)
		if not zone.is_empty():
			col = zone["color"]
			if zone["kind"] == "ice" and posmod(int(floor((d0 + 0.01) / 10.0)), 2) == 0:
				col = col.lightened(0.15)
		var nl: Vector3 = level.world(d0, -h, y0)
		var nr: Vector3 = level.world(d0, h, y0)
		var fl: Vector3 = level.world(d1, -h, y1)
		var fr: Vector3 = level.world(d1, h, y1)
		var down := Vector3.DOWN * 2.2
		_quad(st, solid, nl, fl, fr, nr, col)
		_quad(st, solid, nr, fr, fr + down, nr + down, BASE)
		_quad(st, solid, fl, nl, nl + down, fl + down, BASE)
		if idx == 0:
			_quad(st, solid, nl, nr, nr + down, nl + down, BASE)
		if idx == cuts.size() - 1:
			_quad(st, solid, fr, fl, fl + down, fr + down, BASE)
		for s in [-1.0, 1.0]:      # borde amarillo (solo visual)
			var xi: float = (h - 0.08) * s
			var xo: float = (h + 0.27) * s
			var lo := minf(xi, xo)
			var hi := maxf(xi, xo)
			var none := PackedVector3Array()
			_quad(st, none, level.world(d0, lo, y0 + 0.15), level.world(d1, lo, y1 + 0.15), level.world(d1, hi, y1 + 0.15), level.world(d0, hi, y0 + 0.15), RIM)
			_quad(st, none, level.world(d0, hi, y0 + 0.15), level.world(d1, hi, y1 + 0.15), level.world(d1, hi, y1 - 0.15), level.world(d0, hi, y0 - 0.15), RIM)
			_quad(st, none, level.world(d1, lo, y1 + 0.15), level.world(d0, lo, y0 + 0.15), level.world(d0, lo, y0 - 0.15), level.world(d1, lo, y1 - 0.15), RIM)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	mi.material_override = m
	add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(solid)
	cs.shape = sh
	sb.add_child(cs)
	add_child(sb)


## Cuadrado a-b-c-d en sentido horario visto de frente. PackedVector3Array se pasa por referencia.
func _quad(st: SurfaceTool, solid: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal((c - a).cross(b - a).normalized())
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)
		solid.append(v)


func _start() -> void:
	at(0.0)
	box(Vector3(0.0, 1.0, 12.0), Vector3(W, 2.0, 1.0), Color(0.55, 0.45, 0.95))
	for s in [-1.0, 1.0]:
		box(Vector3(7.6 * s, 3.0, -12.0), Vector3(0.8, 6.0, 0.8), Color(0.35, 0.8, 1.0), false)
	box(Vector3(0.0, 6.2, -12.0), Vector3(16.0, 1.4, 0.8), Color(0.35, 0.8, 1.0), false)
	label("RUN ANIMALS", Vector3(0.0, 6.2, -11.55), 0.022, Color(1, 1, 1))


## Valla de 0,8 m; x / w opcionales para que ocupe solo un lado.
func _hurdle(it: Dictionary) -> void:
	at(it["d"])
	var w: float = it.get("w", W)
	var x0: float = float(it.get("x", 0.0)) - w * 0.5
	var sink := 0.3 if level.slope(it["d"]) > 0.0 else 0.0
	for j in int(w / 2.0):
		box(Vector3(x0 + 1.0 + j * 2.0, 0.4 - sink * 0.5, 0.0), Vector3(2.0, 0.8 + sink, 0.35), Color(1.0, 0.35, 0.4) if j % 2 == 0 else Color(1, 1, 1))


func _sweeper(it: Dictionary) -> void:
	at(it["d"])
	var s := SweeperScene.instantiate()
	s.speed = it["speed"]
	s.arms = it["arms"]
	s.radius = 6.9
	cur.add_child(s)


## Muro para trepar; tops = altura de cada peldaño de las escaleras de los lados (la ultima = alto del muro).
func _wall(it: Dictionary) -> void:
	var wd: float = it["d"]
	var tops: Array = it["tops"]
	var h: float = tops[tops.size() - 1]
	at(wd, level.floor_y(wd - 0.1))
	box(Vector3(0.0, h * 0.5 - 0.005, -0.5), Vector3(W, h - 0.01, 1.0), Color(0.45, 0.85, 0.5))
	# lianas: pista visual de que el mono trepa por el centro
	for x in [-1.2, 0.0, 1.2]:
		box(Vector3(x, h * 0.5, 0.05), Vector3(0.18, h, 0.1), Color(0.2, 0.55, 0.2), false)
	for k in int(h / 0.8):
		sphere(Vector3(-1.2 + (k % 4) * 0.8, 0.6 + k * 0.7, 0.1), 0.22, Color(0.25, 0.7, 0.25))
	var n := tops.size()
	for s in [-1.0, 1.0]:
		for i in n:
			var top: float = tops[i]
			box(Vector3(Level.STEP_X * s, top * 0.5, (n - 1 - i) * 2.5 + 1.25), Vector3(2.5, top, 2.5), Color(1.0, 0.8, 0.3).lerp(Color(1.0, 0.5, 0.3), float(i) / (n - 1)))


## Filas de 3 plataformas sobre el vacio, cada 6 m. bob > 0: suben y bajan.
func _pads(it: Dictionary) -> void:
	var colors := [Color(0.4, 0.85, 1.0), Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.35)]
	var ln: float = it["len"]
	for row in int(it["rows"]):
		at(float(it["d"]) + row * 6.0)
		var row_node := cur
		if it.has("kind"):
			_trick_row(it, row)
			continue
		for i in Level.PAD_LANES.size():
			var x: float = Level.PAD_LANES[i]
			var c: Color = colors[(i + row) % 3]
			if float(it["bob"]) > 0.0:
				var pad := BobPad.new()
				pad.amp = it["bob"]
				pad.phase = row * 1.0 + i * 2.0
				pad.position = Vector3(x, 0.0, 0.0)
				var cs := CollisionShape3D.new()
				var sh := BoxShape3D.new()
				sh.size = Vector3(3.4, 0.6, ln)
				cs.shape = sh
				cs.position.y = -0.3
				pad.add_child(cs)
				row_node.add_child(pad)
				cur = pad
				box(Vector3(0.0, -0.3, 0.0), Vector3(3.4, 0.6, ln), c, false)
				sphere(Vector3(0.0, -0.9, 0.0), 0.7, BASE)
				cur = row_node
			else:
				box(Vector3(x, -0.3, 0.0), Vector3(3.4, 0.6, ln), c)
				box(Vector3(x, -1.2, 0.0), Vector3(0.6, 1.2, 0.6), BASE, false)


const PAD_COLORS := {
	"crumble": [Color(0.75, 0.55, 0.4), Color(0.6, 0.42, 0.32)], "raft": [Color(0.62, 0.42, 0.22), Color(0.72, 0.5, 0.28)],
	"blink": [Color(0.55, 0.95, 0.9), Color(0.75, 0.6, 1.0)],
}


func _trick_row(it: Dictionary, row: int) -> void:
	var ln: float = it["len"]
	var lanes: Array = it["lanes"]
	var row_node := cur
	for i in lanes.size():
		var pad := TrickPad.new()
		pad.kind = it["kind"]
		pad.track_d = float(it["d"]) + row * 6.0
		pad.half_len = ln * 0.5
		pad.phase = row * 1.1 + i * (TrickPad.ON + TrickPad.OFF) / 3.0
		pad.position.x = lanes[i]
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.4, 0.6, ln)
		cs.shape = sh
		cs.position.y = -0.3
		pad.add_child(cs)
		pad.shape = cs
		pad.visual = Node3D.new()
		pad.add_child(pad.visual)
		row_node.add_child(pad)
		cur = pad.visual
		var cols: Array = PAD_COLORS.get(it["kind"], [level.floor_a.lightened(0.1), level.floor_b.lightened(0.1)])
		if level.theme == "ice":
			cols = [Color(0.6, 0.85, 1.0), Color(0.75, 0.9, 1.0)]
		var c: Color = cols[(i + row) % 2]
		match it["kind"]:
			"raft":      # troncos atados
				for k in 5:
					box(Vector3(-1.36 + k * 0.68, -0.25, 0.0), Vector3(0.62, 0.5, ln), c if k % 2 == 0 else c.darkened(0.12), false)
				for s in [-1.0, 1.0]:
					box(Vector3(0.0, 0.0, ln * 0.33 * s), Vector3(3.4, 0.08, 0.2), Color(0.9, 0.8, 0.55), false)
			"blink":
				var mi := box(Vector3(0.0, -0.2, 0.0), Vector3(3.4, 0.4, ln), c, false) as MeshInstance3D
				mi.material_override = Trap.mat(c, 0.5)
			"crumble":
				box(Vector3(0.0, -0.25, 0.0), Vector3(3.4, 0.5, ln), c, false)
				for k in 3:      # grietas
					box(Vector3(-0.9 + k * 0.8, 0.01, -0.5 + (k % 2) * 0.9), Vector3(0.08, 0.02, 1.3), c.darkened(0.45), false)
			_:
				box(Vector3(0.0, -0.3, 0.0), Vector3(3.4, 0.6, ln), c, false)
				box(Vector3(0.0, -1.2, 0.0), Vector3(0.8, 1.2, 0.8), c.darkened(0.35), false)
	cur = row_node


## Tronco caido de lado a lado (como una valla).
func _log(it: Dictionary) -> void:
	at(it["d"])
	var b := box(Vector3(0.0, 0.4, 0.0), Vector3(W, 0.8, 0.7), Color(0.5, 0.32, 0.18))
	(b.get_child(1) as Node3D).queue_free()
	for s in [0.0, -1.0, 1.0]:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.42 if s == 0.0 else 0.34
		cy.bottom_radius = cy.top_radius
		cy.height = W if s == 0.0 else W + 0.04
		cy.radial_segments = 14
		mi.mesh = cy
		mi.material_override = mat(Color(0.5, 0.32, 0.18) if s == 0.0 else Color(0.88, 0.7, 0.45))
		mi.rotation.z = PI / 2.0
		mi.position = Vector3(0.0, 0.4, 0.0)
		cur.add_child(mi)
	for x in [-4.0, 1.0, 5.0]:
		sphere(Vector3(x, 0.8, 0.0), 0.22, Color(0.35, 0.65, 0.25))


func _trap(it: Dictionary) -> void:
	at(it["d"])
	var tr := Trap.new()
	tr.kind = it["t"]
	tr.style = it.get("style", "")
	tr.speed = it.get("speed", 1.6)
	tr.phase = it["phase"]
	tr.track_d = it["d"]
	cur.add_child(tr)


func _doors(it: Dictionary) -> void:
	at(it["d"])
	var dr := Doors.new()
	dr.phase = it["phase"]
	dr.track_d = it["d"]
	cur.add_child(dr)


func _waves(it: Dictionary) -> void:
	var w := Waves.new()
	w.level = level
	w.from_d = it["from"]
	w.to_d = it["to"]
	w.count = it["n"]
	w.speed = it["speed"]
	add_child(w)


func _tramp(it: Dictionary) -> void:
	at(it["d"])
	var tp := Trampoline.new()
	tp.width = it["w"]
	tp.power = it["power"]
	cur.add_child(tp)


func _pusher(it: Dictionary) -> void:
	var cols := [Color(0.25, 0.8, 1.0), Color(1.0, 0.45, 0.6), Color(0.6, 0.9, 0.3)]
	at(it["d"])
	var p := PusherScene.instantiate()
	p.speed = it["speed"]
	p.phase = it["phase"]
	p.amplitude = 5.6
	p.block_color = cols[int(it["d"]) % 3]
	cur.add_child(p)


func _steps(it: Dictionary) -> void:
	var ln: float = it["len"]
	var y0: float = level.floor_y(it["d"])
	for i in int(it["n"]):
		at(float(it["d"]) + (i + 0.5) * ln, y0 + (i + 1) * float(it["rise"]))
		box(Vector3(0.0, -1.1, 0.0), Vector3(W, 2.2, ln), Color(0.85, 0.52, 0.22) if i % 2 == 0 else Color(0.8, 0.36, 0.34))


func _balls(it: Dictionary) -> void:
	var b := Balls.new()
	b.level = level
	b.from_d = it["from"]
	b.to_d = it["to"]
	b.count = it["n"]
	b.speed = it["speed"]
	b.r = it.get("r", 0.6)
	if it.has("colors"):
		b.colors = it["colors"]
	add_child(b)


func _finish() -> void:
	at(level.finish_d)
	for s in [-1.0, 1.0]:
		box(Vector3(7.8 * s, 3.5, 0.0), Vector3(1.0, 7.0, 1.0), Color(1.0, 0.85, 0.25), false)
	box(Vector3(0.0, 7.2, 0.0), Vector3(17.0, 1.6, 1.0), Color(1.0, 0.4, 0.55), false)
	label("META", Vector3(0.0, 7.2, 0.55), 0.03, Color(1, 1, 1))
	# franja de cuadros en el suelo
	for j in 14:
		for k in 2:
			box(Vector3(-W * 0.5 + 0.5 + j, 0.015, 0.5 - k), Vector3(1.0, 0.03, 1.0),
				Color(0.1, 0.1, 0.15) if (j + k) % 2 == 0 else Color(1, 1, 1), false)
	if not level.circle:
		box(Vector3(0.0, 1.5, -34.0), Vector3(W, 3.0, 1.0), Color(0.55, 0.45, 0.95))
	confetti = CPUParticles3D.new()
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = 160
	confetti.lifetime = 2.5
	confetti.explosiveness = 0.9
	confetti.direction = Vector3(0, 1, 0)
	confetti.spread = 70.0
	confetti.initial_velocity_min = 7.0
	confetti.initial_velocity_max = 13.0
	confetti.gravity = Vector3(0, -6, 0)
	var cm := BoxMesh.new()
	cm.size = Vector3(0.15, 0.15, 0.03)
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.material = pm
	confetti.mesh = cm
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(1, 0.3, 0.4), Color(1, 0.85, 0.2), Color(0.3, 0.9, 0.4), Color(0.3, 0.6, 1), Color(0.8, 0.4, 1)])
	confetti.color_initial_ramp = g
	confetti.angular_velocity_min = -360.0
	confetti.angular_velocity_max = 360.0
	confetti.position = Vector3(0.0, 7.0, 0.0)
	cur.add_child(confetti)


func burst_confetti() -> void:
	confetti.restart()
	confetti.emitting = true


func _signs() -> void:
	for i in range(1, level.sections.size() / int(level.laps)):
		var s: Dictionary = level.sections[i]
		at(s["from"])
		signs.append(label(s["name"], Vector3(0.0, 4.6, 0.0), 0.016, Color(1.0, 0.95, 0.5)))


## Los carteles de tramo solo se ven cuando la camara esta cerca (si no, se amontonan a lo lejos).
func _process(dt: float) -> void:
	if level.night and player != null:
		_night(dt)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var near := 0.0 if level.index == 0 else 13.0      # que no tapen la pantalla al pasar por debajo
	for l in signs:
		var to: Vector3 = (l as Label3D).global_position - cam.global_position
		(l as Label3D).visible = to.length() < 55.0 and to.length() > near and to.dot(-cam.global_basis.z) > 0.0


## De noche: linterna sobre el jugador; con el buho se ilumina todo.
func _night(dt: float) -> void:
	if _lamp == null:
		_lamp = OmniLight3D.new()
		_lamp.omni_range = 15.0
		_lamp.light_color = Color(1.0, 0.92, 0.75)
		add_child(_lamp)
	var owl: bool = player.animal == "buho"
	_lamp.global_position = player.global_position + Vector3(0, 4.0, 0)
	_lamp.light_energy = move_toward(_lamp.light_energy, 1.0 if owl else 1.6, dt * 3.0)
	_env.ambient_light_energy = move_toward(_env.ambient_light_energy, 1.0 if owl else float(level.ambient), dt * 1.5)
	($Sun as DirectionalLight3D).light_energy = move_toward(($Sun as DirectionalLight3D).light_energy, 0.7 if owl else float(level.sun), dt * 1.5)


func _decor() -> void:
	if level.theme != "":
		_decor_theme()
		return
	cur = self
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pastel := [Color(1.0, 0.7, 0.85), Color(0.7, 0.85, 1.0), Color(1.0, 0.9, 0.6), Color(0.75, 1.0, 0.8), Color(0.85, 0.75, 1.0)]
	var last: float = level.lap_len if level.circle else level.finish_d + 60.0
	for i in 46:
		var side := -1.0 if i % 2 == 0 and not level.circle else 1.0
		var x := side * rng.randf_range(18.0, 55.0)
		var y := rng.randf_range(-22.0, 10.0)
		var d := rng.randf_range(-30.0, last)
		sphere(level.world(d, x, level.floor_y(d) + y), rng.randf_range(2.0, 6.5), pastel[i % pastel.size()])
	for i in 26:   # nubes bajo la pista
		var x := rng.randf_range(-30.0, 30.0)
		var y := rng.randf_range(-26.0, -16.0)
		var d := rng.randf_range(-20.0, last - 20.0)
		var c: Vector3 = level.world(d, x, level.floor_y(d) + y)
		for k in 4:
			sphere(c + Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-3.0, 3.0)), rng.randf_range(2.5, 4.5), Color(1, 1, 1))
	if level.index == 1:
		_mountains(rng)
	elif level.circle:
		_cake()


func _cone(center: Vector3, r_bottom: float, r_top: float, h: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r_bottom
	cm.top_radius = r_top
	cm.height = h
	cm.radial_segments = 24
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = center
	cur.add_child(mi)


## Etapa 2: montañas nevadas a los lados.
func _mountains(rng: RandomNumberGenerator) -> void:
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var r := rng.randf_range(16.0, 26.0)
		var h := r * 2.2
		var c: Vector3 = level.world(10.0 + i * 33.0, side * rng.randf_range(42.0, 65.0), level.floor_y(10.0 + i * 33.0) - 18.0)
		_cone(c, r, r * 0.3, h * 0.7, Color(0.32, 0.38, 0.6))
		_cone(c + Vector3.UP * h * 0.5, r * 0.3, 0.0, h * 0.3, Color(1, 1, 1))


## Etapa 3: torta gigante en el centro del circulo.
func _cake() -> void:
	at(0.0)
	cur.position = Vector3(-level.radius, 0.0, 0.0)
	_cone(Vector3(0, -2.0, 0), 28.0, 28.0, 6.0, Color(1.0, 0.75, 0.85))
	_cone(Vector3(0, 3.5, 0), 19.0, 19.0, 5.0, Color(1.0, 0.95, 0.8))
	_cone(Vector3(0, 8.0, 0), 10.0, 10.0, 4.0, Color(0.7, 0.9, 1.0))
	for t in [[26.5, 1.4, 24], [17.5, 6.4, 16], [8.5, 10.4, 8]]:
		for k in int(t[2]):
			var a := TAU * k / float(t[2])
			sphere(Vector3(cos(a) * float(t[0]), t[1], sin(a) * float(t[0])), 1.1, Color(1.0, 0.35, 0.45) if k % 2 == 0 else Color(1, 1, 1))
	_cone(Vector3(0, 12.5, 0), 0.8, 0.8, 5.0, Color(1.0, 0.85, 0.3))
	sphere(Vector3(0, 15.8, 0), 1.0, Color(1.0, 0.55, 0.15))


# ---------------------------------------------------------------- decorado de las etapas 4 a 10
func _decor_theme() -> void:
	cur = self
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + level.index
	var last: float = level.finish_d + 40.0
	var low := 0.0
	for p in level.profile:
		low = minf(low, p[1])
	# mar, lava o niebla de abajo
	var pl := box(Vector3(0.0, low - 16.0, -last * 0.5), Vector3(400.0, 0.5, last + 240.0), level.sea, false) as MeshInstance3D
	if level.theme == "volcano":
		pl.material_override = Trap.mat(level.sea, 0.5)
	for i in 34:
		var side := -1.0 if i % 2 == 0 else 1.0
		var d := -15.0 + i * (last / 34.0) + rng.randf_range(-3.0, 3.0)
		var x := side * rng.randf_range(15.0, 34.0)
		var foot: Vector3 = level.world(d, x, low - 16.0)
		var top: float = level.floor_y(d) - rng.randf_range(1.0, 5.0)
		_themed(rng, i, foot, top)


## Un adorno: parte en el mar (foot) y asoma hasta mas o menos la altura "top".
func _themed(rng: RandomNumberGenerator, i: int, foot: Vector3, top: float) -> void:
	var h := top - foot.y
	var tip := Vector3(foot.x, top, foot.z)
	var mid := foot + Vector3.UP * h * 0.5
	var r := rng.randf_range(2.2, 4.0)
	match level.theme:
		"ice":
			_cone(mid + Vector3.UP * 2.0, r * 1.8, r * 0.3, h + 4.0, Color(0.55, 0.75, 0.95))
			_cone(tip + Vector3.UP * 5.5, r * 0.55, 0.0, 4.0, Color(0.95, 0.98, 1.0))
		"jungle", "river", "night":
			var trunk := Color(0.42, 0.27, 0.16)
			var leaf := Color(0.2, 0.5, 0.2) if i % 3 != 0 else Color(0.35, 0.6, 0.2)
			if level.theme == "night":
				trunk = Color(0.2, 0.16, 0.25)
				leaf = Color(0.15, 0.2, 0.36)
			_cone(mid + Vector3.UP * 2.0, 0.9, 0.5, h + 4.0, trunk)
			for k in 4:
				sphere(tip + Vector3(cos(k * 1.7) * r * 0.6, 4.0 + (k % 2) * r * 0.6, sin(k * 1.7) * r * 0.6), r * 0.85, leaf if k % 2 == 0 else leaf.lightened(0.1))
			if level.theme == "night" and i % 3 == 0:      # hongos luminosos
				var b := box(tip + Vector3(0, 0.6, r), Vector3(0.8, 0.8, 0.8), Color(0.4, 1.0, 0.8), false) as MeshInstance3D
				b.material_override = Trap.mat(Color(0.4, 1.0, 0.8), 1.2)
		"volcano":
			_cone(mid + Vector3.UP * 3.0, r * 2.2, r * 0.7, h + 6.0, Color(0.24, 0.16, 0.2))
			var lava := box(tip + Vector3.UP * 6.1, Vector3(r * 0.9, 0.3, r * 0.9), Color(1.0, 0.45, 0.1), false) as MeshInstance3D
			lava.material_override = Trap.mat(Color(1.0, 0.45, 0.1), 1.0)
		"factory":
			var c: Color = [Color(0.55, 0.4, 0.6), Color(0.35, 0.5, 0.6), Color(0.7, 0.45, 0.35)][i % 3]
			box(mid, Vector3(r * 2.2, h, r * 2.2), c, false)
			_cone(tip + Vector3(r * 0.5, 2.5, 0), 0.7, 0.55, 5.0, Color(0.8, 0.8, 0.85))
			sphere(tip + Vector3(r * 0.5, 6.0, 0), 1.0, Color(0.95, 0.95, 1.0))
		"castle":
			var stone := Color(0.52, 0.5, 0.66)
			_cone(mid + Vector3.UP * 3.0, r * 0.9, r * 0.8, h + 6.0, stone)
			_cone(tip + Vector3.UP * 8.0, r * 1.15, 0.0, 4.5, Color(0.7, 0.25, 0.35) if i % 2 == 0 else Color(0.3, 0.35, 0.75))
			box(tip + Vector3(0, 11.0, 0), Vector3(0.12, 2.0, 0.12), Color(0.9, 0.9, 0.95), false)
			box(tip + Vector3(0.6, 11.6, 0), Vector3(1.2, 0.7, 0.08), Color(1.0, 0.85, 0.3), false)
	if i == 5 and level.theme == "night":
		var moon := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 16.0
		sm.height = 32.0
		moon.mesh = sm
		moon.material_override = Trap.mat(Color(1.0, 0.96, 0.8), 0.8)
		moon.position = Vector3(-90.0, 95.0, -level.finish_d - 120.0)
		add_child(moon)
