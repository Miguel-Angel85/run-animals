extends Node3D
## Barra giratoria: un poste fijo y 1-2 brazos que barren la pista. Los brazos son Area3D (capa 3):
## al tocar a un corredor lo lanzan en la direccion del giro. Se esquivan saltando.

@export var radius := 7.0
@export var speed := 1.8         # rad/s (negativo = gira al reves)
@export var arms := 1
@export var height := 0.55
@export var arm_color := Color(1.0, 0.3, 0.35)

var pivot: Node3D
var area: Area3D


func _ready() -> void:
	var post_mat := _mat(Color(0.95, 0.95, 1.0))
	var post := StaticBody3D.new()
	add_child(post)
	var pm := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.55
	cyl.height = 1.5
	pm.mesh = cyl
	pm.material_override = post_mat
	pm.position.y = 0.75
	post.add_child(pm)
	var pc := CollisionShape3D.new()
	var ps := CylinderShape3D.new()
	ps.radius = 0.5
	ps.height = 1.5
	pc.shape = ps
	pc.position.y = 0.75
	post.add_child(pc)

	pivot = Node3D.new()
	add_child(pivot)
	area = Area3D.new()
	area.collision_layer = 4
	area.collision_mask = 2
	area.monitorable = true
	pivot.add_child(area)
	var arm_mat := _mat(arm_color)
	var stripe_mat := _mat(Color(1, 1, 1))
	for i in arms:
		var rot := PI * float(i) / float(arms)
		var arm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(radius * 2.0, 0.38, 0.38)
		arm.mesh = bm
		arm.material_override = arm_mat
		arm.position.y = height
		arm.rotation.y = rot
		pivot.add_child(arm)
		for k in range(-3, 4):
			if k == 0:
				continue
			var st := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.3, 0.4, 0.4)
			st.mesh = sm
			st.material_override = stripe_mat
			st.position = Vector3(k * radius / 3.5, 0.0, 0.0)
			arm.add_child(st)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(radius * 2.0, 0.4, 0.45)
		cs.shape = sh
		cs.position.y = height
		cs.rotation.y = rot
		area.add_child(cs)
	var cap := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.6
	cm.height = 0.8
	cap.mesh = cm
	cap.material_override = arm_mat
	cap.position.y = 1.5
	add_child(cap)


func _physics_process(dt: float) -> void:
	pivot.rotate_y(speed * dt)
	for b in area.get_overlapping_bodies():
		if b.has_method("knock"):
			var rel: Vector3 = b.global_position - global_position
			rel.y = 0.0
			# velocidad tangencial del brazo en ese punto: w x r
			var tang := Vector3(rel.z, 0.0, -rel.x).normalized() * signf(speed)
			var power := 5.0 + absf(speed) * rel.length() * 0.35
			b.knock(tang * power + rel.normalized() * 2.0 + Vector3.UP * 6.0)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	return m
