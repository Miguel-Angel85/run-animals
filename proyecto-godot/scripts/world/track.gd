extends Node3D
## Construye la pista de la carrera 1 con cajas de colores (estilo show de obstaculos):
## salida -> vallas -> barras giratorias -> muro -> plataformas sobre el vacio -> empujadores -> sprint -> META.
## Capa 1 = mundo solido, capa 3 = obstaculos que empujan (Area3D).

const Level := preload("res://scripts/world/level_data.gd")
const SweeperScene := preload("res://scenes/world/sweeper.tscn")
const PusherScene := preload("res://scenes/world/pusher.tscn")

const W := Level.TRACK_W
const FLOOR_A := Color(0.95, 0.5, 0.78)
const FLOOR_B := Color(0.68, 0.52, 0.98)
const RIM := Color(1.0, 0.85, 0.25)
const BASE := Color(0.5, 0.42, 0.85)

var _mats := {}
var confetti: CPUParticles3D
var signs: Array = []


func _ready() -> void:
	($Sun as DirectionalLight3D).rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	_floor(-12.0, Level.VOID_FROM)
	_floor(Level.VOID_TO, Level.FINISH_D + 34.0)
	_start()
	_hurdles()
	_sweepers()
	_wall()
	_platforms()
	_pushers()
	_finish()
	_signs()
	_decor()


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
		add_child(mi)
		return mi
	var sb := StaticBody3D.new()
	sb.position = center
	add_child(sb)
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
	add_child(mi)


func label(text: String, pos: Vector3, px: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.position = pos
	l.pixel_size = px
	l.font_size = 96
	l.outline_size = 24
	l.modulate = c
	l.outline_modulate = Color(0.25, 0.1, 0.45)
	add_child(l)
	return l


## Suelo en tramos de 10 m con colores alternos, base oscura debajo y bordes amarillos.
func _floor(from_d: float, to_d: float) -> void:
	var d := from_d
	var i := 0
	while d < to_d:
		var n := minf(10.0, to_d - d)
		box(Vector3(0.0, -0.5, -(d + n * 0.5)), Vector3(W, 1.0, n), FLOOR_A if i % 2 == 0 else FLOOR_B)
		d += n
		i += 1
	var span := to_d - from_d
	var cz := -(from_d + span * 0.5)
	box(Vector3(0.0, -1.6, cz), Vector3(W + 0.6, 1.2, span), BASE, false)
	for s in [-1.0, 1.0]:
		box(Vector3((W * 0.5 + 0.1) * s, 0.0, cz), Vector3(0.35, 0.3, span), RIM, false)


func _start() -> void:
	box(Vector3(0.0, 1.0, 12.0), Vector3(W, 2.0, 1.0), Color(0.55, 0.45, 0.95))
	for s in [-1.0, 1.0]:
		box(Vector3(7.6 * s, 3.0, -12.0), Vector3(0.8, 6.0, 0.8), Color(0.35, 0.8, 1.0), false)
	box(Vector3(0.0, 6.2, -12.0), Vector3(16.0, 1.4, 0.8), Color(0.35, 0.8, 1.0), false)
	label("RUN ANIMALS", Vector3(0.0, 6.2, -11.55), 0.022, Color(1, 1, 1))


func _hurdles() -> void:
	for k in 5:
		var d := 34.0 + k * 12.0
		for j in 7:
			var x := -W * 0.5 + 1.0 + j * 2.0
			box(Vector3(x, 0.4, -d), Vector3(2.0, 0.8, 0.35), Color(1.0, 0.35, 0.4) if j % 2 == 0 else Color(1, 1, 1))


func _sweepers() -> void:
	var cfg := [[108.0, 1.7, 1], [132.0, -1.9, 2], [156.0, 2.4, 1]]
	for c in cfg:
		var s := SweeperScene.instantiate()
		s.speed = c[1]
		s.arms = c[2]
		s.radius = 6.9
		s.position = Vector3(0.0, 0.0, -float(c[0]))
		add_child(s)


func _wall() -> void:
	var wd := Level.WALL_D
	box(Vector3(0.0, 1.6, -(wd + 0.5)), Vector3(W, 3.2, 1.0), Color(0.45, 0.85, 0.5))
	# lianas: pista visual de que el mono trepa por el centro
	for x in [-1.2, 0.0, 1.2]:
		box(Vector3(x, 1.6, -(wd - 0.05)), Vector3(0.18, 3.2, 0.1), Color(0.2, 0.55, 0.2), false)
	for k in 4:
		sphere(Vector3(-1.2 + k * 0.8, 0.6 + k * 0.7, -(wd - 0.1)), 0.22, Color(0.25, 0.7, 0.25))
	# escaleras a ambos lados (para quien no trepa ni vuela)
	for s in [-1.0, 1.0]:
		var x: float = Level.STEP_X * s
		box(Vector3(x, 0.5, -(wd - 6.25)), Vector3(2.5, 1.0, 2.5), Color(1.0, 0.8, 0.3))
		box(Vector3(x, 1.0, -(wd - 3.75)), Vector3(2.5, 2.0, 2.5), Color(1.0, 0.65, 0.3))
		box(Vector3(x, 1.6, -(wd - 1.25)), Vector3(2.5, 3.2, 2.5), Color(1.0, 0.5, 0.3))


func _platforms() -> void:
	var colors := [Color(0.4, 0.85, 1.0), Color(1.0, 0.6, 0.85), Color(1.0, 0.85, 0.35)]
	var d := Level.VOID_FROM + 4.5      # huecos de 3 m entre bloques de 3 m
	var row := 0
	while d + 1.5 <= Level.VOID_TO - 3.0:
		for i in Level.PAD_LANES.size():
			var x: float = Level.PAD_LANES[i]
			box(Vector3(x, -0.3, -d), Vector3(3.4, 0.6, 3.0), colors[(i + row) % 3])
			box(Vector3(x, -1.2, -d), Vector3(0.6, 1.2, 0.6), BASE, false)
		d += 6.0
		row += 1


func _pushers() -> void:
	var cfg := [[284.0, 1.3, 0.0], [298.0, 1.7, 2.0], [312.0, 1.5, 4.0], [324.0, 2.0, 1.0], [336.0, 1.2, 3.0]]
	var cols := [Color(0.25, 0.8, 1.0), Color(1.0, 0.45, 0.6), Color(0.6, 0.9, 0.3)]
	for i in cfg.size():
		var c: Array = cfg[i]
		var p := PusherScene.instantiate()
		p.speed = c[1]
		p.phase = c[2]
		p.amplitude = 5.6
		p.block_color = cols[i % 3]
		p.position = Vector3(0.0, 0.0, -float(c[0]))
		add_child(p)


func _finish() -> void:
	var fd := Level.FINISH_D
	for s in [-1.0, 1.0]:
		box(Vector3(7.8 * s, 3.5, -fd), Vector3(1.0, 7.0, 1.0), Color(1.0, 0.85, 0.25), false)
	box(Vector3(0.0, 7.2, -fd), Vector3(17.0, 1.6, 1.0), Color(1.0, 0.4, 0.55), false)
	label("META", Vector3(0.0, 7.2, -fd + 0.55), 0.03, Color(1, 1, 1))
	# franja de cuadros en el suelo
	for j in 14:
		for k in 2:
			box(Vector3(-W * 0.5 + 0.5 + j, 0.015, -(fd - 0.5 + k)), Vector3(1.0, 0.03, 1.0),
				Color(0.1, 0.1, 0.15) if (j + k) % 2 == 0 else Color(1, 1, 1), false)
	box(Vector3(0.0, 1.5, -(fd + 34.0)), Vector3(W, 3.0, 1.0), Color(0.55, 0.45, 0.95))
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
	confetti.position = Vector3(0.0, 7.0, -fd)
	add_child(confetti)


func burst_confetti() -> void:
	confetti.restart()
	confetti.emitting = true


func _signs() -> void:
	for i in range(1, Level.SECTIONS.size()):
		var s: Dictionary = Level.SECTIONS[i]
		var l := label(s["name"], Vector3(0.0, 4.6, -float(s["from"])), 0.016, Color(1.0, 0.95, 0.5))
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		signs.append(l)


## Los carteles de tramo solo se ven cuando la camara esta cerca (si no, se amontonan a lo lejos).
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for l in signs:
		var dz: float = cam.global_position.z - (l as Label3D).global_position.z
		(l as Label3D).visible = dz > 0.0 and dz < 55.0


func _decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pastel := [Color(1.0, 0.7, 0.85), Color(0.7, 0.85, 1.0), Color(1.0, 0.9, 0.6), Color(0.75, 1.0, 0.8), Color(0.85, 0.75, 1.0)]
	for i in 46:
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(18.0, 55.0), rng.randf_range(-22.0, 10.0), -rng.randf_range(-30.0, Level.FINISH_D + 60.0))
		sphere(pos, rng.randf_range(2.0, 6.5), pastel[i % pastel.size()])
	for i in 26:   # nubes bajo la pista
		var c := Vector3(rng.randf_range(-30.0, 30.0), rng.randf_range(-26.0, -16.0), -rng.randf_range(-20.0, Level.FINISH_D + 40.0))
		for k in 4:
			sphere(c + Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-3.0, 3.0)), rng.randf_range(2.5, 4.5), Color(1, 1, 1))
