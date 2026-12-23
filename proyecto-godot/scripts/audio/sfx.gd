extends Node
## Autoload "Sfx": efectos y musica. Los wav se generan con tools/build_audio.py (assets/audio/).
## En web por http://IP (sin "Secure Context") el motor queda mudo: ahi se usa GBAudio (tools/web/audio_fallback.js).
## Tecla M o el boton de parlante = silenciar todo.

const NAMES := ["jump", "double_jump", "flap", "land", "climb", "kid", "dog", "cat", "monkey", "bird", "hit", "push",
	"swing", "fall", "count", "go", "section", "finish", "win", "click", "deer", "leopard", "penguin", "owl", "bounce", "crack"]
const ANIMAL := {"nino": "kid", "perro": "dog", "gato": "cat", "mono": "monkey", "pajaro": "bird",
	"ciervo": "deer", "leopardo": "leopard", "pinguino": "penguin", "buho": "owl"}
const MUSIC := "carrera_animal"
const MUSIC_DB := -11.0

var fallback := false
var _gb: JavaScriptObject = null      # window.GBAudio (sin eval: la pagina lo prohibe)
var muted := false
var listener: Node3D = null      # el jugador: los sonidos de otros corredores bajan con la distancia
var _streams := {}
var _pool: Array = []
var _next := 0
var _music: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_gb = JavaScriptBridge.get_interface("GBAudio")
		fallback = _gb != null and not bool(JavaScriptBridge.get_interface("window").isSecureContext)
	for n in NAMES:
		_streams[n] = load("res://assets/audio/sfx/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	var st: AudioStreamWAV = load("res://assets/audio/music/%s.wav" % MUSIC)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate)
	_music.stream = st
	_music.volume_db = MUSIC_DB
	add_child(_music)
	if fallback:
		_gb.enable()
		_gb.music(MUSIC + ".wav", db_to_linear(MUSIC_DB), true)


func play(sound: String, db := 0.0, pitch := 1.0) -> void:
	if muted:
		return
	if fallback:
		_gb.play(sound + ".wav", db_to_linear(db), pitch)
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[sound]
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## Sonido de un corredor: el del jugador a todo volumen; los demas, mas bajo segun la distancia.
func from(who: Node3D, sound: String, db := 0.0) -> void:
	var pitch := randf_range(0.95, 1.06)
	if listener == null or not is_instance_valid(listener) or who == listener:
		play(sound, db, pitch)
		return
	var dist := who.global_position.distance_to(listener.global_position)
	if dist < 22.0:
		play(sound, db - 7.0 - dist * 0.8, pitch)


func toggle_mute() -> void:
	muted = not muted
	if fallback:
		_gb.muteMusic(muted)
	elif muted:
		_music.stop()
		for p in _pool:
			p.stop()
	else:
		_music.play()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_M:
		toggle_mute()
	# los navegadores solo dejan sonar tras el primer gesto del usuario
	elif not fallback and not muted and not _music.playing and (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch):
		_music.play()
