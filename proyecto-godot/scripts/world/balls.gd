extends Node3D
## Bolas que bajan rodando por la rampa (etapa 2), nieve, cocos, fuego y balas de cañon (etapas 4 a 10). Cada una es un Area3D (capa 3) que empuja cuesta abajo.

var r := 0.6
var colors: Array = [Color(1.0, 0.35, 0.4), Color(0.3, 0.6, 1.0), Color(1.0, 0.8, 0.2), Color(0.75, 0.4, 0.95)]

var level: RefCounted
var from_d := 0.0
var to_d := 0.0
var count := 8
var speed := 8.5
var t := 0.0
var balls: Array = []


func _ready() -> void:
	for i in count:
		var a := Area3D.new()
		a.collision_layer = 4
		a.collision_mask = 2
		add_child(a)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r * 0.9
		cs.shape = sh
		a.add_child(cs)
		var mesh := Node3D.new()
		a.add_child(mesh)
		_part(mesh, r, 1.0, colors[i % colors.size()])
		_part(mesh, r * 1.03, 0.3, Color(1, 1, 1) if colors[0].v < 0.94 else Color(0.7, 0.82, 0.95))      # franja: se nota que rueda
		balls.append({"area": a, "mesh": mesh, "cycle": -1, "x": 0.0})


func _part(parent: Node3D, rad: float, squash: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.scale = Vector3(squash, 1.0, 1.0)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	mi.material_override = m
	parent.add_child(mi)


func _physics_process(dt: float) -> void:
	t += dt
	var span := to_d - from_d
	for i in balls.size():
		var b: Dictionary = balls[i]
		var run := t * speed + span * float(i) / float(count)
		var cycle := int(run / span)
		if cycle != b["cycle"]:
			b["cycle"] = cycle
			b["x"] = randf_range(-6.0, 6.0)
		var d := to_d - fmod(run, span)
		var area: Area3D = b["area"]
		area.position = level.world(d, b["x"], level.floor_y(d) + r)
		area.rotation.y = level.yaw(d)
		var edge := minf(d - from_d, to_d - d)           # aparece y desaparece suave en los extremos
		(b["mesh"] as Node3D).scale = Vector3.ONE * clampf(edge / 1.5, 0.05, 1.0)
		(b["mesh"] as Node3D).rotation.x = run / r
		for body in area.get_overlapping_bodies():
			if body.has_method("knock"):
				var side := signf(area.to_local(body.global_position).x)
				body.knock(area.global_basis * Vector3(side * 3.0, 5.0, 8.0))
