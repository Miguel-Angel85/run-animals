extends RefCounted
## Datos de la carrera 1. La pista avanza hacia -Z; "d" = distancia recorrida = -z.

const FINISH_D := 410.0
const TRACK_W := 14.0
const VOID_FROM := 205.0     # sin suelo entre VOID_FROM y VOID_TO (plataformas flotantes)
const VOID_TO := 262.0
const WALL_D := 185.0        # cara frontal del muro
const PAD_LANES := [-4.5, 0.0, 4.5]
const STEP_X := 5.75         # escaleras a los lados del muro

# best = animal recomendado (la IA lo elige casi siempre; el HUD lo marca con "!")
const SECTIONS := [
	{"id": "start", "from": 0.0, "name": "SALIDA", "best": "perro", "alt": "perro",
		"hint": "Elige un animal: teclas 1-5 o toca abajo"},
	{"id": "hurdles", "from": 22.0, "name": "VALLAS", "best": "perro", "alt": "gato",
		"hint": "Salta las vallas. El PERRO es el mas rapido"},
	{"id": "sweepers", "from": 92.0, "name": "BARRAS GIRATORIAS", "best": "gato", "alt": "mono",
		"hint": "Salta las barras. El GATO tiene doble salto"},
	{"id": "wall", "from": 170.0, "name": "EL MURO", "best": "mono", "alt": "pajaro",
		"hint": "El MONO trepa el muro. Sin mono: escaleras a los lados"},
	{"id": "platforms", "from": 196.0, "name": "PLATAFORMAS", "best": "pajaro", "alt": "gato",
		"hint": "Cuidado con el vacio! El PAJARO vuela (mantener SALTO)"},
	{"id": "pushers", "from": 268.0, "name": "EMPUJADORES", "best": "gato", "alt": "perro",
		"hint": "Esquiva los bloques. Al GATO casi no lo mueven"},
	{"id": "sprint", "from": 348.0, "name": "SPRINT FINAL", "best": "perro", "alt": "perro",
		"hint": "Corre a la META! El PERRO vuela por el suelo"},
]

static func section_at(d: float) -> int:
	for i in range(SECTIONS.size() - 1, -1, -1):
		if d >= float(SECTIONS[i]["from"]):
			return i
	return 0
