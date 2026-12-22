extends Node3D
## Carrera 1: crea al jugador y 4 rivales, cuenta regresiva, posiciones, camara y fin de carrera.

const RacerScene := preload("res://scenes/actors/racer.tscn")
const Level := preload("res://scripts/world/level_data.gd")
const Portal := preload("res://scripts/portal.gd")
const Animals := preload("res://scripts/actors/animals.gd")

const Kids := preload("res://scripts/actors/kids.gd")
# rivales: [diseño en kids.gd, habilidad (velocidad), probabilidad de elegir bien el animal]
const RIVALS := [
	["capucha", 0.95, 0.85],
	["coleta", 0.92, 0.8],
	["gorro", 0.9, 0.7],
	["trenzas", 0.87, 0.6],
]
const MAX_TIME := 200.0

@onready var cam: Camera3D = $Camera3D
@onready var track: Node3D = $Track
@onready var hud: Control = $HUD/Overlay

var racers: Array = []
var player: CharacterBody3D
var state := "countdown"      # countdown -> race -> done
var countdown := 3.6
var race_time := 0.0
var ranking: Array = []
var finish_count := 0
var player_section := -1
var banner_t := 99.0
var done_t := 0.0
var autotest := false
var _log_t := 0.0


func _ready() -> void:
	_bind()
	autotest = "autotest" in OS.get_cmdline_user_args()
	var lanes := [-5.0, -2.5, 0.0, 2.5, 5.0]
	var slots := [2, 0, 1, 3, 4]
	player = _spawn(Kids.PLAYER, true, lanes[slots[0]], 1.0, 1.0)
	for i in RIVALS.size():
		var r: Array = RIVALS[i]
		_spawn(r[0], false, lanes[slots[i + 1]], r[1], r[2])
	cam.global_position = player.global_position + Vector3(0.0, 5.0, 9.0)
	hud.main = self
	_rank()


func _spawn(kid: String, is_player: bool, x: float, skill: float, smart: float) -> CharacterBody3D:
	var r := RacerScene.instantiate()
	var data: Dictionary = Kids.DATA[kid]
	r.kid_id = kid
	r.racer_name = data["name"]
	r.color = data["color"]
	r.is_player = is_player
	r.ai = (not is_player) or autotest
	r.ai_lane = x
	r.ai_skill = skill
	r.ai_smart = smart
	add_child(r)
	r.global_position = Vector3(x, 0.1, -6.0)
	r.checkpoint = Vector3(0.0, 0.2, -6.0)
	racers.append(r)
	return r


func _bind() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE], "restart": [KEY_ENTER, KEY_KP_ENTER, KEY_R],
		"animal_1": [KEY_1, KEY_KP_1], "animal_2": [KEY_2, KEY_KP_2], "animal_3": [KEY_3, KEY_KP_3],
		"animal_4": [KEY_4, KEY_KP_4], "animal_5": [KEY_5, KEY_KP_5],
		"animal_prev": [KEY_Q], "animal_next": [KEY_E],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		InputMap.action_erase_events(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)


func player_choose(i: int) -> void:
	if state == "done" or i < 0 or i >= Animals.ORDER.size():
		return
	player.set_animal(Animals.ORDER[i])


func restart() -> void:
	get_tree().reload_current_scene()


func _process(dt: float) -> void:
	match state:
		"countdown":
			countdown -= dt
			if countdown <= 0.0:
				state = "race"
				for r in racers:
					r.can_move = true
		"race", "done":
			race_time += dt
	if state == "done":
		done_t += dt

	for r in racers:
		if not r.finished and -r.global_position.z >= Level.FINISH_D:
			finish_count += 1
			r.finish(race_time, finish_count)
			if r == player:
				state = "done"
				track.burst_confetti()
				Portal.avance(Level.SECTIONS.size(), Level.SECTIONS.size(), "Carrera 1 · %d.º lugar" % finish_count, true)
	if state == "race" and race_time > MAX_TIME:
		state = "done"
	_rank()

	# entrada a un tramo nuevo -> cartel con la pista del animal recomendado
	var sec := Level.section_at(-player.global_position.z)
	if sec != player_section:
		player_section = sec
		if state != "done":
			Portal.avance(sec + 1, Level.SECTIONS.size(), "Carrera 1 · " + String(Level.SECTIONS[sec]["name"]).capitalize())
		banner_t = 0.0
	banner_t += dt

	if state != "done":
		for i in Animals.ORDER.size():
			if Input.is_action_just_pressed("animal_%d" % (i + 1)):
				player_choose(i)
		if Input.is_action_just_pressed("animal_next") or Input.is_action_just_pressed("animal_prev"):
			var cur := Animals.ORDER.find(player.animal)
			var step := 1 if Input.is_action_just_pressed("animal_next") else -1
			player_choose(posmod(cur + step, Animals.ORDER.size()))
	elif done_t > 1.2 and Input.is_action_just_pressed("restart"):
		restart()

	_camera(dt)
	if autotest:
		_autotest_log(dt)


func _rank() -> void:
	ranking = racers.duplicate()
	ranking.sort_custom(func(a, b):
		if a.finished != b.finished:
			return a.finished
		if a.finished:
			return a.place < b.place
		return -a.global_position.z > -b.global_position.z)


func player_place() -> int:
	return ranking.find(player) + 1


func _camera(dt: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var portrait := vp.y > vp.x
	cam.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	cam.fov = 70.0 if portrait else 62.0
	var back := 6.8 if portrait else 8.5
	var high := 4.4 if portrait else 5.2
	var target := player.global_position
	target.y = maxf(target.y, -4.0)
	var desired := target + Vector3(target.x * -0.25, high, back)
	cam.global_position = cam.global_position.lerp(desired, 1.0 - exp(-6.0 * dt))
	cam.look_at(target + Vector3(-target.x * 0.15, 1.0, -5.0))


func _autotest_log(dt: float) -> void:
	_log_t += dt
	if _log_t >= 5.0:
		_log_t = 0.0
		var parts := []
		for r in racers:
			parts.append("%s:%s d=%.0f y=%.1f caidas=%d%s" % [r.racer_name, r.animal, -r.global_position.z, r.global_position.y, r.falls, " META" if r.finished else ""])
		print("[t=%.0f] " % race_time, " | ".join(parts))
	var all_done := true
	for r in racers:
		all_done = all_done and r.finished
	if all_done or race_time > 150.0:
		for r in ranking:
			print("RESULTADO %d. %s %s (%.1f s, caidas %d)" % [ranking.find(r) + 1, r.racer_name, "META" if r.finished else "sin terminar d=%.0f" % (-r.global_position.z), r.finish_time, r.falls])
		get_tree().quit()
