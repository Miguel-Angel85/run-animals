# Run Animals ("Juegos Tomas")

Juego de carreras 3D estilo show de obstáculos, hecho en **Godot 4.3** (renderer GL Compatibility), exportado a **Web sin threads**.
Un niño corre contra 4 rivales (IA) y en cualquier momento puede **transformarse en un animal** y adquirir su velocidad y habilidad:
niño (equilibrado), perro (rápido), gato (doble salto, casi no lo empujan), mono (trepa muros, salta alto), pájaro (vuela),
ciervo (salto muy largo), leopardo (acelera al correr), pingüino (rápido en hielo, agua y bajadas), búho (planea, ve de noche).
Versión actual: **v0.5.0 (10 etapas, 9 animales; sonidos, empujones y capas de seguridad)**.

## Reglas de trabajo (siempre)
- Responde en **español**.
- Haz **solo** los cambios que se piden; no modifiques nada más.
- Mantén la estructura de carpetas (ver "Estructura").
- **Valida antes de dar un cambio por terminado** (ver "Validación").
- Antes de un cambio grande, propón un plan corto y espera mi OK. Haz un commit de git antes de cada cambio grande.
- Nunca me pidas pegar contraseñas ni tokens en el chat.
- Al terminar un pedido: explica en 3 a 6 líneas qué cambió, qué probaste y qué limitaciones quedan. Aumenta la versión (`config/version` en `project.godot`) y actualiza `LEEME.md` y `proyecto-godot/README.md`.

## Entorno (Windows 11, PowerShell)
```
minijuegos/
├── portal/                  página inicial "Juegos Tomas" (repositorio propio)
└── juegos-web/
    ├── globo/               juego anterior (repositorio propio)
    └── run-animals/         ESTE repositorio
        ├── CLAUDE.md
        ├── LEEME.md         novedades por versión
        ├── LICENSE.txt      derechos de autor (Juegos Tomas); LICENCIAS_TERCEROS.txt lo genera export_web.py
        ├── juego-web/       build web (se genera; NO se edita a mano)
        └── proyecto-godot/  proyecto de Godot (ver su README.md)
```
- **Godot 4.3 estable**. Para consola usa `Godot_v4.3-stable_win64_console.exe` (en este equipo: `C:\Users\56982\Downloads\`). Plantillas de exportación 4.3 instaladas.
- Python 3.10+ (`py`).

```powershell
$env:GODOT = "C:\Users\56982\Downloads\Godot_v4.3-stable_win64_console.exe"
```

## Comandos habituales (desde la raíz del repositorio)
```powershell
# Importar / revisar errores de script
& $env:GODOT --headless --path proyecto-godot --import

# Carrera automática sin ventana: los 5 corredores con IA; imprime posiciones cada 5 s, las caídas y el resultado
& $env:GODOT --headless --path proyecto-godot --fixed-fps 60 -- autotest etapa=1   # etapa=1 a 10 (desde=212: metro de salida)

# Exportar a juego-web\ (nombres con hash, wasm partido en 2, _headers)
py proyecto-godot\tools\export_web.py $env:GODOT

# Servir en local: http://localhost:8060  (celular en la misma wifi: --bind 0.0.0.0 y http://IP-DE-TU-PC:8060)
cd juego-web; py -m http.server 8060 --bind 127.0.0.1
```
Los "ERROR: Parameter "m" is null (mesh_get_surface_count)" del modo `--headless` son del renderizador vacío: inofensivos.

## Validación antes de dar por terminado un cambio
1. `--import` sin errores de script.
2. `-- autotest` sin "SCRIPT ERROR" y con la carrera terminada.
3. Exportar con `export_web.py` (debe terminar en `OK`; ningún archivo > 25 MiB).
4. Abrir el build web: portada, tocar, elegir animal, correr unos segundos, consola sin errores. Probar también tamaño celular vertical y horizontal.

## Estructura de `proyecto-godot/`
- `scenes/` y `scripts/` con las mismas carpetas (`actors`, `ui`, `world`). Escena principal: `scenes/ui/title.tscn`; carrera: `scenes/main.tscn`.
- Todo el arte 3D es **procedural** (cajas, esferas, cápsulas) por ahora: no hay sprites ni modelos importados. `assets/audio/` trae los sonidos (generados con `tools/build_audio.py`).
- `tools/` (lleva `.gdignore`): `export_web.py`, `preview_kids.gd` (foto de los 5 niños para revisar su diseño; requiere ventana, no `--headless`).
- Diseño de los niños en `scripts/actors/kids.gd` (el jugador es `PLAYER = "gafas"`).

## Diseño (resumen)
- Coordenadas de pista: `d` = metros recorridos, `x` = lateral; `level.world()` / `level.track_of()` convierten. Datos de las 10 etapas en `scripts/world/level_data.gd`. No usar `-z` como distancia (la etapa 3 es un círculo).
- Tramos de la etapa 1: salida, vallas, barras giratorias, muro (escaleras a los lados; el mono trepa), plataformas sobre el vacío, empujadores, sprint final.
- Animales: tabla en `scripts/actors/animals.gd` (velocidad, salto, saltos extra, trepar, volar, empujón). Cambiar de animal tiene 1,5 s de espera.
- Capas de física: 1 = mundo sólido, 2 = corredores, 3 = obstáculos que empujan (Area3D que llaman `knock()`).
- Trampas de las etapas 4 a 10: por tiempo en `trap.gd` y `doors.gd` (grupo "traps", la IA pregunta `blocked(x, segundos)`), plataformas en `trick_pad.gd`, suelos especiales en `level.zones` (ice / water / belt).
- Caer 14 m por debajo de la pista te devuelve al inicio del tramo (checkpoint).
- Controles: WASD/flechas mover, Shift correr (gasta aliento), C agacharse, Z mirar lejos, Espacio saltar (pájaro: mantener para volar), 1-9 elegir animal, Q/E anterior/siguiente, F empujar, M sonido, Enter etapa siguiente, R repetir. Celular: joystick (mitad izquierda), botones SALTO/VOLAR y EMPUJAR, y tocar los animales abajo.
- Pausa: `scripts/ui/pausa.gd` (autoload `Pausa`), botón o tecla P. Es el mismo archivo en todos los juegos; aquí solo cambian `ESTADOS` (cuándo se puede pausar) y `_lugar()` (dónde va el botón).
- El HUD se dibuja en `_draw` (`scripts/ui/hud.gd`) y escala con `u = lado menor / 720` (stretch `canvas_items` + aspect `expand`).

## Trampas conocidas
- Seguridad: la página prohíbe `eval` (usa `JavaScriptBridge.get_interface`) y cada archivo lleva huella: no edites `juego-web/`, vuelve a exportar.
- Etapas: el tramo que sigue a un muro debe empezar a más de 8 m de él (si no, la IA cambia de animal al pie del muro). El portal acepta como máximo 100 tramos en total (hoy 84).
- GDScript: con valores Variant usa tipos explícitos (`var x: float = ...`), no `:=`.
- `emulate_mouse_from_touch` está desactivado: los toques se manejan como `InputEventScreenTouch` (multitouch: joystick + salto a la vez).
- Si el navegador muestra una versión vieja: Ctrl+F5.
- Controles de celular: `proyecto-godot/scripts/ui/mando.gd` es el mismo archivo en todos los juegos; cada juego elige sus dibujos y acciones en `mando` (HUD) y agrega botones propios con `extras`.
