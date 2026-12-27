# Run Animals - 10 etapas y 9 animales (v0.5.0)

    juego-web/       juego ya exportado (Godot 4.3, web)
    proyecto-godot/  proyecto fuente (ver proyecto-godot/README.md)

## Jugar
    cd juego-web
    py -m http.server 8060 --bind 127.0.0.1
Abre http://localhost:8060 (celular, misma wifi: `py -m http.server 8060 --bind 0.0.0.0` y http://IP-DE-TU-PC:8060).
Abrir index.html con doble clic no funciona. Se sube igual que Globo a Cloudflare Pages (carpeta `juego-web`).

## Controles
Pausa: botón en la parte de arriba, o tecla P en el PC.
PC: WASD o flechas mover | Shift correr (gasta aliento) | C agacharse | Z mirar lejos | Espacio saltar (pájaro y búho: mantener para volar / planear) | 1-9 elegir animal | Q / E animal anterior / siguiente | F empujar | M sonido.
En los resultados: Enter etapa siguiente | R repetir. En la portada: 1-9, 0 (etapa 10) o clic para elegir la etapa.
Celular, acostado o de pie: palanca a la izquierda (más lejos, corre), CORRER y SEGUIR (corre solo) encima; a la derecha, EMPUJAR, SALTAR, AGACHARSE y APUNTAR. Abajo se tocan los animales; el parlante, arriba a la derecha, silencia.

## Licencia
© 2026 Juegos Tomas. Todos los derechos reservados: ver `LICENSE.txt`. Godot Engine y sus componentes: ver `LICENCIAS_TERCEROS.txt`.

## Novedades v0.5.0 (correr y controles nuevos)
- Correr, agacharse y apuntar (Shift, C y Z), y controles de celular nuevos con dibujos propios: palanca, CORRER y SEGUIR a la izquierda; atacar, saltar, agacharse y apuntar a la derecha. Correr gasta aliento.

## Novedades v0.4.3 (pausa)
- Botón de pausa mientras se juega (en el PC, también la tecla P). Detiene el juego y el sonido hasta tocar CONTINUAR.

## Novedades v0.4.2 (créditos)
- La licencia, los créditos de la portada y `licencias.html` dicen "Juegos Tomas", sin nombre personal.

## Novedades v0.4.1 - licencia y créditos
- Portada: "© 2026 Juegos Tomas · Créditos" abre los derechos de autor y las licencias de Godot (tecla C; Esc cierra).
- El build incluye `licencias.html` con los mismos textos. El juego en sí no cambia.

## Novedades v0.4.0 - 7 etapas y 4 animales
1. Animales: CIERVO (salto muy largo), LEOPARDO (parte lento y, tras 2,5 s sin chocar, es el más rápido), PINGÜINO (no resbala
   y es veloz en hielo, agua y bajadas) y BÚHO (doble salto, planea sin gastar energía y de noche ilumina la pista). Cada uno con su sonido.
2. Etapas nuevas:
   4 EL HIELO: suelo resbaloso, bolas de nieve, placas que se rompen, carámbanos que se balancean.
   5 LA SELVA: troncos colgantes, barrancos, cocos rodantes, muro de lianas.
   6 LOS RÁPIDOS: corriente que arrastra, olas, balsas que se mueven.
   7 EL VOLCÁN: chorros de lava, rocas que caen con sombra de aviso, suelo que se desmorona.
   8 BOSQUE NOCTURNO: oscuridad, fantasmas, plataformas que aparecen y desaparecen.
   9 LA FÁBRICA: cintas transportadoras, martillos, trampolines.
   10 EL CASTILLO: cañones, puertas que suben y bajan, hachas, torre y salón con un poco de todo.
3. Portada con las 10 etapas (todas abiertas) y selector de 9 animales (en dos filas si no caben en una).
4. Los rivales usan los animales nuevos y esperan o esquivan cada trampa. Las etapas 1 a 3 mantienen su recorrido.

## Novedades v0.3.1 - seguridad
1. La página solo ejecuta código propio: sin `eval`, sin scripts agregados y sin conexión a otros sitios (CSP).
2. Cada archivo del juego lleva una huella SHA-256; si fue alterado, el navegador lo rechaza y el juego no parte.
3. El avance se envía solo al portal del mismo sitio, no a cualquier página que muestre el juego.
4. `_headers` (Cloudflare Pages): solo el portal puede enmarcar el juego; sin cámara, micrófono ni ubicación.
5. Las opciones de prueba no funcionan en la versión web. El servidor local queda visible solo en este PC.
6. `.gitignore` evita subir claves y `.gitattributes` guarda el build sin cambiar bytes.
- No cambia nada de cómo se juega. Requiere iPhone / iPad con iOS 16 o posterior.

## Novedades v0.3 - sonidos, 2 etapas nuevas y empujones
1. Sonidos: cada animal (ladrido, maullido, chillido, canto, voz de niño), saltos, aleteo, trepar, caer, golpes, empujones,
   cuenta regresiva, tramo nuevo y llegada. Música de fondo en bucle. Tecla M o botón de parlante para silenciar.
   Todo es original, generado con `tools/build_audio.py`; para usar una grabación propia se reemplaza el .wav del mismo nombre.
2. Etapa 2, LA SUBIDA: rampa con vallas, escalones, bolas que bajan rodando, plataformas que suben y bajan,
   muro de 5 m, barras en la cumbre y META en la cima.
3. Etapa 3, EL CÍRCULO: 2 vueltas a una pista circular con vallas, barras, huecos y empujadores. El HUD muestra la vuelta.
4. Empujar (F o botón EMPUJAR): lanza al corredor que tengas delante, 1 s de espera. Los rivales también empujan. Al gato lo mueven menos.
5. Al llegar a la META (en cualquier puesto) se pasa a la etapa siguiente. La portada permite elegir la etapa.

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
- Personajes y pista hechos con figuras simples (sin modelos ni sprites todavía).
- Los sonidos son sintetizados (estilo dibujo animado), no grabaciones reales.
- La IA a veces cae en las barras giratorias o los empujadores (como en el show).
- Falta probar en un celular real.
