extends AnimatableBody3D
## Plataforma sobre el vacio de las etapas 4 a 10.
##   static   quieta        bob  sube y baja        crumble  tiembla y cae al pisarla; vuelve a los 3 s
##   raft     balsa que va y viene de lado          blink  aparece y desaparece (parpadea antes de irse)

const ON := 3.4              # blink: segundos visible / escondida
const OFF := 1.6

var kind := "static"
var phase := 0.0
var track_d := 0.0
var half_len := 1.75
var base := Vector3.ZERO
var t := 0.0
var touched := -1.0          # crumble: segundos desde que lo pisaron
var shape: CollisionShape3D
var feet: Area3D
var visual: Node3D


func _ready() -> void:
	sync_to_physics = false
	base = position
	add_to_group("trick_pads")
	if kind == "crumble":
		feet = Area3D.new()
		feet.collision_layer = 0
		feet.collision_mask = 2
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.2, 0.5, half_len * 2.0 - 0.2)
		cs.shape = sh
		cs.position.y = 0.2
		feet.add_child(cs)
		add_child(feet)


func _raft_x(tt: float) -> float:
	return base.x + sin(tt * 0.9 + phase) * 1.9


## Lateral de la plataforma dentro de "eta" segundos.
func track_x(eta := 0.0) -> float:
	return _raft_x(t + eta) if kind == "raft" else base.x


## ¿Se puede aterrizar aqui dentro de "eta" segundos y alcanzar a cruzarla?
func ready_at(eta: float) -> bool:
	if kind == "crumble":
		return touched < 0.0
	if kind == "blink":
		var c := fposmod(t + eta + phase, ON + OFF)
		return c < ON - 0.9 and fposmod(t + phase, ON + OFF) <= c + 0.01
	return true


func _physics_process(dt: float) -> void:
	t += dt
	match kind:
		"bob":
			position.y = base.y + sin(t * 1.6 + phase) * 0.3
		"raft":
			position.x = _raft_x(t)
			position.y = base.y + sin(t * 2.0 + phase) * 0.08
		"crumble":
			if touched < 0.0:
				for b in feet.get_overlapping_bodies():
					if b.has_method("knock") and b.is_on_floor():
						touched = 0.0
						Sfx.from(b, "crack", -6.0)
						break
			else:
				touched += dt
				if touched < 0.9:
					visual.position.x = sin(t * 60.0) * 0.06
				elif touched < 3.0:
					position.y = base.y - pow(touched - 0.9, 2.0) * 9.0
					shape.disabled = touched > 1.1
				elif touched < 3.9:
					position.y = base.y
					visual.position.x = 0.0
					visual.scale = Vector3.ONE * clampf((touched - 3.0) / 0.9, 0.05, 1.0)
				else:
					touched = -1.0
					shape.disabled = false
					visual.scale = Vector3.ONE
		"blink":
			var c := fposmod(t + phase, ON + OFF)
			var on := c < ON
			shape.disabled = not on
			visual.visible = on and (c < ON - 0.9 or fmod(c, 0.2) < 0.13)
