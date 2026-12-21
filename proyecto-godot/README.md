# Run Animals (Godot 4.3, exportable a Web)

## Estructura
```
proyecto-godot/
├── project.godot            1280x720, stretch canvas_items + expand (responsivo), renderer Compatibility
├── export_presets.cfg       preset Web -> ../juego-web/index.html (sin threads)
├── assets/                  (vacío por ahora: el arte es procedural)
├── scenes/
│   ├── main.tscn            carrera 1 (Track + Camera3D + HUD; los corredores se crean en main.gd)
│   ├── actors/racer.tscn    CharacterBody3D + capsula + Model (animal_model.gd) + Label3D con el nombre
│   ├── ui/                  title.tscn (portada), hud.tscn (CanvasLayer + Overlay)
│   └── world/               track.tscn (cielo, sol, pista), sweeper.tscn (barra giratoria), pusher.tscn (empujador)
├── scripts/
│   ├── main.gd              spawn, cuenta regresiva, posiciones, llegada, camara, autotest, teclas (_bind)
│   ├── actors/
│   │   ├── animals.gd       tabla de animales (velocidad, salto, habilidades)
│   │   ├── animal_model.gd  modelos 3D de niño/perro/gato/mono/pájaro con figuras + animacion de carrera
│   │   └── racer.gd         fisica, salto, doble salto, vuelo, trepar, empujones, checkpoints, IA de rivales
│   ├── ui/                  hud.gd (dibujado en _draw + controles tactiles), title.gd, animal_icons.gd (caritas 2D)
│   └── world/               level_data.gd (tramos y constantes), track.gd (construye la pista), sweeper.gd, pusher.gd
└── tools/                   NO entra al juego (.gdignore): export_web.py
```

## Tramos (scripts/world/level_data.gd, d = metros recorridos)
| d | tramo | animal recomendado |
|---|---|---|
| 0 | salida | perro |
| 22 | vallas (5 vallas de 0,8 m) | perro |
| 92 | barras giratorias (3; la segunda con 2 brazos) | gato |
| 170 | muro de 3,2 m a los 185 m (escaleras a los lados) | mono (o pájaro) |
| 196 | plataformas sobre el vacío (205-262 m, bloques de 3 m con huecos de 3 m) | pájaro (o gato) |
| 268 | empujadores (5 bloques que van y vienen) | gato |
| 348 | sprint final, META a 410 m | perro |

## Animales (scripts/actors/animals.gd)
| animal | velocidad | salto | habilidad |
|---|---|---|---|
| niño | 7,5 | 7,6 | equilibrado |
| perro | 11,5 | 7,0 | el más rápido |
| gato | 9,5 | 8,0 | doble salto, empujón x0,55 |
| mono | 8,5 | 9,3 | trepa paredes al empujar contra ellas |
| pájaro | 6,5 (aire 10,5) | 7,2 | mantener SALTO = volar 2,6 s, luego planea |
