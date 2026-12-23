extends Node3D
## Bloque empujador: va y viene de lado a lado de la pista y empuja a quien toque (puede tirarlo al vacio).

@export var amplitude := 7.5
@export var speed := 1.4
@export var phase := 0.0
@export var size := Vector3(3.0, 1.8, 2.0)
@export var block_color := Color(0.25, 0.8, 1.0)

var block: Node3D
var area: Area3D
var t := 0.0
var vx := 0.0


func _ready() -> void:
	block = Node3D.new()
	add_child(block)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = block_color
	m.roughness = 0.4
	mi.material_override = m
	mi.position.y = size.y * 0.5
	block.add_child(mi)
	# cara: dos ojos enojados para que se lea como obstaculo
	var eye_m := StandardMaterial3D.new()
	eye_m.albedo_color = Color(1, 1, 1)
	var pupil_m := StandardMaterial3D.new()
	pupil_m.albedo_color = Color(0.1, 0.05, 0.15)
	for s in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		e.mesh = sm
		e.material_override = eye_m
		e.position = Vector3(0.6 * s, size.y * 0.62, size.z * 0.5)
		block.add_child(e)
		var pu := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.13
		pm.height = 0.26
		pu.mesh = pm
		pu.material_override = pupil_m
		pu.position = Vector3(0.6 * s, size.y * 0.6, size.z * 0.5 + 0.22)
		block.add_child(pu)
	area = Area3D.new()
	area.collision_layer = 4
	area.collision_mask = 2
	block.add_child(area)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size + Vector3(0.2, 0.0, 0.2)
	cs.shape = sh
	cs.position.y = size.y * 0.5
	area.add_child(cs)


func _physics_process(dt: float) -> void:
	t += dt
	var x := sin(t * speed + phase) * amplitude
	vx = (x - block.position.x) / maxf(dt, 0.001)
	block.position.x = x
	for b in area.get_overlapping_bodies():
		if b.has_method("knock"):
			var side := signf(to_local(b.global_position).x - block.position.x)
			if side == 0.0:
				side = 1.0
			b.knock(global_basis * Vector3(side * (7.0 + absf(vx) * 0.4), 5.0, 2.5))
