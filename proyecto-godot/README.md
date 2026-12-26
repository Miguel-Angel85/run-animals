# Run Animals (Godot 4.3, exportable a Web)

## Estructura
```
proyecto-godot/
├── project.godot            1280x720, stretch canvas_items + expand (responsivo), renderer Compatibility
├── export_presets.cfg       preset Web -> ../juego-web/index.html (sin threads)
├── assets/audio/            sfx/ y music/ (.wav generados por tools/build_audio.py); el arte 3D es procedural
├── scenes/
│   ├── main.tscn            carrera de la etapa elegida (Track + Camera3D + HUD; los corredores se crean en main.gd)
│   ├── actors/racer.tscn    CharacterBody3D + capsula + Model (animal_model.gd) + Label3D con el nombre
│   ├── ui/                  title.tscn (portada), hud.tscn (CanvasLayer + Overlay)
│   └── world/               track.tscn (cielo, sol, pista), sweeper.tscn (barra giratoria), pusher.tscn (empujador)
├── scripts/
│   ├── game.gd              autoload Game: etapa elegida
│   ├── ui/pausa.gd          autoload Pausa: botón de pausa y tecla P
│   ├── audio/sfx.gd         autoload Sfx: efectos, música y silencio
│   ├── main.gd              spawn, cuenta regresiva, posiciones, llegada, camara, autotest, teclas (_bind)
│   ├── actors/
│   │   ├── animals.gd       tabla de animales (velocidad, salto, habilidades)
│   │   ├── kids.gd          diseño de los 5 niños (peinado, ropa, colores, lentes; PLAYER = "gafas")
│   │   ├── animal_model.gd  modelos 3D de niño (segun kids.gd) y los 8 animales con figuras + animacion
│   │   └── racer.gd         fisica, salto, doble salto, vuelo, trepar, empujones, checkpoints, IA de rivales
│   ├── ui/                  hud.gd (dibujado en _draw + controles tactiles), title.gd, credits.gd (derechos de autor y licencias), animal_icons.gd (caritas 2D)
│   └── world/               level_data.gd (datos y geometría de las 10 etapas), track.gd (construye la pista),
│                            sweeper.gd, pusher.gd, balls.gd (bolas), bob_pad.gd (plataformas que flotan),
│                            trap.gd (péndulos, lava, martillos, fantasmas, rocas), trick_pad.gd (placas que se rompen, balsas,
│                            plataformas fantasma), doors.gd (puertas), waves.gd (olas), flow.gd (flechas), trampoline.gd
└── tools/                   NO entra al juego (.gdignore): export_web.py, build_audio.py (sonidos; requiere numpy),
                             licencias.gd (textos de terceros), web/audio_fallback.js (audio al abrir por http://IP), web/portal.js (envío del avance), preview_kids.gd (foto de los niños:
                             & $env:GODOT --path proyecto-godot -s tools/preview_kids.gd -- C:/ruta/kids.png)
```

## Etapas (scripts/world/level_data.gd)
Todo usa coordenadas de pista: `d` = metros recorridos, `x` = lateral. `world(d, x, y)` y `track_of(pos)` convierten a / desde el mundo,
así la IA, la cámara y el HUD sirven igual en recta, subida o círculo. Cada etapa define `sections`, `profile` (alturas), `floors`, `voids` e `items`.
- Etapa 2 (META a 410 m, sube 56 m): rampa 22, escalones 90, bolas 141, plataformas 217, muro 278, barras 312, cima 349.
- Etapa 3 (radio 45 m, 2 vueltas de 283 m): vallas 30, barras 88, huecos 145, empujadores 195, curva final 248.
- Etapas 4 a 10: cada una es una función de `level_data.gd` (`_hielo`, `_selva`, `_rapidos`, `_volcan`, `_bosque`, `_fabrica`, `_castillo`)
  armada con `_pads`, `_gap`, `_zone`, `_row` y `_close`. `theme` elige el decorado, `sway` hace serpentear la pista y `night` activa la oscuridad.
- Probar una etapa sola: `-- autotest etapa=2 desde=212` (`desde` = metro de salida, opcional).

## Tramos de la etapa 1 (d = metros recorridos)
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
| perro | 11,5 | 7,0 | rápido desde la partida |
| gato | 9,5 | 8,0 | doble salto, empujón x0,55 |
| mono | 8,5 | 9,3 | trepa paredes al empujar contra ellas |
| pájaro | 6,5 (aire 10,5) | 7,2 | mantener SALTO = volar 2,6 s, luego planea |
| ciervo | 10 (aire 12,5) | 8,6 | salto de unos 10 m de largo |
| leopardo | 8,5 → 13,5 | 7,4 | acelera entre 0,5 y 2,5 s de carrera; un golpe lo reinicia |
| pingüino | 8 (hielo, agua y bajadas: 12,5) | 7,4 | no resbala y la corriente lo arrastra menos |
| búho | 7 (aire 10) | 7,4 | doble salto; mantener SALTO = planear sin gastar energía; ilumina la noche |

## Niños (scripts/actors/kids.gd)
| id | nombre | peinado | ropa |
|---|---|---|---|
| capucha | LUCAS | capucha azul puesta | polerón azul, jeans oscuros, zapatillas azules |
| coleta | SOFÍA | coleta castaña | polerón naranja con mangas blancas, short, zapatillas rojas |
| gafas (jugador) | TÚ | pelo naranja desordenado + lentes | polerón verde limón, cargo, zapatillas grises |
| trenzas | VALE | dos coletas naranjas | chaqueta morada + chaleco celeste, cargo, botas amarillas |
| gorro | MATEO | gorro rojo | chaqueta acolchada azul con franja morada, jeans, botas amarillas |

## Seguridad (la arma tools/export_web.py)
- CSP en `index.html`: solo archivos propios; los `<script>` y `<style>` de la página van por huella. Sin `eval`: desde GDScript usar
  `JavaScriptBridge.get_interface(...)`, nunca `JavaScriptBridge.eval`.
- `integrity` en el motor y huella SHA-256 en cada `fetch` (wasm, pck, wav). No editar `juego-web/` a mano: dejaría de cargar.
- `_headers` lista en `PORTAL` los sitios que pueden enmarcar el juego. En el portal, las cabeceras las pone su `firebase.json`.
- Límite: el juego corre en el navegador del jugador, así que un puntaje o avance siempre se puede falsear desde ahí.

## Avance en el portal (scripts/portal.gd)
`Portal.avance(paso, total, texto, completado)` envía la etapa a la página del portal (`postMessage`) cuando el juego corre dentro de `portal/jugar.html`. Fuera del portal no hace nada. Al agregar etapas, hay que avisarlas aquí también.
