extends RefCounted
## Tabla de animales: cada corredor adquiere la velocidad y las habilidades del animal que elige.
##   speed      velocidad en el suelo (m/s)
##   air_speed  velocidad en el aire
##   jump       impulso de salto (gravedad 20 m/s2 -> altura = jump^2 / 40)
##   air_jumps  saltos extra en el aire (gato: doble salto)
##   climb      trepa paredes al empujar contra ellas (mono)
##   fly        mantener SALTO en el aire = volar (gasta energia) y planear (pajaro)
##   knock      multiplicador del empujon de los obstaculos (gato: cae de pie, le afecta menos)
## Opcionales:
##   sprint     velocidad a la que llega tras correr un rato sin chocar ni frenar (leopardo)
##   swim       velocidad en hielo, agua y bajadas; ademas no resbala (pinguino)
##   glide      mantener SALTO en el aire = caer muy lento, sin gastar energia (buho)

const ORDER := ["nino", "perro", "gato", "mono", "pajaro", "ciervo", "leopardo", "pinguino", "buho"]

const DATA := {
	"nino": {
		"name": "NIÑO", "speed": 7.5, "air_speed": 7.5, "jump": 7.6, "air_jumps": 0,
		"climb": false, "fly": false, "knock": 1.0, "color": Color(0.5, 0.8, 0.15),
		"skill": "Equilibrado",
	},
	"perro": {
		"name": "PERRO", "speed": 11.5, "air_speed": 11.5, "jump": 7.0, "air_jumps": 0,
		"climb": false, "fly": false, "knock": 1.0, "color": Color(0.85, 0.55, 0.28),
		"skill": "El mas rapido",
	},
	"gato": {
		"name": "GATO", "speed": 9.5, "air_speed": 9.5, "jump": 8.0, "air_jumps": 1,
		"climb": false, "fly": false, "knock": 0.55, "color": Color(1.0, 0.55, 0.2),
		"skill": "Doble salto",
	},
	"mono": {
		"name": "MONO", "speed": 8.5, "air_speed": 8.5, "jump": 9.3, "air_jumps": 0,
		"climb": true, "fly": false, "knock": 1.0, "color": Color(0.62, 0.4, 0.24),
		"skill": "Trepa muros",
	},
	"pajaro": {
		"name": "PÁJARO", "speed": 6.5, "air_speed": 10.5, "jump": 7.2, "air_jumps": 0,
		"climb": false, "fly": true, "knock": 1.2, "color": Color(0.35, 0.65, 1.0),
		"skill": "Vuela",
	},
	"ciervo": {
		"name": "CIERVO", "speed": 10.0, "air_speed": 12.5, "jump": 8.6, "air_jumps": 0,
		"climb": false, "fly": false, "knock": 1.0, "color": Color(0.78, 0.42, 0.25),
		"skill": "Salto muy largo",
	},
	"leopardo": {
		"name": "LEOPARDO", "speed": 8.5, "air_speed": 8.5, "jump": 7.4, "air_jumps": 0, "sprint": 13.5,
		"climb": false, "fly": false, "knock": 1.0, "color": Color(0.95, 0.72, 0.2),
		"skill": "Acelera al correr",
	},
	"pinguino": {
		"name": "PINGÜINO", "speed": 8.0, "air_speed": 8.5, "jump": 7.4, "air_jumps": 0, "swim": 12.5,
		"climb": false, "fly": false, "knock": 1.0, "color": Color(0.25, 0.35, 0.55),
		"skill": "Rápido en hielo y agua",
	},
	"buho": {
		"name": "BÚHO", "speed": 7.0, "air_speed": 10.0, "jump": 7.4, "air_jumps": 1, "glide": true,
		"climb": false, "fly": false, "knock": 1.1, "color": Color(0.55, 0.42, 0.7),
		"skill": "Planea y ve de noche",
	},
}
