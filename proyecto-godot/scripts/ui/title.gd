extends Control
## Portada: "Juegos Tomas" + tarjeta RUN ANIMALS. Se elige la etapa con un toque / clic o con 1-3 (Enter o Espacio = etapa 1).

const Icons := preload("res://scripts/ui/animal_icons.gd")
const Animals := preload("res://scripts/actors/animals.gd")
const Level := preload("res://scripts/world/level_data.gd")
const STAGE_COLORS := [Color(1.0, 0.45, 0.65), Color(0.3, 0.72, 0.4), Color(0.35, 0.55, 0.98)]
const INK := Color(0.2, 0.06, 0.38)

var t := 0.0
var font: Font
var _going := false
var _btns: Array = []


func _ready() -> void:
	font = ThemeDB.fallback_font
	if "autotest" in OS.get_cmdline_user_args():
		_start.call_deferred(Game.stage)


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _start(stage: int) -> void:
	if _going:
		return
	_going = true
	Game.stage = stage
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		var p: Vector2 = make_input_local(e).position
		for i in _btns.size():
			if (_btns[i] as Rect2).has_point(p):
				_start(i)
	elif e is InputEventKey and e.pressed:
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_start(0)
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + Level.COUNT:
			_start(e.keycode - KEY_1)


func _text(s: String, pos: Vector2, fs: float, col: Color, outline := 0.0) -> void:
	var isz := maxi(8, int(fs))
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz).x
	var p := Vector2(pos.x - w * 0.5, pos.y)
	if outline > 0.0:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, int(outline), INK)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, col)


func _draw() -> void:
	var u := minf(size.x, size.y) / 720.0
	var top := Color(0.42, 0.55, 1.0)
	var bot := Color(1.0, 0.72, 0.88)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([top, top, bot, bot]))
	# confeti flotando
	for i in 40:
		var x := fmod(i * 137.0 + t * (20.0 + i % 5 * 8.0), size.x + 40.0) - 20.0
		var y := fmod(i * 89.0 + t * (30.0 + i % 7 * 6.0), size.y + 40.0) - 20.0
		var cols := [Color(1, 0.4, 0.5), Color(1, 0.85, 0.3), Color(0.4, 0.9, 0.5), Color(1, 1, 1), Color(0.75, 0.5, 1)]
		draw_rect(Rect2(x, y, 10.0 * u, 10.0 * u), cols[i % cols.size()])

	var cx := size.x * 0.5
	_text("Juegos Tomas", Vector2(cx, 64.0 * u), 34.0 * u, Color.WHITE, 8.0 * u)
	var cw := minf(720.0 * u, size.x * 0.92)
	var ch := 440.0 * u
	var card := Rect2(cx - cw * 0.5, size.y * 0.5 - ch * 0.5 + 20.0 * u, cw, ch)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.92)
	sb.set_corner_radius_all(int(36.0 * u))
	sb.set_border_width_all(int(8.0 * u))
	sb.border_color = Color(1.0, 0.85, 0.3)
	sb.shadow_size = int(18.0 * u)
	sb.shadow_color = Color(0.2, 0.05, 0.4, 0.3)
	draw_style_box(sb, card)
	var wob := sin(t * 2.0) * 4.0 * u
	_text("RUN ANIMALS", Vector2(cx, card.position.y + 110.0 * u + wob), minf(96.0 * u, cw / 7.5), Color(1.0, 0.55, 0.15), 16.0 * u)
	_text("Corre, transformate en animal y llega primero a la META", Vector2(cx, card.position.y + 160.0 * u), minf(24.0 * u, cw / 26.0), INK)
	var n := Animals.ORDER.size()
	var gap := cw / float(n + 1)
	for i in n:
		var kind: String = Animals.ORDER[i]
		var pos := Vector2(card.position.x + gap * (i + 1), card.position.y + 245.0 * u - absf(sin(t * 3.0 + i)) * 16.0 * u)
		draw_circle(pos + Vector2(0, 4.0 * u), 50.0 * u, Color(0.2, 0.05, 0.4, 0.15))
		draw_circle(pos, 50.0 * u, Animals.DATA[kind]["color"])
		Icons.draw(self, kind, pos, 36.0 * u)
		_text(Animals.DATA[kind]["skill"], Vector2(pos.x, card.position.y + 318.0 * u), minf(18.0 * u, gap / 6.5), INK)
	# un boton por etapa
	_btns.clear()
	var m := 20.0 * u
	var bw := (cw - m * (Level.COUNT + 1)) / Level.COUNT
	for i in Level.COUNT:
		var pulse := 1.0 + sin(t * 4.0 - i * 0.9) * 0.02
		var btn := Rect2(card.position.x + m + i * (bw + m), card.end.y - 104.0 * u, bw, 84.0 * u)
		_btns.append(btn)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = STAGE_COLORS[i]
		bsb.set_corner_radius_all(int(24.0 * u))
		bsb.set_border_width_all(int(4.0 * u))
		bsb.border_color = Color(1.0, 0.85, 0.3)
		draw_style_box(bsb, btn.grow((pulse - 1.0) * bw * 0.5))
		_text("ETAPA %d" % (i + 1), btn.get_center() + Vector2(0, -8.0 * u), minf(20.0 * u, bw / 8.0), Color.WHITE, 5.0 * u)
		_text(Level.NAMES[i], btn.get_center() + Vector2(0, 24.0 * u), minf(28.0 * u, bw / 7.0), Color.WHITE, 7.0 * u)
	_text("Elige una etapa para empezar", Vector2(cx, card.end.y + 44.0 * u), 22.0 * u, Color.WHITE, 6.0 * u)
	var ver := "v" + str(ProjectSettings.get_setting("application/config/version", "0.1"))
	var vw := font.get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * u)).x
	draw_string(font, Vector2(size.x - vw - 10.0 * u, size.y - 10.0 * u), ver, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * u), Color(1, 1, 1, 0.8))
