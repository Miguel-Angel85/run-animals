extends Node3D
## Trampolin: lanza hacia arriba a quien lo pise.

var width := 14.0
var power := 14.0
var area: Area3D
var bed: Node3D


func _ready() -> void:
	area = Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	add_child(area)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.5, 1.6)
	cs.shape = sh
	cs.position.y = 0.2
	area.add_child(cs)
	for part in [[Vector3(width, 0.1, 1.7), 0.05, Color(0.2, 0.2, 0.35)], [Vector3(width - 0.3, 0.14, 1.2), 0.08, Color(1.0, 0.3, 0.6)]]:
		bed = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		bed.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = part[2]
		bed.material_override = m
		bed.position.y = part[1]
		add_child(bed)


func _physics_process(_dt: float) -> void:
	bed.scale.y = lerpf(bed.scale.y, 1.0, 0.15)
	for b in area.get_overlapping_bodies():
		if b.has_method("bounce") and b.velocity.y < 3.0:
			b.bounce(power)
			bed.scale.y = 4.0
