extends Control
## Portada: "Juegos Tomas" + tarjeta RUN ANIMALS. Clic, toque, Enter o Espacio para empezar la carrera.

const Icons := preload("res://scripts/ui/animal_icons.gd")
const Animals := preload("res://scripts/actors/animals.gd")
const INK := Color(0.2, 0.06, 0.38)

var t := 0.0
var font: Font
var _going := false


func _ready() -> void:
	font = ThemeDB.fallback_font
	if "autotest" in OS.get_cmdline_user_args():
		_start.call_deferred()


func _process(dt: float) -> void:
	t += dt
	queue_redraw()


func _start() -> void:
	if _going:
		return
	_going = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		_start()
	elif e is InputEventKey and e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_start()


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
	var pulse := 1.0 + sin(t * 4.0) * 0.04
	var bw := 330.0 * u * pulse
	var bh := 70.0 * u * pulse
	var btn := Rect2(cx - bw * 0.5, card.end.y - 95.0 * u - bh * 0.5 + 35.0 * u, bw, bh)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(1.0, 0.5, 0.15)
	bsb.set_corner_radius_all(int(bh * 0.5))
	bsb.set_border_width_all(int(5.0 * u))
	bsb.border_color = Color.WHITE
	draw_style_box(bsb, btn)
	_text("¡A CORRER!", btn.get_center() + Vector2(0, 13.0 * u), 38.0 * u, Color.WHITE, 8.0 * u)
	_text("Toca o haz clic para jugar", Vector2(cx, card.end.y + 44.0 * u), 22.0 * u, Color.WHITE, 6.0 * u)
	var ver := "v" + str(ProjectSettings.get_setting("application/config/version", "0.1"))
	var vw := font.get_string_size(ver, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * u)).x
	draw_string(font, Vector2(size.x - vw - 10.0 * u, size.y - 10.0 * u), ver, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * u), Color(1, 1, 1, 0.8))
