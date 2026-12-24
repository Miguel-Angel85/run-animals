#!/usr/bin/env python3
"""Exporta el juego a ../juego-web con nombres con hash (anti-cache), wasm partido en 2 y _headers.

Uso (desde la raiz del repositorio):  py proyecto-godot/tools/export_web.py [ruta/al/godot]
(o define la variable de entorno GODOT)

- Los navegadores guardan en cache .pck/.wasm: se renombran a run-animals.<hash>.* y se parchea index.html.
- Cloudflare Pages rechaza archivos de mas de 25 MiB y el .wasm del motor pesa ~34 MiB: se parte en 2 y un shim
  de fetch() en index.html los une en el navegador.
- Seguridad: politica de contenido (CSP) sin eval ni codigo en linea ajeno, huellas SHA-256 de cada archivo que se
  descarga y cabeceras de proteccion en _headers (Cloudflare Pages). En el portal las cabeceras las pone firebase.json.
- El motor exige "Secure Context" (HTTPS o localhost); se quita esa comprobacion para poder abrir el juego en el
  celular por http://IP-DE-TU-PC:8060 (build sin hilos, no lo necesita).
"""
import base64, hashlib, html as html_lib, json, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(os.path.dirname(ROOT), 'juego-web')
NAME = 'run-animals'
# paginas que pueden mostrar el juego en un marco
PORTAL = "'self' https://portal-juegos-17515.web.app https://portal-juegos-17515.firebaseapp.com"


def sri(contenido):
    return 'sha256-' + base64.b64encode(hashlib.sha256(contenido).digest()).decode()


def leer(*ruta):
    return open(os.path.join(OUT, *ruta), 'rb').read()


def escribir(ruta, texto):              # siempre \n: con \r\n las huellas no coincidirian tras pasar por git
    open(ruta, 'w', encoding='utf-8', newline='\n').write(texto)


godot = sys.argv[1] if len(sys.argv) > 1 else os.environ.get('GODOT', 'godot')

os.makedirs(OUT, exist_ok=True)
for f in os.listdir(OUT):                                   # limpia exports anteriores
    if f.startswith(('index.', NAME + '.')) and f != 'index.html':
        os.remove(os.path.join(OUT, f))
subprocess.run([godot, '--headless', '--path', ROOT, '--export-release', 'Web', os.path.join(OUT, 'index.html')], check=True)

js_path = os.path.join(OUT, 'index.js')
js = open(js_path, encoding='utf-8').read()
pat = re.compile(r"if \(!Features\.isSecureContext\(\)\) \{\s*missing\.push\('Secure Context[^']*'\);\s*\}")
assert pat.search(js), 'no se encontro la comprobacion de Secure Context en index.js (cambio de version de Godot?)'
js = pat.sub('/* parche: se permite http:// en la red local */', js)
escribir(js_path, js)

h = hashlib.sha1()
for f in ('index.pck', 'index.wasm', 'index.js'):
    h.update(open(os.path.join(OUT, f), 'rb').read())
tag = h.hexdigest()[:8]
new = f'{NAME}.{tag}'
for old_name, suffix in [('index.pck', '.pck'), ('index.wasm', '.wasm'), ('index.js', '.js'), ('index.audio.worklet.js', '.audio.worklet.js')]:
    p = os.path.join(OUT, old_name)
    if os.path.exists(p):
        os.rename(p, os.path.join(OUT, new + suffix))

html_path = os.path.join(OUT, 'index.html')
html = open(html_path, encoding='utf-8').read()
html = html.replace('src="index.js"', f'src="{new}.js" integrity="{sri(leer(new + ".js"))}"')
assert 'integrity=' in html

LIMIT = 25 * 1024 * 1024
wasm_path = os.path.join(OUT, new + '.wasm')
data = open(wasm_path, 'rb').read()
half = (len(data) + 1) // 2
parts = [f'{new}.part1.wasm', f'{new}.part2.wasm']
open(os.path.join(OUT, parts[0]), 'wb').write(data[:half])
open(os.path.join(OUT, parts[1]), 'wb').write(data[half:])
os.remove(wasm_path)
# viewport para celulares (sin zoom) y fondo acorde al juego mientras carga
meta = '<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">\n'
html = re.sub(r'<meta name="viewport"[^>]*>\n?', '', html)
# respaldo de audio para http://IP en el celular (sin AudioWorklet) + los wav que usa
shutil.rmtree(os.path.join(OUT, 'audio'), ignore_errors=True)
os.makedirs(os.path.join(OUT, 'audio'))
for dp, _, fs in os.walk(os.path.join(ROOT, 'assets', 'audio')):
    for f in fs:
        if f.endswith('.wav'):
            shutil.copy(os.path.join(dp, f), os.path.join(OUT, 'audio', f))
huellas = {f: sri(leer(f)) for f in parts + [new + '.pck']}
huellas.update({'audio/' + f: sri(leer('audio', f)) for f in sorted(os.listdir(os.path.join(OUT, 'audio')))})
shim = '''<script>
/* Une el .wasm partido en 2 (limite de 25 MiB por archivo de Cloudflare Pages) y comprueba la huella SHA-256 de cada
   archivo del juego: si alguno fue alterado, el navegador lo rechaza y el juego no parte. */
(function () {
  var WASM = "%s.wasm", PARTS = %s, HUELLAS = %s, realFetch = window.fetch.bind(window);
  function pedir(url, init) {
    var limpia = url.split("?")[0], h = "";
    for (var n in HUELLAS) if (limpia === n || limpia.slice(-n.length - 1) === "/" + n) h = HUELLAS[n];
    return realFetch(url, h ? Object.assign({}, init, { integrity: h }) : init);
  }
  window.fetch = function (input, init) {
    var url = typeof input === "string" ? input : (input && input.url) || "";
    if (url.split("?")[0].slice(-WASM.length) !== WASM) return pedir(url, init);
    var base = url.slice(0, url.lastIndexOf(WASM));
    return Promise.all(PARTS.map(function (n) {
      return pedir(base + n, init).then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status + " " + n); return r.arrayBuffer(); });
    })).then(function (bufs) {
      return new Response(new Blob(bufs, { type: "application/wasm" }), { status: 200, headers: { "Content-Type": "application/wasm" } });
    });
  };
})();
</script>
''' % (new, json.dumps(parts), json.dumps(huellas))
propios = ''.join('<script>\n' + open(os.path.join(ROOT, 'tools', 'web', f), encoding='utf-8').read() + '</script>\n'
                  for f in ('audio_fallback.js', 'portal.js'))
html = html.replace('</head>', meta + shim + propios + '</head>', 1)

m = re.search(r'const GODOT_CONFIG = (\{.*?\});', html)
cfg = json.loads(m.group(1))
cfg['executable'] = new
cfg['fileSizes'] = {k.replace('index', new, 1): v for k, v in cfg['fileSizes'].items()}
html = html.replace(m.group(1), json.dumps(cfg, separators=(',', ':')))

# Politica de contenido: solo archivos propios y los <script>/<style> de esta pagina (por huella). Sin eval ni otros sitios.
# 'wasm-unsafe-eval' solo permite compilar el motor (WebAssembly).
def en_linea(etiqueta):
    return ' '.join(f"'{sri(t.encode())}'" for t in re.findall(rf'<{etiqueta}>(.*?)</{etiqueta}>', html, re.S))


assert not re.search(r'(src|href)="(https?:)?//', html), 'index.html carga algo de otro sitio'
assert not re.search(r'<[^>]+ (on\w+|style)=', html), 'index.html tiene codigo o estilo en atributos (la CSP lo bloquearia)'
csp = ("default-src 'none'; script-src 'self' 'wasm-unsafe-eval' %s; style-src %s; img-src 'self' data: blob:; "
       "media-src 'self' blob:; connect-src 'self'; form-action 'none'; base-uri 'none'; object-src 'none'"
       % (en_linea('script'), en_linea('style')))
# va primero: solo protege lo que viene despues
html = html.replace('<meta charset="utf-8">', f'<meta charset="utf-8">\n\t\t<meta http-equiv="Content-Security-Policy" content="{csp}">', 1)
assert 'Content-Security-Policy' in html
escribir(html_path, html)
# licencias: LICENSE.txt (la del juego) y las de Godot y sus componentes, que es obligatorio entregar junto con el juego.
# En la web van como pagina porque el portal no publica archivos .txt
REPO = os.path.dirname(ROOT)
terceros = os.path.join(REPO, 'LICENCIAS_TERCEROS.txt')
subprocess.run([godot, '--headless', '--path', ROOT, '-s', 'tools/licencias.gd', '--', terceros], check=True)
textos = [open(f, encoding='utf-8').read() for f in (os.path.join(REPO, 'LICENSE.txt'), terceros)]
assert 'Permission is hereby granted' in textos[1], 'falta la licencia MIT de Godot'
escribir(terceros, textos[1])
escribir(os.path.join(OUT, 'licencias.html'), '<!DOCTYPE html>\n<html lang="es">\n<head>\n<meta charset="utf-8">\n'
         '<meta name="viewport" content="width=device-width, initial-scale=1">\n<title>Run Animals - Licencias</title>\n</head>\n<body>\n'
         + ''.join('<pre>' + html_lib.escape(t) + '</pre>\n' for t in textos) + '</body>\n</html>\n')
escribir(os.path.join(OUT, '_headers'), f'''/*
  Content-Security-Policy: frame-ancestors {PORTAL}
  X-Content-Type-Options: nosniff
  Referrer-Policy: no-referrer
  Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Resource-Policy: same-origin
  Strict-Transport-Security: max-age=31536000
/
  Cache-Control: no-cache
/index.html
  Cache-Control: no-cache
/{NAME}.*
  Cache-Control: public, max-age=31536000, immutable
''')
big = [(os.path.getsize(os.path.join(dp, f)), f) for dp, _, fs in os.walk(OUT) for f in fs if os.path.getsize(os.path.join(dp, f)) > LIMIT]
assert not big, f'archivos de mas de 25 MiB (Cloudflare Pages los rechaza): {big}'
print('OK: export con hash', tag, '->', OUT)
