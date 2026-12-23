#!/usr/bin/env python3
"""Exporta el juego a ../juego-web con nombres con hash (anti-cache), wasm partido en 2 y _headers.

Uso (desde la raiz del repositorio):  py proyecto-godot/tools/export_web.py [ruta/al/godot]
(o define la variable de entorno GODOT)

- Los navegadores guardan en cache .pck/.wasm: se renombran a run-animals.<hash>.* y se parchea index.html.
- Cloudflare Pages rechaza archivos de mas de 25 MiB y el .wasm del motor pesa ~34 MiB: se parte en 2 y un shim
  de fetch() en index.html los une en el navegador.
- El motor exige "Secure Context" (HTTPS o localhost); se quita esa comprobacion para poder abrir el juego en el
  celular por http://IP-DE-TU-PC:8060 (build sin hilos, no lo necesita).
"""
import hashlib, json, os, re, shutil, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(os.path.dirname(ROOT), 'juego-web')
NAME = 'run-animals'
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
open(js_path, 'w', encoding='utf-8').write(js)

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
html = html.replace('src="index.js"', f'src="{new}.js"')

LIMIT = 25 * 1024 * 1024
wasm_path = os.path.join(OUT, new + '.wasm')
data = open(wasm_path, 'rb').read()
half = (len(data) + 1) // 2
parts = [f'{new}.part1.wasm', f'{new}.part2.wasm']
open(os.path.join(OUT, parts[0]), 'wb').write(data[:half])
open(os.path.join(OUT, parts[1]), 'wb').write(data[half:])
os.remove(wasm_path)
shim = '''<script>
/* Une el .wasm partido en 2 (limite de 25 MiB por archivo de Cloudflare Pages). */
(function () {
  var WASM = "%s.wasm", PARTS = ["%s", "%s"], realFetch = window.fetch.bind(window);
  window.fetch = function (input, init) {
    var url = typeof input === "string" ? input : (input && input.url) || "";
    if (url.split("?")[0].slice(-WASM.length) !== WASM) return realFetch(input, init);
    var base = url.slice(0, url.lastIndexOf(WASM));
    return Promise.all(PARTS.map(function (n) {
      return realFetch(base + n, init).then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status + " " + n); return r.arrayBuffer(); });
    })).then(function (bufs) {
      return new Response(new Blob(bufs, { type: "application/wasm" }), { status: 200, headers: { "Content-Type": "application/wasm" } });
    });
  };
})();
</script>
''' % (new, parts[0], parts[1])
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
fb = '<script>\n' + open(os.path.join(ROOT, 'tools', 'web', 'audio_fallback.js'), encoding='utf-8').read() + '\n</script>\n'
html = html.replace('</head>', meta + shim + fb + '</head>', 1)

m = re.search(r'const GODOT_CONFIG = (\{.*?\});', html)
cfg = json.loads(m.group(1))
cfg['executable'] = new
cfg['fileSizes'] = {k.replace('index', new, 1): v for k, v in cfg['fileSizes'].items()}
html = html.replace(m.group(1), json.dumps(cfg, separators=(',', ':')))
open(html_path, 'w', encoding='utf-8').write(html)
open(os.path.join(OUT, '_headers'), 'w').write(
    '/\n  Cache-Control: no-cache\n/index.html\n  Cache-Control: no-cache\n/%s.*\n  Cache-Control: public, max-age=31536000, immutable\n' % NAME)
big = [(os.path.getsize(os.path.join(dp, f)), f) for dp, _, fs in os.walk(OUT) for f in fs if os.path.getsize(os.path.join(dp, f)) > LIMIT]
assert not big, f'archivos de mas de 25 MiB (Cloudflare Pages los rechaza): {big}'
print('OK: export con hash', tag, '->', OUT)
