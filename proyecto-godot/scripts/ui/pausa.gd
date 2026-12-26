extends CanvasLayer
## Autoload "Pausa": boton de pausa (o tecla P) mientras se juega. Congela el juego, calla el sonido y muestra CONTINUAR.
## Es el mismo archivo en todos los juegos; solo cambian ESTADOS y _lugar().

const ESTADOS := ["countdown", "race"]      # valores de `state` de la escena en que se puede pausar
const TINTA := Color(0.09, 0.05, 0.18)
const AMARILLO := Color(1.0, 0.8, 0.18)

var abierta := false
var tactil := false
var dedos := {}             # dedos apoyados: indice -> posicion
var _apretado := -2         # quien aprieta CONTINUAR: -2 nadie, -1 raton, 0 o mas un dedo
var _raton := Input.MOUSE_MODE_VISIBLE
var _reenvio := false
var _t := 0.0
var _dibujo := Control.new()
var _letra := FontVariation.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	tactil = DisplayServer.is_touchscreen_available() and (OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"))
	_letra.base_font = ThemeDB.fallback_font
	_letra.variation_embolden = 1.0
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_pinta)
	add_child(_dibujo)


func _process(dt: float) -> void:
	_t += dt
	# el ultimo hijo de la raiz recibe los toques antes que el juego
	var raiz := get_tree().root
	if get_index() != raiz.get_child_count() - 1:
		raiz.move_child(self, -1)
	if abierta:
		get_tree().paused = not _con_amigos()
	_dibujo.queue_redraw()


func _se_puede() -> bool:
	var e := get_tree().current_scene
	if e == null or not "state" in e or not str(e.get("state")) in ESTADOS:
		return false
	var sale: Variant = e.get("leaving")      # cambiando de escena: verdadero, o segundos desde 0 (Laberinto)
	return not (sale is bool and sale or sale is float and sale >= 0.0)


## Solo cambia en los juegos en linea, donde no se puede detener a los demas.
func _con_amigos() -> bool:
	return false


## Medida base: 720 de ancho de pie, 1280 x 720 acostado.
func _u() -> float:
	var s := _dibujo.size
	return minf(s.x / 1280.0, s.y / 720.0) if s.x >= s.y else s.x / 720.0


## Centro del boton, en un espacio que la pantalla de este juego deja libre.
func _lugar() -> Vector2:
	var s := _dibujo.size
	var u := _u()
	var de_pie := s.y > s.x
	return Vector2(s.x - 40.0 * u, (194.0 if de_pie else 110.0) * u)      # bajo el parlante


func _radio() -> float:
	return 28.0 * _u()


func _continuar() -> Rect2:
	var u := _u()
	return Rect2(_dibujo.size * 0.5 + Vector2(-170.0, 10.0) * u, Vector2(340.0, 84.0) * u)


# ------------------------------------------------------------------ entrada
func _input(e: InputEvent) -> void:
	if _reenvio:
		return
	var quien := -2
	var baja := false
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		tactil = true
		quien = e.index
		baja = e.pressed
		pos = e.position
		if baja:
			dedos[quien] = pos
		else:
			dedos.erase(quien)
	elif e is InputEventScreenDrag:
		dedos[e.index] = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		quien = -1
		baja = e.pressed
		pos = e.position
	var tecla: bool = e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_P
	if abierta:
		get_viewport().set_input_as_handled()
		if tecla:
			seguir()
		elif quien != -2 and baja:
			_apretado = quien if _continuar().has_point(pos) else -2
		elif quien != -2 and quien == _apretado:
			_apretado = -2
			if _continuar().has_point(pos):      # al soltar: asi el clic no cuenta como ataque
				seguir()
	elif _se_puede():
		var toca: bool = quien != -2 and baja and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and pos.distance_to(_lugar()) < _radio() * 1.35
		if toca:
			dedos.erase(quien)
		if toca or tecla:
			pausar()
			get_viewport().set_input_as_handled()


func pausar() -> void:
	if abierta or not _se_puede():
		return
	# suelta los botones tactiles apretados, para que el personaje no siga solo al volver
	_reenvio = true
	for i: int in dedos:
		var s := InputEventScreenTouch.new()
		s.index = i
		s.position = dedos[i]
		s.pressed = false
		get_viewport().push_input(s, true)
	_reenvio = false
	dedos.clear()
	abierta = true
	_apretado = -2
	_t = 0.0
	_raton = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = not _con_amigos()
	_silencio(true)


func seguir() -> void:
	if not abierta:
		return
	abierta = false
	get_tree().paused = false
	_silencio(false)
	if _raton == Input.MOUSE_MODE_CAPTURED and _se_puede():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _silencio(si: bool) -> void:
	AudioServer.set_bus_mute(0, si)
	if Sfx.fallback:      # web por http://IP: la musica suena por GBAudio
		Sfx._gb.muteMusic(si or Sfx.muted)


# ------------------------------------------------------------------ dibujo
func _caja(r: Rect2, col: Color, radio: float, borde := 0.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(int(radio))
	s.set_border_width_all(int(borde))
	s.border_color = TINTA
	_dibujo.draw_style_box(s, r)


func _texto(s: String, c: Vector2, fs: float, col: Color, borde := true) -> void:
	var n := maxi(8, int(fs))
	var p := c - Vector2(_letra.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * 0.5, 0)
	if borde:
		_dibujo.draw_string_outline(_letra, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(2, int(fs * 0.22)), TINTA)
	_dibujo.draw_string(_letra, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)


func _pinta() -> void:
	var u := _u()
	if not abierta:
		if not _se_puede():
			return
		var c := _lugar()
		var r := _radio()
		_dibujo.draw_circle(c, r, Color(1, 1, 1, 0.85))
		_dibujo.draw_circle(c, r - 3.0 * u, Color(TINTA, 0.92))
		for x: float in [-11.0, 3.0]:
			_dibujo.draw_rect(Rect2(c + Vector2(x, -12.0) * u, Vector2(8.0, 24.0) * u), Color.WHITE)
		if not tactil:
			_texto("P", c + Vector2(0, r + 18.0 * u), 18.0 * u, AMARILLO)
		return
	var s := _dibujo.size
	_dibujo.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.02, 0.08, 0.68 * clampf(_t / 0.15, 0.0, 1.0)))
	_texto("PAUSA", s * 0.5 + Vector2(0, -46.0 * u), 92.0 * u, Color.WHITE)
	if _con_amigos():
		_texto("Juegas con amigos: el planeta sigue en movimiento", s * 0.5 + Vector2(0, -8.0 * u), 21.0 * u, AMARILLO)
	var b := _continuar()
	var hundido := 4.0 * u if _apretado != -2 else 0.0
	_caja(Rect2(b.position + Vector2(0, 7.0 * u), b.size), TINTA, 24.0 * u)
	_caja(Rect2(b.position + Vector2(0, hundido), b.size), AMARILLO, 24.0 * u, 4.0 * u)
	_texto("CONTINUAR", b.get_center() + Vector2(0, 13.0 * u + hundido), 38.0 * u, TINTA, false)
	if not tactil:
		_texto("Haz clic o aprieta P", Vector2(s.x * 0.5, b.end.y + 42.0 * u), 22.0 * u, Color.WHITE)
