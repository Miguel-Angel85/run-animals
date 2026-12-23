extends AnimatableBody3D
## Plataforma que sube y baja (etapa 2). Lleva encima a los corredores.

var amp := 0.3
var phase := 0.0
var base_y := 0.0
var t := 0.0


func _ready() -> void:
	sync_to_physics = false
	base_y = position.y


func _physics_process(dt: float) -> void:
	t += dt
	position.y = base_y + sin(t * 1.6 + phase) * amp
