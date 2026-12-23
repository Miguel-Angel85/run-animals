/* Respaldo de audio para el navegador (se inyecta en index.html desde tools/export_web.py).
   El motor Godot (build sin hilos) reproduce audio con un AudioWorklet, que el navegador SOLO ofrece en HTTPS/localhost.
   Al abrir el juego por http://192.168.x.x (celular) no hay AudioWorklet y el motor queda mudo.
   En ese caso scripts/audio/sfx.gd llama a GBAudio (Web Audio API, que si funciona en http) para la musica y los efectos.
   Los archivos se piden a la carpeta audio/ que export_web.py copia junto a index.html. */
(function () {
	var PRELOAD = ['jump.wav', 'double_jump.wav', 'flap.wav', 'land.wav', 'climb.wav', 'kid.wav', 'dog.wav', 'cat.wav', 'monkey.wav', 'bird.wav', 'hit.wav', 'push.wav', 'swing.wav', 'fall.wav', 'count.wav', 'go.wav', 'section.wav', 'finish.wav', 'win.wav', 'click.wav', 'deer.wav', 'leopard.wav', 'penguin.wav', 'owl.wav', 'bounce.wav', 'crack.wav'];
	var ctx = null, raw = {}, decoded = {}, loops = {}, enabled = false;
	var music = { name: null, vol: 1, want: false, muted: false, src: null, gain: null, token: 0 };

	function AC() { return window.AudioContext || window.webkitAudioContext; }
	function fetchFile(n) { if (!raw[n]) raw[n] = fetch('audio/' + n).then(function (r) { return r.arrayBuffer(); }); return raw[n]; }
	function buffer(n) {
		if (!decoded[n]) decoded[n] = fetchFile(n).then(function (ab) {
			return new Promise(function (res, rej) { ctx.decodeAudioData(ab.slice(0), res, rej); });
		});
		return decoded[n];
	}
	function running() { return ctx && ctx.state === 'running'; }
	function unlock() {
		if (!ctx) { try { ctx = new (AC())(); } catch (e) { return; } }
		if (ctx.state !== 'running') ctx.resume();
		PRELOAD.forEach(buffer);                    // decodifica los efectos de antemano: el primer disparo no llega tarde
		startMusic();
	}
	function voice(b, vol, loop, rate) {
		var g = ctx.createGain(); g.gain.value = vol;
		var s = ctx.createBufferSource(); s.buffer = b; s.loop = !!loop; s.playbackRate.value = rate || 1;
		s.connect(g); g.connect(ctx.destination); s.start(0);
		return { src: s, gain: g };
	}
	function startMusic() {
		if (!music.want || !running() || music.src) return;
		var tk = ++music.token;
		buffer(music.name).then(function (b) {
			if (tk !== music.token || !music.want || music.src) return;
			var v = voice(b, music.muted ? 0 : music.vol, true);
			music.src = v.src; music.gain = v.gain;
		});
	}

	window.GBAudio = {
		enable: function () {                       // lo llama el juego si detecta que no hay audio nativo
			if (enabled) return; enabled = true;
			['pointerdown', 'touchend', 'mousedown', 'keydown'].forEach(function (e) { window.addEventListener(e, unlock, { passive: true }); });
		},
		play: function (name, vol, rate) {
			if (!running()) return;
			buffer(name).then(function (b) { voice(b, vol, false, rate); });
		},
		loop: function (name, vol, on) {
			if (!on) { var l = loops[name]; if (l) { delete loops[name]; if (l.v) { try { l.v.src.stop(); } catch (e) {} } } return; }
			if (loops[name] || !running()) return;
			var entry = loops[name] = { v: null };
			buffer(name).then(function (b) { if (loops[name] === entry) entry.v = voice(b, vol, true); else return; });
		},
		music: function (name, vol, on) {
			music.name = name; music.vol = vol; music.want = on;
			if (on) startMusic();
		},
		muteMusic: function (m) {
			music.muted = m;
			if (music.gain) music.gain.gain.value = m ? 0 : music.vol;
		}
	};
})();
