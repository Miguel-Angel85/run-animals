extends CharacterBody3D
## Corredor (jugador o rival con IA). Toma la velocidad y las habilidades del animal elegido
## (tabla en scripts/actors/animals.gd). Fisica manual con move_and_slide.

signal animal_changed(racer)

const Animals := preload("res://scripts/actors/animals.gd")
const Level := preload("res://scripts/world/level_data.gd")
const Kids := preload("res://scripts/actors/kids.gd")
const GRAVITY := 20.0
const CHANGE_COOLDOWN := 1.5     # segundos entre cambios de animal
const PUSH_COOLDOWN := 1.0       # segundos entre empujones
const PUSH_RANGE := 2.4
const RUN := 1.28                # cuanto mas rapido va el jugador al correr
const RUN_TIME := 4.0            # segundos de aliento; se recupera en RUN_REST
const RUN_REST := 5.0
const FLY_TIME := 2.6            # energia de vuelo del pajaro (s); se recarga en el suelo
const MASK_WORLD := 1
const MASK_HAZARD := 4

var racer_name := "TÚ"
var color := Color(1.0, 0.55, 0.15)
var kid_id := Kids.PLAYER        # diseño del niño (scripts/actors/kids.gd)
var is_player := false
var ai := false
var animal := ""
var stats: Dictionary = {}
var can_move := false
var finished := false
var finish_time := 0.0
var place := 0
var change_cd := 0.0
var air_jumps_left := 0
var stamina := FLY_TIME
var flying := false
var stun := 0.0
var knock_immune := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var facing := 0.0
var level: RefCounted            # scripts/world/level_data.gd (lo asigna main.gd)
var dist := 0.0                  # posicion en la pista: metros recorridos y lateral
var lat := 0.0
var checkpoint_d := 6.0
var corre := false               # corriendo (Shift o boton CORRER); solo el jugador
var agacha := false              # agachado: va lento, pero los golpes casi no lo mueven
var breath := 1.0                # aliento para correr, de 0 a 1
var tired := false               # se quedo sin aliento: espera a recuperar un poco
var low_k := 0.0
var push_cd := 0.0
var push_t := 0.0                # pose de empujon
var air_t := 0.0
var run_t := 0.0                 # leopardo: segundos corriendo sin parar
var ai_pad: Node3D = null        # plataforma a la que esta saltando
var ai_gate: Node3D = null       # trampa que viene y si la va a mirar
var ai_careful := true
var ai_wait := 0.0
var ai_falls := 0
var ai_falls_sec := -1
var _step_t := 0.0               # ritmo de los sonidos de aleteo / trepar
var cp_index := 0
var celebrate_t := 0.0
var falls := 0

# IA
var ai_lane := 0.0
var ai_skill := 1.0      # multiplica la velocidad (0.85 - 1.0)
var ai_smart := 0.7      # probabilidad de elegir el animal correcto para cada tramo
var ai_section := -1
var ai_pending := ""
var ai_switch_t := -1.0
var ai_stuck_t := 0.0
var ai_last_d := 0.0
var ai_fly_hold := 0.0
var ai_push_t := 4.0

@onready var model: Node3D = $Model
@onready var label: Label3D = $Name

static var _puff_mat: StandardMaterial3D


func _ready() -> void:
	label.text = racer_name
	label.modulate = color.lightened(0.25)
	if is_player:
		label.text = "TÚ"
		label.font_size = 72
		label.no_depth_test = true
	set_animal("nino", true)


func set_animal(a: String, force := false) -> bool:
	if a == animal or finished:
		return false
	if change_cd > 0.0 and not force:
		return false
	animal = a
	stats = Animals.DATA[a]
	model.build(a, color, Kids.DATA[kid_id])
	air_jumps_left = 0
	run_t = 0.0
	if force:
		change_cd = 0.0
	else:
		change_cd = CHANGE_COOLDOWN
		Sfx.from(self, Sfx.ANIMAL[a])
		_puff()
		model.scale = Vector3.ONE * 0.3
		var tw := create_tween()
		tw.tween_property(model, "scale", Vector3.ONE * 1.2, 0.12)
		tw.tween_property(model, "scale", Vector3.ONE, 0.1)
	animal_changed.emit(self)
	return true


func track_dir(right: float, ahead: float) -> Vector3:
	return level.basis_at(dist) * Vector3(right, 0.0, -ahead)


## Empuja al corredor mas cercano que este delante. Devuelve true si le dio a alguien.
func push() -> bool:
	if push_cd > 0.0 or stun > 0.0 or finished or not can_move:
		return false
	push_cd = PUSH_COOLDOWN
	push_t = 0.28
	var best := _push_target()
	if best == null:
		Sfx.from(self, "swing", -4.0)
		return false
	var to: Vector3 = best.global_position - global_position
	to.y = 0.0
	var side := signf(best.lat - lat) if absf(best.lat - lat) > 0.1 else (1.0 if randf() < 0.5 else -1.0)
	best.knock(to.normalized() * 4.0 + track_dir(side * 5.0, 0.0) + Vector3.UP * 4.5, 0.9)
	Sfx.from(self, "push")
	if "autotest" in Game.test_args:
		print("EMPUJON %s -> %s d=%.1f" % [racer_name, best.racer_name, dist])
	return true


func _push_target() -> Node3D:
	var look := Vector3(-sin(facing), 0.0, -cos(facing))
	var best: Node3D = null
	var best_l := PUSH_RANGE
	for o in get_tree().get_nodes_in_group("racers"):
		if o == self or o.finished or o.knock_immune > 0.0:
			continue
		var to: Vector3 = o.global_position - global_position
		if absf(to.y) > 1.4:
			continue
		to.y = 0.0
		if to.length() < best_l and (to.length() < 0.5 or to.normalized().dot(look) > 0.2):
			best_l = to.length()
			best = o
	return best


## stun_time < 0: aturdimiento normal de los obstaculos.
func knock(impulse: Vector3, stun_time := -1.0) -> void:
	if knock_immune > 0.0 or finished:
		return
	var k: float = stats["knock"] * lerpf(1.0, 0.35, low_k)      # agachado aguanta los golpes
	velocity.x = impulse.x * k
	velocity.z = impulse.z * k
	velocity.y = maxf(velocity.y, impulse.y * k)
	run_t = 0.0
	stun = 0.15 + 0.4 * k if stun_time < 0.0 else stun_time * k
	knock_immune = 0.5 if stun_time < 0.0 else 1.6      # tras un empujon, un respiro
	if stun_time < 0.0:
		Sfx.from(self, "hit")


## Trampolin (scripts/world/trampoline.gd).
func bounce(power: float) -> void:
	velocity.y = power
	coyote = 0.0
	jump_buffer = 0.0
	ai_pad = null
	Sfx.from(self, "bounce", -2.0)


func finish(t: float, pl: int) -> void:
	finished = true
	finish_time = t
	place = pl
	label.text = "%dº %s" % [pl, "TÚ" if is_player else racer_name]


func respawn() -> void:
	falls += 1
	if "autotest" in Game.test_args:
		print("CAIDA %s %s d=%.1f x=%.1f lane=%.1f" % [racer_name, animal, dist, lat, ai_lane])
	Sfx.from(self, "fall")
	place_at(checkpoint_d, randf_range(-3.0, 3.0), 1.2)
	velocity = Vector3.ZERO
	stun = 0.5
	knock_immune = 2.0
	ai_last_d = dist
	ai_stuck_t = 0.0
	ai_pad = null
	if ai and level.index >= 3:        # etapas 4 a 10: tras 3 caidas en un tramo usa el animal recomendado
		var sec: int = level.section_at(dist)
		ai_falls = ai_falls + 1 if sec == ai_falls_sec else 1
		ai_falls_sec = sec
		if ai_falls >= 3:
			ai_pending = level.sections[sec]["best"]
			ai_switch_t = 0.1
	_puff()


func place_at(d: float, x: float, above := 0.1) -> void:
	global_position = level.world(d, x, level.floor_y(d) + above)
	dist = d
	lat = x
	facing = level.yaw(d)


func _physics_process(dt: float) -> void:
	push_cd = maxf(push_cd - dt, 0.0)
	push_t = maxf(push_t - dt, 0.0)
	change_cd = maxf(change_cd - dt, 0.0)
	stun = maxf(stun - dt, 0.0)
	knock_immune = maxf(knock_immune - dt, 0.0)

	var move := Vector2.ZERO
	var jump_pressed := false
	var jump_held := false
	if can_move and not finished:
		if ai:
			var r: Array = _ai_think(dt)
			move = r[0]
			jump_pressed = r[1]
			jump_held = r[2]
		else:
			move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			jump_pressed = Input.is_action_just_pressed("jump")
			jump_held = Input.is_action_pressed("jump")
			if Input.is_action_just_pressed("push"):
				push()
			corre = Input.is_action_pressed("run")
			agacha = Input.is_action_pressed("crouch")

	var dir := track_dir(move.x, -move.y)      # adelante = seguir la pista, tambien en las curvas
	if dir.length() > 1.0:
		dir = dir.normalized()
	var on_floor := is_on_floor()
	var spd: float = stats["speed"]
	if not on_floor:
		spd = stats["air_speed"]
	if stats.has("sprint"):        # leopardo: acelera entre 0,5 y 2,5 s de carrera
		run_t = run_t + dt if Vector2(velocity.x, velocity.z).length() > 5.0 and stun <= 0.0 else 0.0
		spd = lerpf(spd, stats["sprint"], clampf((run_t - 0.5) / 2.0, 0.0, 1.0))
	var grip := 45.0
	var drift := Vector3.ZERO
	var zone: Dictionary = level.zone_at(dist) if on_floor else {}
	var swim: bool = stats.has("swim") and on_floor and (level.slope(dist) < -0.05 or (not zone.is_empty() and zone["kind"] != "belt"))
	if not zone.is_empty():
		var pull := 0.4 if swim else 1.0
		drift = track_dir(float(zone["vx"]) * pull, float(zone["vd"]) * (pull if float(zone["vd"]) < 0.0 else 1.0))
		if zone["kind"] == "ice" and not swim:
			grip = 9.0
		elif zone["kind"] == "water" and not swim:
			spd *= 0.85
	if swim:
		spd = stats["swim"]
	corre = corre and not agacha and not tired and dir.length() > 0.3 and can_move and not finished
	breath = clampf(breath + (-dt / RUN_TIME if corre else dt / RUN_REST), 0.0, 1.0)
	tired = breath <= 0.0 or (tired and breath < 0.25)
	low_k = move_toward(low_k, 1.0 if agacha and on_floor and not finished else 0.0, dt * 6.0)
	if corre:
		spd *= RUN
	spd *= lerpf(1.0, 0.55, low_k)
	var control := 0.12 if stun > 0.0 else 1.0
	var accel := (grip if on_floor else 16.0) * control
	velocity.x = move_toward(velocity.x, dir.x * spd, accel * dt)
	velocity.z = move_toward(velocity.z, dir.z * spd, accel * dt)

	if on_floor:
		if air_t > 0.45:
			Sfx.from(self, "land", -5.0)
		air_t = 0.0
		if stun <= 0.0:
			velocity.y = minf(velocity.y, 0.0)      # no despegar al terminar una rampa
		coyote = 0.12
		air_jumps_left = stats["air_jumps"]
		stamina = minf(stamina + dt * 1.5, FLY_TIME)
	else:
		air_t += dt
		coyote -= dt
	velocity.y -= GRAVITY * dt

	if jump_pressed:
		jump_buffer = 0.15
	jump_buffer -= dt
	var jumped := false
	if jump_buffer > 0.0 and stun <= 0.0:
		if coyote > 0.0:
			velocity.y = stats["jump"]
			jumped = true
			Sfx.from(self, "jump", -4.0)
		elif air_jumps_left > 0:
			velocity.y = float(stats["jump"]) * 0.92
			air_jumps_left -= 1
			jumped = true
			_puff(4)
			Sfx.from(self, "double_jump", -3.0)
		if jumped:
			jump_buffer = 0.0
			coyote = 0.0

	_step_t -= dt
	flying = false
	if stats["fly"] and not on_floor and jump_held and not jumped:
		flying = true
		if stamina > 0.0:
			velocity.y = move_toward(velocity.y, 5.5, 40.0 * dt)
			stamina -= dt
			_step_sound("flap", 0.3)
		else:
			velocity.y = maxf(velocity.y, -2.2)      # planea

	if stats.has("glide") and not on_floor and jump_held and not jumped and velocity.y < 0.0:
		flying = true
		velocity.y = maxf(velocity.y, -1.3)          # planea sin gastar energia
		_step_sound("flap", 0.7)

	if stats["climb"] and dir.length() > 0.3 and is_on_wall():
		if get_wall_normal().dot(dir) < -0.4:
			velocity.y = maxf(velocity.y, 6.5)       # trepa
			_step_sound("climb", 0.22)

	velocity.y = maxf(velocity.y, -35.0)
	if finished:
		_celebrate(dt)
	velocity += drift            # corriente o cinta: arrastra sin cambiar el impulso propio
	move_and_slide()
	velocity -= drift
	_track_position()

	var hv := Vector2(velocity.x, velocity.z)
	if hv.length() > 0.4 and stun <= 0.0:
		facing = lerp_angle(facing, atan2(-velocity.x, -velocity.z), minf(1.0, 12.0 * dt))
	model.rotation.y = facing
	model.slide = 1.0 if swim and hv.length() > 5.0 else 0.0
	model.animate(hv.length(), is_on_floor(), velocity.y, dt, flying)
	var lunge := sin(push_t / 0.28 * PI) * 0.45 if push_t > 0.0 else 0.0
	model.position = Vector3(-sin(facing), 0.0, -cos(facing)) * lunge
	model.scale.y = 1.0 - 0.34 * low_k
	if push_t > 0.0:
		model.pose_push()
	_update_checkpoint()
	if global_position.y < level.floor_y(dist) - 14.0:
		respawn()


func _step_sound(sound: String, every: float) -> void:
	if _step_t <= 0.0:
		_step_t = every
		Sfx.from(self, sound, -6.0)


func _track_position() -> void:
	var t: Vector2 = level.track_of(global_position, dist)
	if level.circle and t.y < -10.0:       # sin atajos por el centro del circulo
		global_position = level.world(t.x, -10.0, global_position.y)
		t.y = -10.0
	dist = t.x
	lat = t.y


func _celebrate(dt: float) -> void:
	celebrate_t -= dt
	if is_on_floor() and celebrate_t <= 0.0:
		velocity.y = 6.0
		celebrate_t = randf_range(0.6, 1.2)


func _update_checkpoint() -> void:
	if not is_on_floor():
		return
	var idx: int = level.section_at(dist)
	if idx > cp_index:
		cp_index = idx
		checkpoint_d = float(level.sections[idx]["from"]) + 2.0


func _puff(n := 10) -> void:
	if _puff_mat == null:
		_puff_mat = StandardMaterial3D.new()
		_puff_mat.albedo_color = Color(1, 1, 1)
		_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var parent := get_parent()
	for i in n:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.22
		s.height = 0.44
		s.radial_segments = 8
		s.rings = 4
		m.mesh = s
		m.material_override = _puff_mat
		parent.add_child(m)
		m.global_position = global_position + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.3), randf_range(-0.6, 0.6))
		m.scale = Vector3.ONE * 0.4
		var tw := m.create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * randf_range(1.2, 1.8), 0.15)
		tw.tween_property(m, "scale", Vector3.ZERO, 0.25)
		tw.tween_callback(m.queue_free)


# ---------------------------------------------------------------- IA
func _ai_think(dt: float) -> Array:
	var pos := global_position
	var d := dist

	# 1) elegir el animal del tramo que viene
	var ahead: int = level.section_at(d + 8.0)
	if ahead != ai_section:
		ai_section = ahead
		var sec: Dictionary = level.sections[ahead]
		if randf() < ai_smart:
			ai_pending = sec["best"] if randf() < 0.75 else sec["alt"]
		else:
			ai_pending = Animals.ORDER[randi() % Animals.ORDER.size()]
		ai_switch_t = randf_range(0.1, 1.3)
	if ai_switch_t >= 0.0:
		ai_switch_t -= dt
		if ai_switch_t < 0.0 and ai_pending != animal and not set_animal(ai_pending):
			ai_switch_t = 0.2

	# 2) carril segun el tramo
	var lane := ai_lane
	var cur_id: String = level.sections[level.section_at(d)]["id"]
	if cur_id == "sweepers" and absf(lane) < 1.5:
		lane = 2.5 if lane >= 0.0 else -2.5
	if cur_id == "wall" and d < level.wall_d + 1.0 and not stats["climb"] and not stats["fly"]:
		lane = Level.STEP_X * (1.0 if lat >= 0.0 else -1.0)
	if cur_id == "pushers":
		lane = clampf(ai_lane * 0.2, -1.0, 1.0)     # por el centro: un empujon no alcanza a sacarlo de la pista
	if level.void_at(d, 8.0).has("lanes"):
		var best_l := 0.0
		for l in Level.PAD_LANES:
			if absf(float(l) - ai_lane) < absf(best_l - ai_lane):
				best_l = l
		lane = best_l
	var pads: bool = level.index >= 3 and level.void_at(d, 8.0).has("lanes")      # plataformas de las etapas 4 a 10
	var leap := false
	if pads:
		var vo: Dictionary = level.void_at(d, 8.0)
		leap = _range() > float(vo["to"]) - float(vo["from"]) + 1.0      # hueco que cruza de un solo salto
		if leap:
			lane = ai_lane
		elif stats["fly"]:
			var near := _find_pad(d, 0.0)
			if near != null:
				lane = near.track_x(0.4)
	var hold := false
	var gate := _next_gate(d)
	if gate != null and ai_careful:
		var gap := float(gate.track_d) - d
		var eta := gap / maxf(4.0, Vector2(velocity.x, velocity.z).length())
		var free := INF
		for k in 7:                     # carril libre mas cercano
			var x := -4.5 + k * 1.5
			if not gate.blocked(x, eta) and absf(x - lat) < absf(free - lat) and absf(x - lat) < eta * 7.0 + 1.0:
				free = x
		if free != INF:
			lane = free
		elif gap < 3.2 and gap > 1.2 and ai_wait < 4.0:
			hold = true
	ai_wait = ai_wait + dt if hold else maxf(ai_wait - dt * 0.5, 0.0)
	var mv := Vector2(lane - lat, -6.0).normalized() * ai_skill
	if gate != null and ai_careful and lane != ai_lane and float(gate.track_d) - d < 5.0:
		mv = Vector2(clampf((lane - lat) * 0.6, -1.0, 1.0), -0.8).normalized() * ai_skill
	if hold:
		mv = Vector2(clampf((lane - lat) * 0.3, -0.5, 0.5), 0.0)
	var cur_zone: Dictionary = level.zone_at(d)
	if not cur_zone.is_empty() and float(cur_zone["vx"]) != 0.0:      # corriente o cinta de lado: compensarla y no ir por el borde
		var push_x := -float(cur_zone["vx"]) / float(stats["speed"])
		mv = Vector2(clampf((clampf(lane, -3.0, 3.0) - lat) * 0.3 + push_x, -0.8, 0.8), -0.75).normalized() * ai_skill
	var void_near: Dictionary = level.void_at(d, 3.0)
	var over_void := not void_near.is_empty()
	if void_near.has("lanes") and not stats["fly"] and not pads:
		# sobre las plataformas: ir a una velocidad que haga caer el salto (~5 m) encima del siguiente bloque
		var air_time := 2.0 * float(stats["jump"]) / GRAVITY
		mv *= minf(1.0, (5.0 / air_time) / float(stats["speed"]))
	var fwd := track_dir(mv.x, -mv.y).normalized()
	var rise: Vector3 = Vector3.UP * level.slope(d)      # en las rampas los sensores siguen la pendiente

	# 3) sensores
	var spd := Vector2(velocity.x, velocity.z).length()
	var look := clampf(spd * 0.3, 1.2, 3.6)
	var low_hit := _ray(pos + Vector3(0, 0.55, 0), pos + Vector3(0, 0.55, 0) + (fwd + rise) * look, true)
	var high_hit := _ray(pos + Vector3(0, 1.7, 0), pos + Vector3(0, 1.7, 0) + (fwd + rise) * 1.6, false)
	var edge := 0.7 if over_void else 1.5
	var ground_ahead := _ray(pos + fwd * edge + Vector3.UP * 0.5, pos + fwd * edge + Vector3.DOWN * 2.0, false)
	var ground_below := _ray(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 4.0, false)
	var ground_far := _ray(pos + fwd * 4.5 + Vector3.UP * 0.5, pos + fwd * 4.5 + Vector3.DOWN * 6.0, false)

	var jp := false
	var jh := false
	if is_on_floor():
		if (low_hit and not hold) or not ground_ahead or (high_hit and stats["fly"]):
			jp = true
	elif air_jumps_left > 0 and velocity.y < 0.0 and pos.y < level.floor_y(d) - 0.6 and not ground_below:   # salto de rescate
		jp = true
	if stats["fly"]:
		if low_hit or high_hit:
			ai_fly_hold = 0.6       # sigue subiendo un rato despues de ver el obstaculo (muro)
		ai_fly_hold -= dt
		jh = ai_fly_hold > 0.0 or (not ground_far) or (not is_on_floor() and not ground_below)

	if stats.has("glide") and over_void and not is_on_floor() and velocity.y < 0.0:
		jh = leap or not ground_below
	if pads and not leap and not stats["fly"]:
		var r := _pad_jump(d, mv, jp, ground_ahead, dt)
		mv = r[0]
		jp = r[1]

	# trampolin antes de un hueco: pisarlo, no saltarlo por encima
	if jp and is_on_floor() and not low_hit and level.tramp_ahead(d):
		jp = false

	# 4) empujar de vez en cuando a quien tenga delante (nunca junto a un vacio)
	ai_push_t -= dt
	if ai_push_t <= 0.0 and not over_void and is_on_floor() and _push_target() != null:
		push()
		ai_push_t = randf_range(3.5, 8.0)

	# 5) atascado: salta y cambia de carril
	ai_stuck_t += dt
	if d > ai_last_d + 0.8:
		ai_last_d = d
		ai_stuck_t = 0.0
	elif ai_stuck_t > 1.2:
		jp = true
		ai_lane = clampf(ai_lane + (2.5 if randf() < 0.5 else -2.5), -5.0, 5.0)
		ai_stuck_t = 0.0
		if cur_id == "wall" and d < level.wall_d + 1.0:      # al pie del muro sin poder subir
			set_animal("mono")
	return [mv, jp, jh]


## Alcance aproximado de un salto en llano (con margen por la habilidad del rival).
func _range() -> float:
	var r := float(stats["air_speed"]) * 2.0 * float(stats["jump"]) / GRAVITY * ai_skill
	return r + 11.0 if stats.has("glide") else r


## Proxima trampa por tiempo (grupo "traps"). Al ver una nueva decide si la mira o se lanza sin pensar.
func _next_gate(d: float) -> Node3D:
	if level.index < 3:
		return null
	var best: Node3D = null
	for g in get_tree().get_nodes_in_group("traps"):
		var gap := float(g.track_d) - d
		if gap > -0.6 and gap < 9.0 and (best == null or g.track_d < best.track_d):
			best = g
	if best != ai_gate:
		ai_gate = best
		ai_careful = randf() < 0.55 + 0.45 * ai_smart
	return best


## Mejor plataforma de la fila siguiente; null si ninguna sirve todavia.
func _find_pad(d: float, eta: float) -> Node3D:
	var best: Node3D = null
	var best_c := INF
	for p in get_tree().get_nodes_in_group("trick_pads"):
		var gap: float = float(p.track_d) - d
		if gap < 2.3 or gap > 9.0 or not p.ready_at(eta):
			continue
		var side := absf(p.track_x(eta) - lat)
		if Vector2(gap, side).length() > maxf(_range(), 5.6) + 0.6:
			continue
		var c := gap + side * 0.7
		if c < best_c:
			best_c = c
			best = p
	return best


## Saltar de plataforma en plataforma: en el suelo busca la siguiente y espera si no esta lista; en el aire apunta a su centro.
func _pad_jump(d: float, mv: Vector2, jp: bool, ground_ahead: bool, _dt: float) -> Array:
	var floor_y: float = level.floor_y(d)
	if is_on_floor():
		ai_pad = null
		var vo: Dictionary = level.void_at(d, 8.0)
		if float(vo["to"]) - d < 4.6:          # ya viene el suelo firme
			return [mv, jp]
		var next := _find_pad(d, 0.7)
		if next == null:
			return [Vector2(mv.x * 0.2, mv.y) if ground_ahead else Vector2.ZERO, false]
		var x: float = next.track_x(0.6)
		var spd := minf(1.0, 7.5 / float(stats["speed"]))
		if not ground_ahead:
			ai_pad = next
			return [Vector2(x - lat, -(float(next.track_d) - d)).normalized() * spd, true]
		return [Vector2(clampf(x - lat, -3.0, 3.0) * 0.6, -4.0).normalized() * spd, false]
	if ai_pad == null or not is_instance_valid(ai_pad):
		return [mv, jp]
	var h := maxf(0.0, global_position.y - floor_y)
	var rem := maxf(0.12, (velocity.y + sqrt(maxf(0.0, velocity.y * velocity.y + 2.0 * GRAVITY * h))) / GRAVITY)
	var want := Vector2(ai_pad.track_x(rem) - lat, -(float(ai_pad.track_d) - d)) / rem / float(stats["air_speed"])
	return [want.limit_length(1.0), jp and velocity.y < -3.0]


func _ray(from: Vector3, to: Vector3, areas: bool) -> bool:
	var mask := MASK_WORLD | MASK_HAZARD if areas else MASK_WORLD
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	q.collide_with_areas = areas
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
