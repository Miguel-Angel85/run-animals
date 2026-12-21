extends SceneTree
## Saca una foto de los 5 niños (de frente y de espaldas) para revisar su diseño.
## Uso (con ventana, no --headless):  & $env:GODOT --path proyecto-godot -s tools/preview_kids.gd -- <salida.png>

const Kids := preload("res://scripts/actors/kids.gd")
const Model := preload("res://scripts/actors/animal_model.gd")
const ORDER := ["capucha", "coleta", "gafas", "trenzas", "gorro"]


func _initialize() -> void:
	var out := "user://kids_preview.png"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	root.size = Vector2i(1500, 900)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.07, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 0.6
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
	world.add_child(sun)
	for i in ORDER.size():
		for back in [false, true]:
			var m := Model.new()
			world.add_child(m)
			m.build("nino", Kids.DATA[ORDER[i]]["color"], Kids.DATA[ORDER[i]])
			m.position = Vector3(-4.0 + i * 2.0, 0.0 if not back else -2.3, 0.0)
			m.rotation.y = PI if not back else 0.0
	var cam := Camera3D.new()
	cam.fov = 45
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.2, 7.5), Vector3(0, -0.35, 0))
	for k in 4:
		await process_frame
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("OK ", out)
	quit()
