extends Control
## Creditos: derechos de autor del juego y licencias de terceros (Godot obliga a incluir su texto MIT).
## La portada (title.gd) lo abre y le pasa los eventos con handle(); mientras esta abierto no se elige etapa.

const AUTOR := "© 2026 Miguel Peñaloza"
const INK := Color(0.2, 0.06, 0.38)

var body: RichTextLabel
var _close := Rect2()


static func texto() -> String:
	return "RUN ANIMALS\nCopyright " + AUTOR + ". Todos los derechos reservados.\n\n" \
		+ "El código, gráficos, música, textos, personajes y demás contenido de Run Animals pertenecen a Miguel Peñaloza.\n\n" \
		+ "Se permite jugar y usar el sitio solo para uso personal. Sin autorización escrita, se prohíbe copiar, modificar, " \
		+ "redistribuir, revender, publicar en otros sitios o crear obras derivadas.\n\n" \
		+ "Los componentes de terceros (como Godot Engine) se rigen por sus propias licencias, que aparecen a continuación.\n\n\n" + terceros()


## Licencia de Godot y avisos de los componentes que trae dentro. Los entrega el propio motor, asi que siempre calzan con su version.
static func terceros() -> String:
	var s := "LICENCIAS DE TERCEROS\n\nEste juego usa Godot Engine, disponible bajo la siguiente licencia:\n\n" + Engine.get_license_text().strip_edges()
	s += "\n\nLogo de Godot (pantalla de carga): Copyright (c) 2017 Andrea Calabró, licencia CC BY 4.0"
	s += "\nhttps://creativecommons.org/licenses/by/4.0/\n\n\nCOMPONENTES INCLUIDOS EN GODOT ENGINE\n"
	for c: Dictionary in Engine.get_copyright_info():
		s += "\n" + String(c["name"]) + "\n"
		for p: Dictionary in c["parts"]:
			for who: String in p["copyright"]:
				s += "  © " + who + "\n"
			s += "  Licencia: " + String(p["license"]) + "\n"
	s += "\n\nTEXTO DE ESAS LICENCIAS\n"
	var all: Dictionary = Engine.get_license_info()
	for k: String in all:
		s += "\n----- " + k + " -----\n" + String(all[k]).strip_edges() + "\n"
	return s


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	body = RichTextLabel.new()
	body.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_theme_color_override("default_color", INK)
	add_child(body)
	resized.connect(_place)


func open() -> void:
	if body.text == "":
		body.text = texto()
	show()
	_place()
	body.get_v_scroll_bar().value = 0.0


func _place() -> void:
	if not visible:
		return
	var u := minf(size.x, size.y) / 720.0
	body.add_theme_font_size_override("normal_font_size", maxi(10, int(22.0 * u)))
	body.position = Vector2(48.0, 96.0) * u
	body.size = size - Vector2(96.0, 150.0) * u
	_close = Rect2(size.x - 210.0 * u, 26.0 * u, 180.0 * u, 58.0 * u)
	queue_redraw()


func handle(e: InputEvent) -> void:
	var bar := body.get_v_scroll_bar()
	if e is InputEventScreenDrag:
		bar.value -= e.relative.y
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		bar.value -= e.relative.y
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		bar.value += body.size.y * 0.15
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
		bar.value -= body.size.y * 0.15
	elif (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		if _close.has_point(make_input_local(e).position):
			hide()
	elif e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_C:
				if not e.echo:
					hide()
			KEY_DOWN, KEY_PAGEDOWN, KEY_SPACE: bar.value += body.size.y * 0.8
			KEY_UP, KEY_PAGEUP: bar.value -= body.size.y * 0.8


func _draw() -> void:
	var u := minf(size.x, size.y) / 720.0
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.45, 0.95))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.96)
	sb.set_corner_radius_all(int(28.0 * u))
	draw_style_box(sb, Rect2(Vector2(24.0, 16.0) * u, size - Vector2(48.0, 32.0) * u))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(48.0, 68.0) * u, "CRÉDITOS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(38.0 * u), Color(0.9, 0.42, 0.1))
	sb = sb.duplicate()
	sb.bg_color = Color(1.0, 0.45, 0.65)
	draw_style_box(sb, _close)
	draw_string(font, _close.position + Vector2(0.0, 39.0 * u), "CERRAR", HORIZONTAL_ALIGNMENT_CENTER, _close.size.x, int(26.0 * u), Color.WHITE)
