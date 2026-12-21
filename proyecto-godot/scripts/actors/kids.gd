extends RefCounted
## Diseño de los 5 niños corredores (basado en la imagen de referencia de los niños).
## Lo usan animal_model.gd (modelo 3D) y animal_icons.gd (carita 2D del HUD y la portada).
##   hair_style: hood (capucha puesta), ponytail (coleta), messy (pelo desordenado), pigtails (dos coletas), beanie (gorro)
##   top / sleeve: color del poleron y de las mangas; vest: chaleco encima (alpha 0 = sin chaleco)
##   panel: franja del pecho (chaqueta acolchada); shorts: pantalon corto (se ven las piernas)
##   boots: botas en vez de zapatillas; glasses: lentes grandes; color: color del corredor en HUD y nombre

const PLAYER := "gafas"
const NONE := Color(0, 0, 0, 0)

const DATA := {
	"capucha": {
		"name": "LUCAS", "color": Color(0.15, 0.62, 1.0),
		"hair": Color(0.38, 0.22, 0.12), "hair_style": "hood", "accent": Color(0.13, 0.58, 0.95),
		"top": Color(0.13, 0.58, 0.95), "sleeve": Color(0.13, 0.58, 0.95), "vest": NONE, "panel": NONE,
		"strings": true, "pants": Color(0.2, 0.22, 0.32), "shorts": false, "cargo": false,
		"shoes": Color(0.18, 0.45, 0.95), "boots": false, "glasses": false,
	},
	"coleta": {
		"name": "SOFÍA", "color": Color(1.0, 0.5, 0.15),
		"hair": Color(0.42, 0.25, 0.13), "hair_style": "ponytail", "accent": Color(0.9, 0.2, 0.25),
		"top": Color(1.0, 0.45, 0.12), "sleeve": Color(0.95, 0.94, 0.92), "vest": NONE, "panel": NONE,
		"strings": true, "pants": Color(0.24, 0.32, 0.52), "shorts": true, "cargo": false,
		"shoes": Color(0.9, 0.2, 0.2), "boots": false, "glasses": false,
	},
	"gafas": {
		"name": "TÚ", "color": Color(0.55, 0.9, 0.12),
		"hair": Color(0.95, 0.45, 0.12), "hair_style": "messy", "accent": Color(0.95, 0.45, 0.12),
		"top": Color(0.5, 0.86, 0.1), "sleeve": Color(0.5, 0.86, 0.1), "vest": NONE, "panel": NONE,
		"strings": true, "pants": Color(0.72, 0.6, 0.42), "shorts": false, "cargo": true,
		"shoes": Color(0.58, 0.62, 0.7), "boots": false, "glasses": true,
	},
	"trenzas": {
		"name": "VALE", "color": Color(0.65, 0.35, 0.95),
		"hair": Color(0.93, 0.42, 0.12), "hair_style": "pigtails", "accent": Color(0.25, 0.55, 1.0),
		"top": Color(0.55, 0.25, 0.85), "sleeve": Color(0.55, 0.25, 0.85), "vest": Color(0.2, 0.78, 0.92), "panel": NONE,
		"strings": false, "pants": Color(0.72, 0.6, 0.42), "shorts": false, "cargo": true,
		"shoes": Color(0.96, 0.72, 0.2), "boots": true, "glasses": false,
	},
	"gorro": {
		"name": "MATEO", "color": Color(0.95, 0.22, 0.22),
		"hair": Color(0.38, 0.22, 0.12), "hair_style": "beanie", "accent": Color(0.88, 0.15, 0.15),
		"top": Color(0.2, 0.3, 0.88), "sleeve": Color(0.2, 0.3, 0.88), "vest": NONE, "panel": Color(0.58, 0.28, 0.85),
		"strings": false, "pants": Color(0.15, 0.2, 0.42), "shorts": false, "cargo": false,
		"shoes": Color(0.96, 0.72, 0.2), "boots": true, "glasses": false,
	},
}
