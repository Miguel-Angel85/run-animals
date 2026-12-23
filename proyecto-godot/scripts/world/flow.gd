extends Node3D
## Flechas que muestran hacia donde arrastra una corriente de agua o una cinta transportadora.

var level: RefCounted
var zone: Dictionary = {}
var arrows: Array = []
var t := 0.0


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = zone["arrow"]
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var n := int((float(zone["to"]) - float(zone["from"])) / 5.0) * 2
	for i in n:
		var a := Node3D.new()
		add_child(a)
		var inner := Node3D.new()
		inner.rotation.y = atan2(-float(zone["vx"]), float(zone["vd"]))
		a.add_child(inner)
		for s in [-1.0, 1.0]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.03, 1.1)
			mi.mesh = bm
			mi.material_override = m
			mi.rotation.y = 0.75 * s
			mi.position = Vector3(0.36 * s, 0.03, 0.0)
			inner.add_child(mi)
		arrows.append(a)


func _process(dt: float) -> void:
	t += dt
	var from: float = zone["from"]
	var span: float = float(zone["to"]) - from
	for i in arrows.size():
		var d := from + fposmod(i * 2.5 + t * float(zone["vd"]), span)
		var x := -6.0 + fposmod((i % 4) * 3.4 + 1.0 + t * float(zone["vx"]), 12.0)
		(arrows[i] as Node3D).position = level.world(d, x, level.floor_y(d) + 0.03)
		(arrows[i] as Node3D).rotation.y = level.yaw(d)
