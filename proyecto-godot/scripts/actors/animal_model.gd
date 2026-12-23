extends Node3D
## Modelo 3D del corredor hecho con figuras simples (estilo juguete). build() lo arma segun el animal y
## animate() mueve piernas, brazos, alas y cola segun la velocidad. Mira hacia -Z.

const Kids := preload("res://scripts/actors/kids.gd")
const SKIN := Color(1.0, 0.8, 0.66)
const BLACK := Color(0.08, 0.06, 0.1)
const WHITE := Color(0.97, 0.97, 0.97)

static var _mats := {}

var animal := ""
var tint := Color.WHITE
var kid: Dictionary = {}   # estilo del niño (scripts/actors/kids.gd)
var p := {}          # pivotes con nombre (piernas, brazos, alas, cola...)
var root: Node3D
var phase := 0.0
var slide := 0.0     # 0..1: pinguino deslizandose de panza (hielo, agua, bajadas)


func build(a: String, c: Color, style: Dictionary = {}) -> void:
	animal = a
	tint = c
	kid = style if not style.is_empty() else Kids.DATA[Kids.PLAYER]
	if root:
		root.queue_free()
	p.clear()
	root = Node3D.new()
	add_child(root)
	match a:
		"nino": _build_kid()
		"perro": _build_dog()
		"gato": _build_cat()
		"mono": _build_monkey()
		"pajaro": _build_bird()
		"ciervo": _build_deer()
		"leopardo": _build_leopard()
		"pinguino": _build_penguin()
		"buho": _build_owl()


# ---------------------------------------------------------------- helpers
func _mat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.45
		_mats[k] = m
	return _mats[k]


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _piv(parent: Node3D, key: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	p[key] = n
	return n


func _sph(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 16
	m.rings = 8
	return m


func _cap(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = 12
	m.rings = 4
	return m


func _box(s: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = s
	return m


func _cone(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	return m


func _ring(r: float, t: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r - t
	m.outer_radius = r
	m.rings = 16
	m.ring_segments = 8
	return m


func _eyes(head: Node3D, y: float, z: float, sep: float, r: float, col := BLACK) -> void:
	for s in [-1.0, 1.0]:
		_add(head, _sph(r), Vector3(sep * s, y, z), col)
		_add(head, _sph(r * 0.35), Vector3(sep * s + r * 0.3, y + r * 0.35, z - r * 0.7), WHITE)


## Cuadrupedo generico: cuerpo (capsula a lo largo de Z) y 4 patas con pivote en la cadera.
func _quad(c: Color, body_r: float, body_len: float, back_len: float, front_len: float, leg_r: float, width: float) -> Dictionary:
	var fz := -body_len * 0.5 + body_r * 0.8
	var bz := body_len * 0.5 - body_r * 0.8
	var fy := front_len + 0.03
	var by := back_len + 0.03
	var body := _piv(root, "body", Vector3(0.0, (fy + by) * 0.5 + body_r * 0.2, (fz + bz) * 0.5))
	body.rotation.x = atan2(fy - by, bz - fz)
	_add(body, _cap(body_r, body_len), Vector3.ZERO, c, Vector3(PI / 2.0, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		_leg("f", s, Vector3(width * s, fy, fz), front_len, leg_r, c)
		_leg("b", s, Vector3(width * s, by, bz), back_len, leg_r, c)
	return {"fy": fy, "by": by, "fz": fz, "bz": bz}


func _leg(prefix: String, side: float, pos: Vector3, ln: float, r: float, c: Color) -> void:
	var k := prefix + ("l" if side < 0.0 else "r")
	var lp := _piv(root, k, pos)
	_add(lp, _cap(r, ln + r), Vector3(0.0, -ln * 0.5, 0.0), c)
	_add(lp, _sph(r * 1.3), Vector3(0.0, -ln + r * 0.5, -r * 0.4), c.darkened(0.3))


# ---------------------------------------------------------------- animales
func _build_kid() -> void:
	# Niño chibi (cabeza grande, ojos azules grandes) vestido segun kids.gd.
	var top: Color = kid["top"]
	var sleeve: Color = kid["sleeve"]
	var pants: Color = kid["pants"]
	var shoes: Color = kid["shoes"]
	var vest: Color = kid["vest"]
	var panel: Color = kid["panel"]
	var body := _piv(root, "body", Vector3.ZERO)
	# piernas: pantalon largo / corto, zapatillas o botas
	for s in [-1.0, 1.0]:
		var leg := _piv(body, "legl" if s < 0.0 else "legr", Vector3(0.13 * s, 0.62, 0.0))
		if kid["shorts"]:
			_add(leg, _cap(0.12, 0.28), Vector3(0.0, -0.1, 0.0), pants)
			_add(leg, _box(Vector3(0.25, 0.04, 0.25)), Vector3(0.0, -0.22, 0.0), pants.lightened(0.35))   # basta doblada
			_add(leg, _cap(0.075, 0.38), Vector3(0.0, -0.38, 0.0), SKIN)
		else:
			_add(leg, _cap(0.105, 0.6), Vector3(0.0, -0.27, 0.0), pants)
			if kid["cargo"]:
				_add(leg, _box(Vector3(0.06, 0.14, 0.14)), Vector3(0.1 * s, -0.28, 0.0), pants.darkened(0.15))
		if kid["boots"]:
			_add(leg, _box(Vector3(0.21, 0.24, 0.28)), Vector3(0.0, -0.48, -0.03), shoes)
			_add(leg, _box(Vector3(0.22, 0.03, 0.1)), Vector3(0.0, -0.42, -0.14), WHITE)        # cordones
		else:
			_add(leg, _box(Vector3(0.2, 0.13, 0.32)), Vector3(0.0, -0.53, -0.05), shoes)
			_add(leg, _box(Vector3(0.12, 0.03, 0.14)), Vector3(0.0, -0.46, -0.12), WHITE)
		_add(leg, _box(Vector3(0.22, 0.05, 0.34)), Vector3(0.0, -0.6, -0.05), WHITE)             # suela
	# torso: poleron / chaqueta
	_add(body, _cap(0.27, 0.64), Vector3(0.0, 0.93, 0.0), top, Vector3.ZERO, Vector3(1.08, 1.0, 0.9))
	var band := CylinderMesh.new()
	band.top_radius = 0.275
	band.bottom_radius = 0.275
	band.height = 0.08
	_add(body, band, Vector3(0.0, 0.66, 0.0), top.darkened(0.15), Vector3.ZERO, Vector3(1.08, 1.0, 0.9))  # elastico
	if vest.a > 0.0:
		_add(body, _cap(0.285, 0.5), Vector3(0.0, 0.96, 0.0), vest, Vector3.ZERO, Vector3(1.07, 1.0, 0.93))
		for k in 3:
			_add(body, _box(Vector3(0.5, 0.025, 0.46)), Vector3(0.0, 0.82 + k * 0.12, 0.0), vest.darkened(0.15))
		_add(body, _box(Vector3(0.025, 0.42, 0.04)), Vector3(0.0, 0.96, -0.27), Color(0.85, 0.85, 0.9))   # cierre
	elif panel.a > 0.0:
		_add(body, _box(Vector3(0.22, 0.3, 0.06)), Vector3(0.07, 1.04, -0.23), panel)
		for k in 3:
			_add(body, _box(Vector3(0.46, 0.025, 0.06)), Vector3(0.0, 0.8 + k * 0.13, -0.22), top.darkened(0.2))
		_add(body, _box(Vector3(0.025, 0.5, 0.04)), Vector3(-0.04, 0.94, -0.25), Color(0.85, 0.85, 0.9))
	else:
		_add(body, _box(Vector3(0.34, 0.14, 0.05)), Vector3(0.0, 0.8, -0.24), top.darkened(0.12))      # bolsillo canguro
	if kid["strings"]:
		for s in [-1.0, 1.0]:
			_add(body, _cap(0.016, 0.2), Vector3(0.06 * s, 1.1, -0.25), WHITE, Vector3(0.25, 0.0, 0.0))
	if kid["hair_style"] != "hood":
		_add(body, _sph(0.2), Vector3(0.0, 1.22, 0.17), top.darkened(0.08), Vector3.ZERO, Vector3(1.5, 0.7, 1.0))  # gorro del poleron
	# brazos
	for s in [-1.0, 1.0]:
		var arm := _piv(body, "arml" if s < 0.0 else "armr", Vector3(0.33 * s, 1.17, 0.0))
		_add(arm, _cap(0.095, 0.46), Vector3(0.0, -0.2, 0.0), sleeve)
		_add(arm, _cap(0.1, 0.2), Vector3(0.0, -0.36, 0.0), sleeve.darkened(0.1))                  # puño
		_add(arm, _sph(0.085), Vector3(0.0, -0.47, 0.0), SKIN)
	_build_kid_head(_piv(body, "head", Vector3(0.0, 1.56, 0.0)))


func _build_kid_head(head: Node3D) -> void:
	var hair: Color = kid["hair"]
	var acc: Color = kid["accent"]
	var style: String = kid["hair_style"]
	_add(head, _sph(0.36), Vector3.ZERO, SKIN)
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.07), Vector3(0.35 * s, -0.02, 0.02), SKIN)                                 # orejas
	# ojos grandes azules estilo anime
	for s in [-1.0, 1.0]:
		var e := Vector3(0.13 * s, -0.02, -0.3)
		_add(head, _sph(0.095), e, Color(0.12, 0.08, 0.1), Vector3.ZERO, Vector3(0.95, 1.15, 0.5))
		_add(head, _sph(0.08), e + Vector3(0, -0.005, -0.02), Color(0.2, 0.5, 0.95), Vector3.ZERO, Vector3(0.9, 1.1, 0.5))
		_add(head, _sph(0.04), e + Vector3(0, -0.01, -0.04), BLACK, Vector3.ZERO, Vector3(1.0, 1.1, 0.5))
		_add(head, _sph(0.028), e + Vector3(0.025 * s, 0.04, -0.055), WHITE)
		_add(head, _box(Vector3(0.11, 0.022, 0.03)), Vector3(0.13 * s, 0.11, -0.31), hair.darkened(0.2), Vector3(0.0, 0.0, -0.15 * s))  # ceja
		_add(head, _sph(0.045), Vector3(0.21 * s, -0.12, -0.26), Color(1.0, 0.62, 0.6))            # mejillas
	_add(head, _box(Vector3(0.07, 0.018, 0.03)), Vector3(0.0, -0.17, -0.33), Color(0.55, 0.25, 0.2))  # boca
	_add(head, _sph(0.022), Vector3(0.0, -0.08, -0.355), SKIN.darkened(0.08))                       # nariz
	# pelo base (atras y arriba) + flequillo
	if style != "hood":
		_add(head, _sph(0.38), Vector3(0.0, 0.12, 0.09), hair, Vector3.ZERO, Vector3(1.0, 0.86, 1.0))
	if style != "hood" and style != "beanie":
		for k in 4:
			var x := -0.21 + k * 0.14
			_add(head, _sph(0.11), Vector3(x, 0.22, -0.24), hair, Vector3(0.0, 0.0, 0.3 - k * 0.2), Vector3(1.0, 0.7, 0.6))
	match style:
		"hood":
			_add(head, _sph(0.43), Vector3(0.0, 0.07, 0.15), acc, Vector3.ZERO, Vector3(1.05, 1.02, 1.0))
			_add(head, _ring(0.3, 0.07), Vector3(0.0, 0.02, -0.22), acc.darkened(0.08), Vector3(PI / 2.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.2))  # borde de la capucha
			for k in 3:
				_add(head, _sph(0.1), Vector3(-0.14 + k * 0.14, 0.2, -0.24), hair, Vector3.ZERO, Vector3(1.0, 0.7, 0.6))
			_add(head, _box(Vector3(0.14, 0.1, 0.02)), Vector3(0.0, 0.38, -0.08), Color(1.0, 0.7, 0.3), Vector3(-0.6, 0.0, 0.0))  # logo
		"ponytail":
			var pt := _piv(head, "pony", Vector3(0.0, 0.3, 0.3))
			_add(pt, _sph(0.05), Vector3.ZERO, acc)
			_add(pt, _sph(0.13), Vector3(0.0, -0.06, 0.12), hair)
			_add(pt, _sph(0.11), Vector3(0.0, -0.2, 0.2), hair)
			_add(pt, _sph(0.08), Vector3(0.0, -0.33, 0.22), hair)
		"messy":
			for k in 7:
				var a := -1.0 + k * 0.33
				_add(head, _cone(0.09, 0.24), Vector3(sin(a) * 0.22, 0.4, cos(a) * 0.12 + 0.02), hair, Vector3(-0.5 + k * 0.05, 0.0, -a * 0.7))
		"pigtails":
			for s in [-1.0, 1.0]:
				_add(head, _sph(0.045), Vector3(0.33 * s, 0.12, 0.12), acc)
				_add(head, _sph(0.14), Vector3(0.4 * s, 0.02, 0.15), hair)
				_add(head, _sph(0.11), Vector3(0.44 * s, -0.15, 0.17), hair)
				_add(head, _sph(0.08), Vector3(0.43 * s, -0.28, 0.17), hair)
		"beanie":
			_add(head, _sph(0.39), Vector3(0.0, 0.17, 0.04), acc, Vector3.ZERO, Vector3(1.03, 0.78, 1.03))
			_add(head, _ring(0.385, 0.08), Vector3(0.0, 0.14, 0.03), acc.darkened(0.15), Vector3.ZERO, Vector3(1.0, 1.4, 1.0))
			for k in 3:
				_add(head, _sph(0.09), Vector3(-0.12 + k * 0.12, 0.08, -0.3), hair, Vector3.ZERO, Vector3(1.0, 0.6, 0.5))
			for s in [-1.0, 1.0]:
				_add(head, _sph(0.12), Vector3(0.3 * s, 0.0, 0.04), hair, Vector3.ZERO, Vector3(0.6, 1.0, 1.0))
	if kid["glasses"]:
		var gc := Color(0.05, 0.04, 0.06)
		for s in [-1.0, 1.0]:
			_add(head, _ring(0.12, 0.028), Vector3(0.14 * s, -0.02, -0.36), gc, Vector3(PI / 2.0, 0.0, 0.0))
			_add(head, _box(Vector3(0.03, 0.03, 0.3)), Vector3(0.25 * s, 0.0, -0.2), gc)           # patillas
		_add(head, _box(Vector3(0.06, 0.025, 0.03)), Vector3(0.0, 0.0, -0.37), gc)


func _build_dog() -> void:
	var c := Color(0.82, 0.58, 0.32)
	var q := _quad(c, 0.26, 1.0, 0.42, 0.42, 0.085, 0.17)
	var head := _piv(root, "head", Vector3(0.0, float(q["fy"]) + 0.42, float(q["fz"]) - 0.22))
	_add(head, _sph(0.26), Vector3.ZERO, c)
	_add(head, _sph(0.15), Vector3(0.0, -0.07, -0.24), Color(0.96, 0.86, 0.7), Vector3.ZERO, Vector3(1.0, 0.8, 1.3))
	_add(head, _sph(0.055), Vector3(0.0, -0.02, -0.43), BLACK)
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.15), Vector3(0.23 * s, -0.05, 0.03), Color(0.45, 0.27, 0.12), Vector3(0.0, 0.0, 0.35 * s), Vector3(0.35, 1.0, 0.7))
	_eyes(head, 0.08, -0.21, 0.1, 0.045)
	_add(head, _box(Vector3(0.1, 0.02, 0.14)), Vector3(0.0, -0.16, -0.3), Color(1.0, 0.45, 0.55))   # lengua
	_add(root, _ring(0.2, 0.06), Vector3(0.0, float(q["fy"]) + 0.2, float(q["fz"]) - 0.02), tint, Vector3(PI / 2.0 - 0.5, 0.0, 0.0))
	var tail := _piv(root, "tail", Vector3(0.0, float(q["by"]) + 0.28, float(q["bz"]) + 0.2))
	tail.rotation.x = 0.7
	_add(tail, _cap(0.05, 0.4), Vector3(0.0, 0.18, 0.0), c)


func _build_cat() -> void:
	var c := Color(1.0, 0.62, 0.25)
	var q := _quad(c, 0.2, 0.9, 0.38, 0.38, 0.065, 0.13)
	var body: Node3D = p["body"]
	for i in 3:
		_add(body, _box(Vector3(0.42, 0.06, 0.06)), Vector3(0.0, 0.17, -0.2 + i * 0.2), c.darkened(0.3))
	var head := _piv(root, "head", Vector3(0.0, float(q["fy"]) + 0.34, float(q["fz"]) - 0.14))
	_add(head, _sph(0.22), Vector3.ZERO, c, Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
	for s in [-1.0, 1.0]:
		_add(head, _cone(0.09, 0.2), Vector3(0.13 * s, 0.2, 0.0), c, Vector3(0.0, 0.0, -0.35 * s))
	_add(head, _sph(0.12), Vector3(0.0, -0.07, -0.16), Color(1.0, 0.93, 0.8), Vector3.ZERO, Vector3(1.2, 0.7, 0.7))
	_add(head, _sph(0.035), Vector3(0.0, -0.03, -0.24), Color(1.0, 0.5, 0.6))
	_eyes(head, 0.05, -0.18, 0.09, 0.045, Color(0.2, 0.55, 0.15))
	_add(root, _ring(0.16, 0.05), Vector3(0.0, float(q["fy"]) + 0.16, float(q["fz"]) - 0.02), tint, Vector3(PI / 2.0 - 0.5, 0.0, 0.0))
	var tail := _piv(root, "tail", Vector3(0.0, float(q["by"]) + 0.22, float(q["bz"]) + 0.16))
	tail.rotation.x = 0.5
	_add(tail, _cap(0.045, 0.5), Vector3(0.0, 0.24, 0.0), c)
	var tip := _piv(tail, "tail2", Vector3(0.0, 0.46, 0.0))
	tip.rotation.x = -0.9
	_add(tip, _cap(0.045, 0.3), Vector3(0.0, 0.13, 0.0), c.darkened(0.3))


func _build_monkey() -> void:
	var c := Color(0.5, 0.32, 0.18)
	var face := Color(0.95, 0.78, 0.6)
	var q := _quad(c, 0.24, 0.72, 0.34, 0.62, 0.08, 0.21)
	var head := _piv(root, "head", Vector3(0.0, float(q["fy"]) + 0.36, float(q["fz"]) - 0.08))
	_add(head, _sph(0.25), Vector3.ZERO, c)
	_add(head, _sph(0.19), Vector3(0.0, -0.04, -0.15), face, Vector3.ZERO, Vector3(1.05, 0.9, 0.6))
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.09), Vector3(0.26 * s, 0.03, 0.0), face, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
	_eyes(head, 0.04, -0.25, 0.075, 0.04)
	_add(head, _box(Vector3(0.12, 0.02, 0.04)), Vector3(0.0, -0.11, -0.27), Color(0.4, 0.2, 0.15))
	_add(root, _ring(0.2, 0.06), Vector3(0.0, float(q["fy"]) + 0.16, float(q["fz"]) + 0.02), tint, Vector3(PI / 2.0 - 0.3, 0.0, 0.0))
	var tail := _piv(root, "tail", Vector3(0.0, float(q["by"]) + 0.2, float(q["bz"]) + 0.18))
	tail.rotation.x = 1.1
	_add(tail, _cap(0.045, 0.55), Vector3(0.0, 0.26, 0.0), c)
	var tip := _piv(tail, "tail2", Vector3(0.0, 0.5, 0.0))
	tip.rotation.x = -1.6
	_add(tip, _cap(0.045, 0.32), Vector3(0.0, 0.14, 0.0), c)


func _build_bird() -> void:
	var c := Color(0.3, 0.6, 1.0)
	var body := _piv(root, "body", Vector3(0.0, 0.66, 0.0))
	_add(body, _sph(0.34), Vector3.ZERO, c, Vector3.ZERO, Vector3(1.0, 0.92, 1.2))
	_add(body, _sph(0.27), Vector3(0.0, -0.06, -0.14), Color(1.0, 0.95, 0.75), Vector3.ZERO, Vector3(0.9, 0.9, 0.9))
	_add(body, _box(Vector3(0.36, 0.05, 0.3)), Vector3(0.0, 0.08, 0.45), c.darkened(0.25), Vector3(-0.4, 0.0, 0.0))
	var head := _piv(body, "head", Vector3(0.0, 0.36, -0.22))
	_add(head, _sph(0.23), Vector3.ZERO, c)
	_add(head, _cone(0.08, 0.22), Vector3(0.0, -0.03, -0.27), Color(1.0, 0.62, 0.1), Vector3(-PI / 2.0, 0.0, 0.0))
	_eyes(head, 0.05, -0.18, 0.1, 0.045)
	for i in 3:
		_add(head, _cone(0.05, 0.16), Vector3(0.0, 0.24, 0.02 + i * 0.07), tint, Vector3(0.3 + i * 0.25, 0.0, 0.0))
	_add(body, _ring(0.18, 0.06), Vector3(0.0, 0.2, -0.16), tint, Vector3(PI / 2.0 - 0.6, 0.0, 0.0))
	for s in [-1.0, 1.0]:
		var w := _piv(body, "wingl" if s < 0.0 else "wingr", Vector3(0.3 * s, 0.08, 0.0))
		_add(w, _box(Vector3(0.6, 0.05, 0.36)), Vector3(0.29 * s, 0.0, 0.03), c.darkened(0.15))
		_add(w, _box(Vector3(0.25, 0.05, 0.3)), Vector3(0.62 * s, 0.0, 0.08), tint)
		var leg := _piv(root, "legl" if s < 0.0 else "legr", Vector3(0.11 * s, 0.38, 0.0))
		_add(leg, _cap(0.035, 0.36), Vector3(0.0, -0.18, 0.0), Color(1.0, 0.62, 0.1))
		_add(leg, _box(Vector3(0.12, 0.04, 0.16)), Vector3(0.0, -0.36, -0.05), Color(1.0, 0.62, 0.1))


func _build_deer() -> void:
	var c := Color(0.72, 0.42, 0.22)
	var cream := Color(0.97, 0.88, 0.72)
	var q := _quad(c, 0.24, 1.0, 0.62, 0.62, 0.06, 0.14)
	var fy: float = q["fy"]
	var fz: float = q["fz"]
	var body: Node3D = p["body"]
	for i in 6:      # manchitas del lomo
		_add(body, _sph(0.04), Vector3(0.12 if i % 2 == 0 else -0.12, 0.2, -0.25 + i * 0.1), cream)
	_add(root, _cap(0.11, 0.6), Vector3(0.0, fy + 0.36, fz - 0.14), c, Vector3(0.45, 0.0, 0.0))
	var head := _piv(root, "head", Vector3(0.0, fy + 0.72, fz - 0.3))
	_add(head, _sph(0.19), Vector3.ZERO, c)
	_add(head, _sph(0.12), Vector3(0.0, -0.06, -0.2), cream, Vector3.ZERO, Vector3(0.9, 0.8, 1.3))
	_add(head, _sph(0.045), Vector3(0.0, -0.03, -0.35), BLACK)
	_eyes(head, 0.05, -0.14, 0.1, 0.045)
	var horn := Color(0.9, 0.78, 0.55)
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.1), Vector3(0.22 * s, 0.08, 0.05), c, Vector3(0.0, 0.0, 0.5 * s), Vector3(1.3, 0.5, 0.4))
		_add(head, _cap(0.028, 0.42), Vector3(0.16 * s, 0.34, 0.03), horn, Vector3(0.0, 0.0, -0.45 * s))
		_add(head, _cap(0.024, 0.24), Vector3(0.2 * s, 0.42, -0.08), horn, Vector3(-0.8, 0.0, -0.2 * s))
		_add(head, _cap(0.024, 0.26), Vector3(0.32 * s, 0.52, 0.03), horn, Vector3(0.0, 0.0, -1.0 * s))
	_add(root, _ring(0.16, 0.05), Vector3(0.0, fy + 0.34, fz - 0.13), tint, Vector3(0.45, 0.0, 0.0))
	var tail := _piv(root, "tail", Vector3(0.0, float(q["by"]) + 0.26, float(q["bz"]) + 0.2))
	_add(tail, _sph(0.09), Vector3(0.0, 0.05, 0.02), cream)


func _build_leopard() -> void:
	var c := Color(0.96, 0.72, 0.28)
	var q := _quad(c, 0.23, 1.1, 0.44, 0.42, 0.08, 0.16)
	var spot := Color(0.3, 0.17, 0.08)
	var body: Node3D = p["body"]
	for i in 14:     # manchas repartidas por el lomo y los costados
		var a := -1.3 + (i % 4) * 0.87
		_add(body, _sph(0.055), Vector3(sin(a) * 0.215, cos(a) * 0.215, -0.38 + i * 0.058), spot, Vector3.ZERO, Vector3(1.0, 1.0, 1.2))
	var head := _piv(root, "head", Vector3(0.0, float(q["fy"]) + 0.36, float(q["fz"]) - 0.2))
	_add(head, _sph(0.23), Vector3.ZERO, c, Vector3.ZERO, Vector3(1.05, 0.95, 1.0))
	_add(head, _sph(0.14), Vector3(0.0, -0.08, -0.17), Color(1.0, 0.94, 0.82), Vector3.ZERO, Vector3(1.1, 0.7, 0.8))
	_add(head, _sph(0.04), Vector3(0.0, -0.03, -0.27), BLACK)
	_eyes(head, 0.05, -0.19, 0.1, 0.045, Color(0.15, 0.4, 0.2))
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.085), Vector3(0.17 * s, 0.19, 0.02), c, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		_add(head, _sph(0.045), Vector3(0.17 * s, 0.19, -0.03), spot, Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		_add(head, _sph(0.03), Vector3(0.07 * s, 0.17, -0.14), spot)
	_add(root, _ring(0.18, 0.055), Vector3(0.0, float(q["fy"]) + 0.18, float(q["fz"]) - 0.03), tint, Vector3(PI / 2.0 - 0.5, 0.0, 0.0))
	var tail := _piv(root, "tail", Vector3(0.0, float(q["by"]) + 0.2, float(q["bz"]) + 0.2))
	tail.rotation.x = 1.0
	_add(tail, _cap(0.045, 0.6), Vector3(0.0, 0.3, 0.0), c)
	_add(tail, _sph(0.065), Vector3(0.0, 0.6, 0.0), spot)


func _build_penguin() -> void:
	var c := Color(0.13, 0.17, 0.3)
	var orange := Color(1.0, 0.6, 0.12)
	var body := _piv(root, "body", Vector3(0.0, 0.62, 0.0))
	_add(body, _cap(0.33, 0.95), Vector3.ZERO, c)
	_add(body, _cap(0.27, 0.78), Vector3(0.0, -0.05, -0.1), WHITE)
	var head := _piv(body, "head", Vector3(0.0, 0.52, -0.02))
	_add(head, _sph(0.27), Vector3.ZERO, c)
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.13), Vector3(0.1 * s, 0.0, -0.16), WHITE, Vector3.ZERO, Vector3(1.0, 1.2, 0.8))
	_add(head, _cone(0.07, 0.18), Vector3(0.0, -0.04, -0.3), orange, Vector3(-PI / 2.0, 0.0, 0.0))
	_eyes(head, 0.05, -0.25, 0.1, 0.042)
	_add(body, _ring(0.27, 0.07), Vector3(0.0, 0.29, -0.01), tint, Vector3.ZERO, Vector3(1.0, 1.5, 1.0))      # bufanda
	_add(body, _box(Vector3(0.1, 0.26, 0.05)), Vector3(0.12, 0.14, -0.33), tint)
	for s in [-1.0, 1.0]:
		var w := _piv(body, "wingl" if s < 0.0 else "wingr", Vector3(0.32 * s, 0.2, 0.0))
		_add(w, _cap(0.08, 0.5), Vector3(0.05 * s, -0.22, 0.0), c, Vector3.ZERO, Vector3(0.6, 1.0, 1.2))
		var leg := _piv(root, "legl" if s < 0.0 else "legr", Vector3(0.14 * s, 0.16, 0.0))
		_add(leg, _sph(0.12), Vector3(0.0, -0.1, -0.08), orange, Vector3.ZERO, Vector3(1.0, 0.45, 1.5))


func _build_owl() -> void:
	var c := Color(0.52, 0.4, 0.62)
	var cream := Color(0.98, 0.9, 0.75)
	var body := _piv(root, "body", Vector3(0.0, 0.64, 0.0))
	_add(body, _cap(0.33, 0.85), Vector3.ZERO, c)
	_add(body, _sph(0.27), Vector3(0.0, -0.08, -0.12), cream, Vector3.ZERO, Vector3(1.0, 1.15, 0.9))
	for i in 6:
		_add(body, _sph(0.04), Vector3(-0.12 + (i % 3) * 0.12, -0.02 - (i / 3) * 0.14, -0.36 + (i / 3) * 0.015), c.darkened(0.2))
	var head := _piv(body, "head", Vector3(0.0, 0.42, -0.03))
	_add(head, _sph(0.31), Vector3.ZERO, c, Vector3.ZERO, Vector3(1.1, 0.9, 1.0))
	for s in [-1.0, 1.0]:
		_add(head, _sph(0.15), Vector3(0.13 * s, 0.02, -0.21), cream, Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
		_add(head, _sph(0.1), Vector3(0.13 * s, 0.02, -0.27), Color(1.0, 0.78, 0.15), Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
		_add(head, _sph(0.055), Vector3(0.13 * s, 0.02, -0.32), BLACK, Vector3.ZERO, Vector3(1.0, 1.0, 0.6))
		_add(head, _cone(0.08, 0.2), Vector3(0.2 * s, 0.3, 0.0), c.darkened(0.2), Vector3(0.0, 0.0, -0.35 * s))
	_add(head, _cone(0.05, 0.13), Vector3(0.0, -0.08, -0.31), Color(1.0, 0.62, 0.1), Vector3(-PI / 2.0 - 0.5, 0.0, 0.0))
	_add(body, _ring(0.29, 0.06), Vector3(0.0, 0.2, -0.01), tint)
	for s in [-1.0, 1.0]:
		var w := _piv(body, "wingl" if s < 0.0 else "wingr", Vector3(0.3 * s, 0.1, 0.0))
		_add(w, _box(Vector3(0.75, 0.05, 0.46)), Vector3(0.36 * s, 0.0, 0.03), c.darkened(0.15))
		_add(w, _box(Vector3(0.3, 0.05, 0.36)), Vector3(0.82 * s, 0.0, 0.08), tint)
		var leg := _piv(root, "legl" if s < 0.0 else "legr", Vector3(0.12 * s, 0.26, 0.0))
		_add(leg, _cap(0.04, 0.26), Vector3(0.0, -0.12, 0.0), Color(1.0, 0.62, 0.1))
		_add(leg, _box(Vector3(0.14, 0.04, 0.18)), Vector3(0.0, -0.24, -0.05), Color(1.0, 0.62, 0.1))


# ---------------------------------------------------------------- animacion
func animate(speed: float, on_floor: bool, vy: float, dt: float, flapping: bool) -> void:
	if root == null:
		return
	var amp := clampf(speed / 7.0, 0.0, 1.25)
	phase += dt * (3.0 + speed * 1.25)
	var s := sin(phase)
	root.position.y = absf(s) * 0.07 * amp if on_floor else 0.0
	match animal:
		"nino":
			var sw := s * 0.9 * amp
			if on_floor:
				_rx("legl", sw); _rx("legr", -sw); _rx("arml", -sw); _rx("armr", sw)
			else:
				_rx("legl", 0.7); _rx("legr", -0.4); _rx("arml", 2.6); _rx("armr", 2.4)
			if p.has("pony"):
				(p["pony"] as Node3D).rotation.x = -0.15 - absf(s) * 0.35 * amp
		"perro", "mono", "ciervo", "leopardo":
			if on_floor:
				var f := s * 0.85 * amp
				var b := sin(phase + PI * 0.75) * 0.85 * amp
				_rx("fl", f); _rx("fr", sin(phase + 0.35) * 0.85 * amp); _rx("bl", b); _rx("br", sin(phase + PI * 0.75 + 0.35) * 0.85 * amp)
			else:
				_rx("fl", 0.8); _rx("fr", 0.8); _rx("bl", -0.8); _rx("br", -0.8)
			if p.has("tail"):
				(p["tail"] as Node3D).rotation.z = sin(phase * 1.6) * 0.45
		"gato":
			if on_floor:
				var t := s * 0.8 * amp
				_rx("fl", t); _rx("br", t); _rx("fr", -t); _rx("bl", -t)
			else:
				_rx("fl", 0.9); _rx("fr", 0.9); _rx("bl", -0.9); _rx("br", -0.9)
			(p["tail"] as Node3D).rotation.z = sin(phase * 0.8) * 0.3
		"pinguino":
			root.rotation.x = lerpf(root.rotation.x, -1.35 * slide, minf(1.0, 10.0 * dt))      # de panza
			root.position.y += 0.32 * absf(root.rotation.x) / 1.35
			root.rotation.z = s * 0.14 * amp * (1.0 - slide)                                     # camina balanceandose
			var fl := 0.25 + absf(s) * 0.3 if on_floor else 1.3 + sin(phase * 2.0) * 0.3
			(p["wingl"] as Node3D).rotation.z = -fl
			(p["wingr"] as Node3D).rotation.z = fl
			_rx("legl", s * 0.7 * amp); _rx("legr", -s * 0.7 * amp)
		"pajaro", "buho":
			var wing := 0.15
			if not on_floor:
				wing = sin(phase * 2.6) * 0.9 if flapping or vy > 0.0 else 0.25
			elif speed > 0.5:
				wing = 0.35 + s * 0.15
			(p["wingl"] as Node3D).rotation.z = -wing
			(p["wingr"] as Node3D).rotation.z = wing
			var lg := s * 0.9 * amp if on_floor else 0.6
			_rx("legl", lg); _rx("legr", -lg if on_floor else 0.6)


func _rx(key: String, v: float) -> void:
	if p.has(key):
		(p[key] as Node3D).rotation.x = v


## Pose de empujon: brazos (o patas delanteras) hacia adelante. Se llama despues de animate().
func pose_push() -> void:
	for k in ["arml", "armr", "fl", "fr"]:
		_rx(k, 1.5)
