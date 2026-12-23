extends Node3D
## Muralla con 3 puertas que suben y bajan a destiempo (etapa 10). Siempre hay al menos una abierta.

const LANES := [-4.5, 0.0, 4.5]
const PERIOD := 4.8
const H := 3.0

var phase := 0.0
var track_d := 0.0
var t := 0.0
var doors: Array = []


func _ready() -> void:
	add_to_group("traps")
	var stone := Color(0.55, 0.55, 0.68)
	for p in [[-6.6, 0.8], [-2.25, 1.1], [2.25, 1.1], [6.6, 0.8]]:
		_block(self, Vector3(p[0], H * 0.5 + 0.3, 0), Vector3(p[1], H + 0.6, 1.2), stone)
	for i in 14:
		if i % 2 == 0:
			_visual(self, Vector3(-6.5 + i, H + 1.4, 0), Vector3(0.8, 0.6, 1.2), stone)
	_visual(self, Vector3(0, H + 0.85, 0), Vector3(14.0, 0.5, 1.2), stone.darkened(0.15))
	for x in LANES:
		var d := AnimatableBody3D.new()
		d.sync_to_physics = false
		d.position.x = x
		add_child(d)
		_block(d, Vector3(0, H * 0.5, 0), Vector3(3.38, H, 0.5), Color(0.62, 0.36, 0.2), true)
		for k in [-1.0, 1.0]:
			_visual(d, Vector3(0, H * 0.5 + k * 0.9, 0), Vector3(3.4, 0.25, 0.6), Color(0.95, 0.75, 0.25))
		doors.append(d)


func _visual(parent: Node3D, pos: Vector3, size: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)


func _block(parent: Node3D, pos: Vector3, size: Vector3, c: Color, parent_is_body := false) -> void:
	var body := parent
	if not parent_is_body:
		body = StaticBody3D.new()
		parent.add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)
	_visual(body, pos, size, c)


## 0 = cerrada, 1 = abierta (hundida en el suelo)
func _open(i: int, tt: float) -> float:
	var c := fposmod((tt + phase) / PERIOD + i / 3.0, 1.0)
	return clampf(minf(c / 0.08, (0.6 - c) / 0.08), 0.0, 1.0)


func blocked(x: float, eta: float) -> bool:
	for i in 3:
		if absf(x - LANES[i]) < 1.35:
			return _open(i, t + eta) < 0.95 or _open(i, t + eta + 0.3) < 0.95
	return true


func _physics_process(dt: float) -> void:
	t += dt
	for i in 3:
		(doors[i] as Node3D).position.y = -(H + 0.05) * _open(i, t)
