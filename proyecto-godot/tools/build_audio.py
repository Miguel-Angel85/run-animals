#!/usr/bin/env python3
"""Genera todos los sonidos y la musica del juego (originales, sintetizados) en assets/audio/.
Uso:  py proyecto-godot/tools/build_audio.py      (requiere numpy)
Para usar una grabacion propia basta con reemplazar el .wav con el mismo nombre (y no volver a correr este script)."""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'audio')
rng = np.random.default_rng(5)


def T(d): return np.arange(int(SR * d)) / SR
def curve(t, pts):                       # curva por puntos (tiempo, valor)
    return np.interp(t, [p[0] for p in pts], [p[1] for p in pts])
def phase(f): return 2 * np.pi * np.cumsum(f) / SR
def noise(n): return rng.uniform(-1, 1, n)
def env(t, a, d): return np.minimum(t / a, 1) * np.exp(-np.maximum(t - a, 0) / d)
def harm(ph, amps): return sum(a * np.sin(ph * (i + 1)) for i, a in enumerate(amps))


def band(x, lo, hi):                     # filtro pasa banda suave por FFT
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4)), len(x))


def formant(src, tracks):
    """Voz: pasa la fuente por formantes moviles. tracks = [(puntos freq, ancho, ganancia)]"""
    n = len(src); t = np.arange(n) / SR; out = np.zeros(n)
    for pts, bw, g in tracks:
        f = np.minimum(curve(t, pts), SR * .45); r = np.exp(-np.pi * bw / SR); y1 = y2 = 0.0
        a1 = 2 * r * np.cos(2 * np.pi * f / SR); b = (1 - r)
        for i in range(n):
            y = b * src[i] + a1[i] * y1 - r * r * y2
            y2, y1 = y1, y; out[i] += g * y
    return out


def buzz(f, n=14): 
    ph = phase(f); return sum(np.sin(ph * k) / k * (f * k < SR * .45) for k in range(1, n + 1))


def save(name, x, peak=.8, sub='sfx', fade=True):
    x = np.asarray(x, float)
    if fade:
        k = min(len(x) // 4, int(.012 * SR)); x[-k:] *= np.linspace(1, 0, k); x[:32] *= np.linspace(0, 1, 32)
    x = x / max(np.abs(x).max(), 1e-9) * peak
    p = os.path.join(OUT, sub); os.makedirs(p, exist_ok=True)
    with wave.open(os.path.join(p, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def seq(parts, total):                   # [(inicio, onda)]
    x = np.zeros(int(SR * total))
    for t0, s in parts:
        i = int(t0 * SR); n = min(len(s), len(x) - i); x[i:i + n] += s[:n]
    return x


def bell(f, d=.5, dec=.16):
    t = T(d); return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-t / .05)) * env(t, .003, dec)


def sfx():
    t = T(.22); save('jump', harm(phase(curve(t, [(0, 300), (.2, 720)])), [1, .3, .1]) * env(t, .008, .08), .6)
    t = T(.28); save('double_jump', harm(phase(curve(t, [(0, 420), (.09, 760), (.1, 620), (.26, 1250)])), [1, .3, .1]) * env(t, .008, .11), .6)
    t = T(.2); save('flap', band(noise(len(t)), 250, 1300) * np.sin(np.pi * np.minimum(t / .2, 1)) ** 2, .6)
    t = T(.16); save('land', np.sin(phase(curve(t, [(0, 170), (.12, 60)]))) * env(t, .003, .05) + .3 * band(noise(len(t)), 200, 900) * env(t, .002, .03), .7)
    t = T(.09); save('climb', band(noise(len(t)), 700, 2600) * env(t, .003, .02) + .5 * np.sin(2 * np.pi * 420 * t) * env(t, .002, .02), .5)
    t = T(.4); save('hit', np.sin(phase(curve(t, [(0, 420), (.35, 90)]))) * env(t, .003, .12) * (1 + .5 * np.sin(2 * np.pi * 28 * t)) + .5 * band(noise(len(t)), 300, 2000) * env(t, .001, .03), .8)
    t = T(.26); save('push', np.sin(phase(curve(t, [(0, 230), (.2, 70)]))) * env(t, .002, .07) + .55 * band(noise(len(t)), 400, 3000) * env(t, .002, .035), .85)
    t = T(.22); save('swing', band(noise(len(t)), 500, 2200) * np.sin(np.pi * t / t[-1]) ** 2, .45)
    t = T(.75); save('fall', harm(phase(curve(t, [(0, 980), (.7, 190)]) * (1 + .03 * np.sin(2 * np.pi * 11 * t))), [1, .2]) * env(t, .01, .5), .55)
    save('count', bell(523, .3, .09), .7)
    save('go', seq([(0, bell(784, .7, .25)), (0, bell(1047, .7, .25)), (0, bell(1319, .7, .25))], .7), .8)
    save('section', seq([(0, bell(784)), (.08, bell(1175))], .6), .6)
    save('click', bell(880, .12, .03), .5)
    save('finish', seq([(0, bell(523)), (.13, bell(659)), (.26, bell(784, .9, .3))], 1.2), .75)
    save('win', seq([(0, bell(523)), (.12, bell(659)), (.24, bell(784)), (.36, bell(1047)), (.54, bell(784)), (.66, bell(1047, 1, .35)), (.66, bell(1319, 1, .35)), (.66, bell(1568, 1, .35))], 1.7), .85)
    # --- voces
    def bark(p):
        t = T(.17); f = curve(t, [(0, 330 * p), (.04, 520 * p), (.16, 210 * p)])
        s = buzz(f) + .5 * noise(len(t))
        return formant(s, [([(0, 600), (.05, 1050), (.17, 550)], 160, 1), ([(0, 1300), (.05, 1900), (.17, 1100)], 220, .7), ([(0, 2900)], 350, .25)]) * env(t, .008, .06)
    save('dog', seq([(0, bark(1)), (.21, bark(1.08) * .9)], .42), .85)
    t = T(.62); f = curve(t, [(0, 520), (.15, 800), (.35, 760), (.6, 430)]) * (1 + .012 * np.sin(2 * np.pi * 7 * t))
    save('cat', formant(buzz(f), [([(0, 400), (.15, 900), (.35, 1100), (.6, 550)], 130, 1), ([(0, 2500), (.2, 1900), (.6, 1100)], 200, .8), ([(0, 3400)], 300, .3)]) * curve(t, [(0, 0), (.06, 1), (.4, .9), (.62, 0)]), .75)
    def ooh(p, hi):
        t = T(.13); f = curve(t, [(0, 380 * p), (.06, (900 if hi else 560) * p), (.13, 420 * p)])
        return formant(buzz(f, 8) + .12 * noise(len(t)), [([(0, 500), (.06, 1200 if hi else 650), (.13, 500)], 160, 1), ([(0, 1500)], 250, .4)]) * np.sin(np.pi * t / t[-1])
    save('monkey', seq([(0, ooh(1, 0)), (.14, ooh(1, 0)), (.28, ooh(1.15, 1)), (.41, ooh(1.3, 1)), (.53, ooh(1.4, 1))], .68), .8)
    def tw(a, b, d):
        t = T(d); return np.sin(phase(curve(t, [(0, a), (d * .5, b), (d, a * .9)]))) * np.sin(np.pi * t / d)
    save('bird', seq([(0, tw(2600, 3900, .09)), (.12, tw(2900, 4300, .08)), (.23, tw(2500, 3600, .07)), (.31, tw(3000, 4600, .07)), (.39, tw(3200, 4200, .16))], .57), .5)
    t = T(.42); f = curve(t, [(0, 330), (.12, 400), (.25, 520), (.42, 470)])      # "yuju" de niño
    save('kid', formant(buzz(f) + .03 * noise(len(t)), [([(0, 330), (.1, 380), (.22, 650), (.42, 480)], 90, 1), ([(0, 2500), (.12, 1100), (.42, 950)], 130, .6), ([(0, 3300)], 260, .2)]) * curve(t, [(0, 0), (.04, 1), (.13, .8), (.17, .45), (.21, 1), (.33, .8), (.42, 0)]), .75)


def music():
    """Tema propio: 16 compases a 138 bpm en Do mayor. Las colas dan la vuelta para que el bucle no se note."""
    beat = 60 / 138; total = int(round(64 * beat * SR)); x = np.zeros(total)
    hz = lambda m: 440 * 2 ** ((m - 69) / 12)
    def put(b, s, g):
        i = int(b * beat * SR); idx = (i + np.arange(len(s))) % total; np.add.at(x, idx, s * g)
    def marimba(m, d=.45):
        t = T(d); f = hz(m); return (np.sin(2 * np.pi * f * t) + .4 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t / .03)) * env(t, .002, .14)
    def pluck(m):
        t = T(.3); return harm(2 * np.pi * hz(m) * t, [1, .5, .3, .15]) * env(t, .003, .07)
    def bass(m):
        t = T(.32); return harm(2 * np.pi * hz(m) * t, [1, .45, .15]) * env(t, .006, .15)
    t = T(.2); kick = np.sin(phase(curve(t, [(0, 150), (.08, 50)]))) * env(t, .001, .07)
    t = T(.12); clap = band(noise(len(t)), 900, 4500) * env(t, .001, .035)
    t = T(.05); hat = band(noise(len(t)), 6000, 10000) * env(t, .001, .012)
    C, G, Am, F, Dm = (48, [60, 64, 67]), (43, [59, 62, 67]), (45, [60, 64, 69]), (41, [60, 65, 69]), (50, [62, 65, 69])
    chords = [C, F, C, G, C, Am, Dm, G, Am, F, C, G, F, G, C, C]
    mel = [
        [(0, 72), (.5, 76), (1, 79), (2, 76), (3, 74), (3.5, 72)], [(0, 77), (1, 81), (1.5, 79), (2, 77), (3, 76)],
        [(0, 79), (.5, 76), (1, 72), (2, 74), (2.5, 76), (3, 79)], [(0, 74), (1, 71), (1.5, 74), (2, 79)],
        [(0, 72), (.5, 76), (1, 79), (2, 84), (3, 83), (3.5, 79)], [(0, 81), (1, 76), (1.5, 79), (2, 81), (3, 76)],
        [(0, 77), (.5, 74), (1, 77), (2, 81), (3, 79), (3.5, 77)], [(0, 79), (1, 74), (2, 71), (3, 74)],
        [(0, 76), (.5, 76), (1.5, 81), (2, 79), (3, 76)], [(0, 77), (.5, 77), (1.5, 81), (2, 84), (3, 81)],
        [(0, 79), (.5, 79), (1.5, 84), (2, 83), (3, 79)], [(0, 74), (.5, 76), (1, 77), (1.5, 79), (2, 83)],
        [(0, 84), (1, 81), (1.5, 77), (2, 81), (3, 84)], [(0, 83), (1, 79), (1.5, 74), (2, 79), (3, 83)],
        [(0, 84), (.5, 79), (1, 76), (1.5, 79), (2, 84), (3, 86)], [(0, 84), (1, 79), (2, 72)]]
    for bar, ((root, tri), notes) in enumerate(zip(chords, mel)):
        b = bar * 4
        for k, m in ((0, root), (1.5, root), (2, root + 7), (3, root + 12)): put(b + k, bass(m), .5)
        for k in (.5, 1.5, 2.5, 3.5):
            for m in tri: put(b + k, pluck(m), .11)
        for k, m in notes:
            put(b + k, marimba(m), .5)
            if bar >= 8: put(b + k, marimba(m + 12, .3), .13)
        for k in (0, 2): put(b + k, kick, .7)
        for k in (1, 3): put(b + k, clap, .35)
        for k in np.arange(0, 4, .5): put(b + k, hat, .22 if k % 1 else .12)
    save('carrera_animal', np.tanh(x * .8), .8, 'music', fade=False)


def sfx_v4():
    def voz(f, tracks, ruido, e): return formant(buzz(f) + ruido * noise(len(f)), tracks) * e
    t = T(.6); f = curve(t, [(0, 240), (.12, 330), (.6, 190)]) * (1 + .03 * np.sin(2 * np.pi * 16 * t))       # balido
    save('deer', voz(f, [([(0, 500), (.15, 850), (.6, 480)], 130, 1), ([(0, 1700)], 200, .5)], .1, curve(t, [(0, 0), (.05, 1), (.4, .8), (.6, 0)])), .75)
    t = T(.75); f = curve(t, [(0, 95), (.2, 140), (.75, 70)]) * (1 + .18 * np.sin(2 * np.pi * 27 * t))        # rugido
    save('leopard', voz(f, [([(0, 400), (.2, 800), (.75, 350)], 180, 1), ([(0, 1300)], 260, .5)], .5, curve(t, [(0, 0), (.08, 1), (.45, .8), (.75, 0)])), .85)
    def honk(p):
        t = T(.17); return voz(curve(t, [(0, 310 * p), (.05, 420 * p), (.17, 340 * p)]) * (1 + .06 * np.sin(2 * np.pi * 45 * t)), [([(0, 900)], 150, 1), ([(0, 2100)], 220, .7)], .15, np.sin(np.pi * t / t[-1]) ** .6)
    save('penguin', seq([(0, honk(1)), (.2, honk(1.15)), (.38, honk(.95))], .57), .75)
    def uh(d, p):
        t = T(d); return harm(phase(curve(t, [(0, 330 * p), (d * .3, 390 * p), (d, 320 * p)])), [1, .18, .05]) * np.sin(np.pi * t / d) ** .7
    save('owl', seq([(0, uh(.16, 1)), (.22, uh(.42, 1.04))], .66), .75)
    t = T(.38); save('bounce', harm(phase(curve(t, [(0, 180), (.05, 130), (.35, 760)]) * (1 + .05 * np.sin(2 * np.pi * 18 * t))), [1, .35, .15]) * env(t, .005, .16), .75)
    t = T(.3); save('crack', band(noise(len(t)), 500, 4200) * (env(t, .001, .02) + .7 * env(np.maximum(t - .09, 0), .001, .03) * (t > .09) + .5 * env(np.maximum(t - .17, 0), .001, .04) * (t > .17)), .7)


sfx(); music(); sfx_v4()
for dp, _, fs in os.walk(OUT):
    for f in sorted(fs):
        if f.endswith('.wav'):
            with wave.open(os.path.join(dp, f)) as w: print(f'{f:22s}{w.getnframes() / SR:6.2f} s {os.path.getsize(os.path.join(dp, f)) // 1024:5d} KB')
