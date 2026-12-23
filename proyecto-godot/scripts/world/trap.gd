extends Node3D
## Trampas que funcionan por tiempo (etapas 4 a 10). Todas siguen el mismo esquema: unas "unidades" con posicion lateral
## ux(i, t) y un peligro que depende del reloj, danger(i, t). Asi la IA puede preguntar blocked(x, dentro_de) y esperar o cambiar de carril.
##   pendulum  tronco colgante o hacha que se balancea de lado a lado
##   jets      chorros de lava que salen del suelo (burbujean antes)
##   hammers   3 martillos que golpean el suelo
##   ghosts    2 fantasmas que cruzan la pista
##   rock      roca que cae del cielo en un lugar distinto cada vez (la sombra avisa)

var kind := "pendulum"
var style := ""              # pendulum: "log" / "axe" / "ice"
var speed := 1.6
var phase := 0.0
var track_d := 0.0           # metro de la pista (para la IA)
var units: Array = []
var t := 0.0

const ARM := 6.0             # largo del pendulo
const PIVOT_Y := 6.7
const LANES := [-4.5, 0.0, 4.5]

static var _mats := {}


static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var k := "%s_%.1f" % [c.to_html(), glow]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.5
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = Color(c.r, c.g, c.b)
			m.emission_energy_multiplier = glow
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[k] = m
	return _mats[k]


func _mesh(parent: Node3D, m: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


func _cyl(r: float, h: float, top := -1.0) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if top < 0.0 else top
	m.height = h
	m.radial_segments = 14
	m.rings = 1
	return m


func _sph(r: float, flat := 1.0) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * flat
	m.radial_segments = 14
	m.rings = 7
	return m


func _ready() -> void:
	add_to_group("traps")
	match kind:
		"pendulum":
			units.append(_make_pendulum())
			for s in [-1.0, 1.0]:      # portico del que cuelga
				_mesh(self, _box(Vector3(0.5, PIVOT_Y + 0.4, 0.5)), Vector3(7.5 * s, PIVOT_Y * 0.5, 0.0), mat(Color(0.42, 0.3, 0.25)))
			_mesh(self, _box(Vector3(15.6, 0.5, 0.5)), Vector3(0.0, PIVOT_Y + 0.3, 0.0), mat(Color(0.42, 0.3, 0.25)))
		"jets":
			for x in [-5.2, -1.75, 1.75, 5.2]:
				units.append(_make_jet(x))
		"hammers":
			for x in LANES:
				units.append(_make_hammer(x))
		"ghosts":
			for i in 2:
				units.append(_make_ghost())
		"rock":
			units.append(_make_rock())


func _area(parent: Node3D, shape: Shape3D, pos: Vector3, rot := Vector3.ZERO) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0        # la IA no lo ve con sus rayos: usa blocked()
	a.collision_mask = 2
	parent.add_child(a)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation = rot
	a.add_child(cs)
	return a


func _bshape(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = s
	return b


func _make_pendulum() -> Dictionary:
	var piv := Node3D.new()
	piv.position.y = PIVOT_Y
	add_child(piv)
	_mesh(piv, _cyl(0.07, ARM), Vector3(0, -ARM * 0.5, 0), mat(Color(0.85, 0.75, 0.55)))
	var area: Area3D
	match style:
		"axe":
			_mesh(piv, _cyl(1.25, 0.16), Vector3(0, -ARM + 0.3, 0), mat(Color(0.75, 0.8, 0.9)), Vector3(PI / 2.0, 0, 0))
			_mesh(piv, _cyl(0.4, 0.3), Vector3(0, -ARM + 0.3, 0), mat(Color(0.75, 0.2, 0.25)), Vector3(PI / 2.0, 0, 0))
			area = _area(piv, _bshape(Vector3(2.3, 1.7, 0.6)), Vector3(0, -ARM + 0.2, 0))
		"ice":
			_mesh(piv, _cyl(0.0, 1.9, 0.75), Vector3(0, -ARM + 0.3, 0), mat(Color(0.6, 0.85, 1.0)))
			area = _area(piv, _bshape(Vector3(1.3, 1.8, 1.3)), Vector3(0, -ARM + 0.3, 0))
		_:
			_mesh(piv, _cyl(0.55, 2.6), Vector3(0, -ARM + 0.4, 0), mat(Color(0.5, 0.32, 0.18)), Vector3(PI / 2.0, 0, 0))
			for s in [-1.0, 1.0]:
				_mesh(piv, _cyl(0.45, 0.06), Vector3(0, -ARM + 0.4, 1.3 * s), mat(Color(0.88, 0.7, 0.45)), Vector3(PI / 2.0, 0, 0))
			area = _area(piv, _bshape(Vector3(1.2, 1.2, 2.6)), Vector3(0, -ARM + 0.4, 0))
	return {"node": piv, "area": area, "half": 1.15}


func _make_jet(x: float) -> Dictionary:
	_mesh(self, _cyl(1.0, 0.08), Vector3(x, 0.04, 0), mat(Color(0.2, 0.1, 0.12)))
	_mesh(self, _cyl(0.75, 0.1), Vector3(x, 0.05, 0), mat(Color(1.0, 0.4, 0.08), 1.0))
	var fire := Node3D.new()
	fire.position.x = x
	add_child(fire)
	_mesh(fire, _cyl(0.7, 4.2, 0.35), Vector3(0, 2.1, 0), mat(Color(1.0, 0.35, 0.05), 1.0))
	_mesh(fire, _cyl(0.4, 4.8, 0.2), Vector3(0, 2.4, 0), mat(Color(1.0, 0.85, 0.25), 1.2))
	_mesh(fire, _sph(0.6), Vector3(0, 4.4, 0), mat(Color(1.0, 0.55, 0.1), 1.0))
	var sh := CylinderShape3D.new()
	sh.radius = 0.75
	sh.height = 4.0
	return {"node": fire, "area": _area(self, sh, Vector3(x, 2.0, 0)), "x": x, "half": 0.8}


func _make_hammer(x: float) -> Dictionary:
	_mesh(self, _cyl(1.25, 0.06), Vector3(x, 0.03, 0), mat(Color(0.95, 0.75, 0.15)))
	var h := Node3D.new()
	h.position = Vector3(x, 0, 0)
	add_child(h)
	_mesh(h, _box(Vector3(2.3, 1.5, 1.8)), Vector3(0, 0.76, 0), mat(Color(0.85, 0.25, 0.3)))
	_mesh(h, _box(Vector3(2.4, 0.3, 1.9)), Vector3(0, 0.3, 0), mat(Color(0.8, 0.82, 0.88)))
	_mesh(h, _cyl(0.25, 4.0), Vector3(0, 3.4, 0), mat(Color(0.8, 0.82, 0.88)))
	return {"node": h, "area": _area(h, _bshape(Vector3(2.2, 1.6, 1.7)), Vector3(0, 0.8, 0)), "x": x, "half": 1.15}


func _make_ghost() -> Dictionary:
	var g := Node3D.new()
	add_child(g)
	var body := mat(Color(0.85, 0.95, 1.0, 0.82), 0.45)
	_mesh(g, _cyl(0.8, 1.3, 0.62), Vector3(0, 0.95, 0), body)
	_mesh(g, _sph(0.64), Vector3(0, 1.6, 0), body)
	for k in 5:
		var a := TAU * k / 5.0
		_mesh(g, _sph(0.25), Vector3(cos(a) * 0.58, 0.3, sin(a) * 0.58), body)
	for s in [-1.0, 1.0]:
		_mesh(g, _sph(0.13), Vector3(0.23 * s, 1.65, 0.55), mat(Color(0.15, 0.08, 0.3)))
		_mesh(g, _sph(0.13), Vector3(0.23 * s, 1.65, -0.55), mat(Color(0.15, 0.08, 0.3)))
	_mesh(g, _sph(0.14), Vector3(0, 1.35, 0.6), mat(Color(0.15, 0.08, 0.3)))
	return {"node": g, "area": _area(g, _bshape(Vector3(1.4, 2.0, 1.2)), Vector3(0, 1.1, 0)), "half": 0.9}


func _make_rock() -> Dictionary:
	var shadow := _mesh(self, _cyl(1.1, 0.04), Vector3(0, 0.03, 0), mat(Color(0.1, 0.03, 0.05, 0.6)))
	var r := Node3D.new()
	add_child(r)
	_mesh(r, _sph(0.95), Vector3(0, 0.8, 0), mat(Color(0.35, 0.22, 0.22)))
	for k in 5:
		var a := TAU * k / 5.0
		_mesh(r, _sph(0.4), Vector3(cos(a) * 0.65, 0.8 + sin(a * 2.0) * 0.4, sin(a) * 0.65), mat(Color(1.0, 0.4, 0.1), 0.8) if k % 2 == 0 else mat(Color(0.28, 0.17, 0.18)))
	return {"node": r, "shadow": shadow, "area": _area(r, _bshape(Vector3(1.7, 1.7, 1.7)), Vector3(0, 0.8, 0)), "half": 1.0}


# ---------------------------------------------------------------- reloj de cada trampa
func _angle(tt: float) -> float:
	return 1.05 * sin(tt * speed + phase)


func ux(i: int, tt: float) -> float:
	match kind:
		"pendulum":
			return ARM * sin(_angle(tt))
		"ghosts":
			return 5.6 * sin(tt * speed + phase + i * PI)
		"rock":
			var cyc := floorf((tt + phase) / 2.8)
			return sin(cyc * 12.9898 + phase * 78.233) * 5.4
	return units[i]["x"]


## Momento 0..1 dentro del ciclo (chorros, martillos y rocas).
func _cycle(i: int, tt: float) -> float:
	var period := 3.0 if kind == "jets" else 2.8
	return fposmod((tt + phase) / period + i * 0.37, 1.0) if kind != "rock" else fposmod((tt + phase) / period, 1.0)


func danger(i: int, tt: float) -> bool:
	match kind:
		"pendulum":
			return absf(_angle(tt)) < 0.62
		"jets":
			return _cycle(i, tt) > 0.62
		"hammers":
			var c := _cycle(i, tt)
			return c > 0.6 and c < 0.84
		"rock":
			var c := _cycle(i, tt)
			return c > 0.5 and c < 0.72
	return true


## Para la IA: ¿estara tapado el carril x dentro de "eta" segundos?
func blocked(x: float, eta: float) -> bool:
	for k in 3:
		var tt := t + maxf(0.0, eta + (k - 1) * 0.2)
		for i in units.size():
			if absf(x - ux(i, tt)) < float(units[i]["half"]) + 0.55 and danger(i, tt):
				return true
	return false


func _physics_process(dt: float) -> void:
	t += dt
	for i in units.size():
		var u: Dictionary = units[i]
		var n: Node3D = u["node"]
		var c := _cycle(i, t)
		match kind:
			"pendulum":
				n.rotation.z = _angle(t)
			"jets":
				var h := 1.0 if c > 0.62 else (0.1 + 0.06 * sin(t * 30.0) if c > 0.4 else 0.01)
				n.scale = Vector3(1.0, lerpf(n.scale.y, h, minf(1.0, 14.0 * dt)), 1.0)
			"hammers":
				var up := 3.4
				if c > 0.55 and c < 0.6:
					up = 3.4 * (1.0 - (c - 0.55) / 0.05)
				elif c >= 0.6 and c < 0.8:
					up = 0.0
				elif c >= 0.8:
					up = 3.4 * (c - 0.8) / 0.2
				n.position.y = up
			"ghosts":
				n.position = Vector3(ux(i, t), 0.15 + sin(t * 3.0 + i) * 0.15, 0.0)
			"rock":
				var x := ux(i, t)
				var sh: Node3D = u["shadow"]
				sh.position.x = x
				var show := clampf(c / 0.5, 0.05, 1.0) if c < 0.72 else 0.01
				sh.scale = Vector3(show, 1.0, show)
				n.visible = c > 0.38 and c < 0.85
				n.position = Vector3(x, maxf(0.0, 14.0 * (1.0 - (c - 0.38) / 0.12)), 0.0)
				n.scale = Vector3.ONE * (1.0 if c < 0.72 else clampf(1.0 - (c - 0.72) / 0.13, 0.05, 1.0))
		if danger(i, t):
			for b in (u["area"] as Area3D).get_overlapping_bodies():
				if b.has_method("knock"):
					_hit(i, b)


func _hit(i: int, b: Node3D) -> void:
	var side := signf(to_local(b.global_position).x - ux(i, t))
	if side == 0.0:
		side = 1.0
	var v := Vector3(side * 4.0, 5.0, 5.0)          # por defecto: hacia un lado y hacia atras
	match kind:
		"pendulum":
			v = Vector3(signf(cos(t * speed + phase) * speed) * 8.0, 5.0, 2.0)
		"jets":
			v = Vector3(side * 2.5, 9.0, 5.0)
		"ghosts":
			v = Vector3(side * 5.0, 5.0, 4.0)
	b.knock(global_basis * v)
