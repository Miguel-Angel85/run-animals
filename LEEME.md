# Run Animals - MVP carrera 1 (v0.2.1)

    juego-web/       juego ya exportado (Godot 4.3, web)
    proyecto-godot/  proyecto fuente (ver proyecto-godot/README.md)

## Jugar
    cd juego-web
    py -m http.server 8060
Abre http://localhost:8060 (celular, misma wifi: `py -m http.server 8060 --bind 0.0.0.0` y http://IP-DE-TU-PC:8060).
Abrir index.html con doble clic no funciona. Se sube igual que Globo a Cloudflare Pages (carpeta `juego-web`).

## Controles
PC: WASD o flechas mover | Espacio saltar (pájaro: mantener para volar) | 1-5 elegir animal | Q / E animal anterior / siguiente | Enter otra carrera.
Celular (horizontal o vertical): joystick en la mitad izquierda | botón SALTO / VOLAR | tocar un animal abajo.

## Novedades v0.2.1
- El juego avisa al portal "Juegos Tomas" en qué etapa vas, para mostrarla en "Seguir jugando" (`scripts/portal.gd`). El juego en sí no cambia.

## Novedades v0.2 - diseño de los niños
1. Los 5 corredores siguen el diseño de referencia (cabeza grande, ojos azules grandes, ropa de calle):
   - LUCAS: polerón azul con la capucha puesta, jeans oscuros, zapatillas azules.
   - SOFÍA: coleta castaña, polerón naranja con mangas blancas, short de jeans, zapatillas rojas.
   - TÚ: pelo naranja desordenado, lentes grandes, polerón verde limón, pantalón cargo, zapatillas grises.
   - VALE: dos coletas naranjas, chaqueta morada con chaleco acolchado celeste, cargo, botas amarillas.
   - MATEO: gorro rojo, chaqueta acolchada azul con franja morada, jeans, botas amarillas.
2. El color de cada corredor (nombre, punto en la barra de progreso) es el de su ropa; tú eres verde.
3. Las caritas del selector, la portada y los resultados muestran a cada niño con su peinado, lentes o gorro.
4. Herramienta nueva `tools/preview_kids.gd`: saca una foto de los 5 niños de frente y de espaldas.
- Solo cambió el niño: los animales siguen igual (llevan un collar del color del corredor).

## Novedades v0.1 (primera versión)
1. Portada "Juegos Tomas" con la tarjeta RUN ANIMALS.
2. Carrera 3D estilo show de obstáculos con 5 corredores: tú (naranja) y 4 rivales con IA (LUCAS, SOFÍA, MATEO, VALE).
3. Transformación en cualquier momento (1,5 s de espera entre cambios), con nube de humo:
   - NIÑO: equilibrado. - PERRO: el más rápido en el suelo. - GATO: doble salto y casi no lo empujan.
   - MONO: corre en 4 patas, salta alto y trepa muros. - PÁJARO: lento en el suelo, vuela manteniendo SALTO (barra VUELO) y planea.
4. Pista de 410 m: vallas, barras giratorias, muro (el mono trepa por las lianas; los demás usan las escaleras de los lados),
   plataformas sobre el vacío, bloques empujadores y sprint final hasta la META con confeti.
5. Al entrar a cada tramo aparece un cartel con el consejo; el animal recomendado lleva un "!" en el selector.
6. HUD: posición, tiempo, barra de progreso con todos los corredores y tabla de resultados ("OTRA CARRERA").
7. Si caes al vacío vuelves al inicio del tramo.

## Limitaciones conocidas
- Personajes y pista hechos con figuras simples (sin modelos ni sprites todavía) y sin sonido.
- La IA a veces cae en las barras giratorias o los empujadores (como en el show).
- Falta probar en un celular real.
