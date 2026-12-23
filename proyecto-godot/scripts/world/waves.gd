extends Node3D
## Olas que bajan por el rio de lado a lado (etapa 6): hay que saltarlas.

var level: RefCounted
var from_d := 0.0
var to_d := 0.0
var count := 4
var speed := 5.5
var t := 0.0
var waves: Array = []


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.65, 1.0)
	m.roughness = 0.2
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color(1, 1, 1)
	for i in count:
		var a := Area3D.new()
		a.collision_layer = 4
		a.collision_mask = 2
		add_child(a)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(13.6, 0.65, 0.7)
		cs.shape = sh
		cs.position.y = 0.33
		a.add_child(cs)
		for part in [[0.75, 0.0, m], [0.28, 0.62, foam]]:
			var mi := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = part[0]
			cy.bottom_radius = part[0]
			cy.height = 13.6
			cy.radial_segments = 14
			mi.mesh = cy
			mi.material_override = part[2]
			mi.rotation.z = PI / 2.0
			mi.position = Vector3(0, part[1], 0.25 if part[1] > 0.0 else 0.0)
			a.add_child(mi)
		waves.append(a)


func _physics_process(dt: float) -> void:
	t += dt
	var span := to_d - from_d
	for i in count:
		var d := to_d - fmod(t * speed + span * i / count, span)
		var a: Area3D = waves[i]
		a.position = level.world(d, 0.0, level.floor_y(d))
		a.rotation.y = level.yaw(d)
		a.scale = Vector3(1.0, clampf(minf(d - from_d, to_d - d) / 2.0, 0.05, 1.0), 1.0)
		for b in a.get_overlapping_bodies():
			if b.has_method("knock"):
				b.knock(a.global_basis.orthonormalized() * Vector3(0.0, 4.5, 7.0))
