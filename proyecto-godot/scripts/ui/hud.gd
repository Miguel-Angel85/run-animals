extends Control
## HUD dibujado en _draw: posicion, tiempo, barra de progreso, cartel del tramo, selector de animales,
## energia de vuelo, cuenta regresiva, resultados y controles tactiles (joystick + SALTO).
## energia de vuelo, vueltas, silencio y boton EMPUJAR.
## Todo escala con u = lado menor / 720, asi se ve bien en PC, celular horizontal y vertical.

const Animals := preload("res://scripts/actors/animals.gd")
const Level := preload("res://scripts/world/level_data.gd")
const Icons := preload("res://scripts/ui/animal_icons.gd")
const Racer := preload("res://scripts/actors/racer.gd")
const Kids := preload("res://scripts/actors/kids.gd")
const INK := Color(0.16, 0.06, 0.3, 0.9)

var main: Node = null
var font: Font
var touch_mode := false
var joy_index := -1
var joy_center := Vector2.ZERO
var joy_pos := Vector2.ZERO
var jump_index := -1
var push_index := -1
var results_btn := Rect2()
var repeat_btn := Rect2()
var version := ""


func _ready() -> void:
	font = ThemeDB.fallback_font
	touch_mode = DisplayServer.is_touchscreen_available()
	version = "v" + str(ProjectSettings.get_setting("application/config/version", "0.1"))


func _process(_dt: float) -> void:
	queue_redraw()


func _u() -> float:
	return minf(size.x, size.y) / 720.0


func _portrait() -> bool:
	return size.y > size.x * 1.05


# ---------------------------------------------------------------- layout
func _slot_rects() -> Array:
	var u := _u()
	var n := Animals.ORDER.size()
	var gap := 12.0 * u
	# con controles tactiles en horizontal, los botones van entre el joystick y SALTO
	var room := size.x * 0.96 if _portrait() or not touch_mode else size.x - 470.0 * u
	var s := minf(104.0 * u, (room - gap * (n - 1)) / n)
	var cols := n
	if s < 76.0 * u:      # no caben en una fila: dos
		cols = (n + 1) / 2
		s = minf(104.0 * u if _portrait() else 86.0 * u, (room - gap * (cols - 1)) / cols)
	var rows := ceili(float(n) / cols)
	var out := []
	for i in n:
		var row := i / cols
		var in_row := mini(cols, n - row * cols)
		var x0 := (size.x - in_row * s - (in_row - 1) * gap) * 0.5
		out.append(Rect2(x0 + (i % cols) * (s + gap), size.y - 16.0 * u - (rows - row) * s - (rows - row - 1) * gap, s, s))
	return out


func _jump_radius() -> float:
	return 80.0 * _u()


func _jump_center() -> Vector2:
	var u := _u()
	var r := _jump_radius()
	if _portrait():
		var sl: Rect2 = _slot_rects()[0]
		return Vector2(size.x - r - 50.0 * u, sl.position.y - r - 50.0 * u)
	return Vector2(size.x - r - 34.0 * u, size.y - r - 34.0 * u)


func _push_radius() -> float:
	return 58.0 * _u()


func _push_center() -> Vector2:
	return _jump_center() + (Vector2(-20.0, -165.0) if _portrait() else Vector2(-10.0, -160.0)) * _u()


func _mute_center() -> Vector2:
	return Vector2(size.x - 40.0 * _u(), (128.0 if _portrait() else 44.0) * _u())


func _joy_home() -> Vector2:
	var u := _u()
	if _portrait():
		var sl: Rect2 = _slot_rects()[0]
		return Vector2(150.0 * u, sl.position.y - 150.0 * u)
	return Vector2(140.0 * u, size.y - 150.0 * u)


# ---------------------------------------------------------------- input
func _input(e: InputEvent) -> void:
	if main == null:
		return
	if e is InputEventScreenTouch:
		touch_mode = true
		var p: Vector2 = (make_input_local(e) as InputEventScreenTouch).position
		if e.pressed:
			if _tap(p):
				return
			if p.distance_to(_jump_center()) < _jump_radius() * 1.25:
				jump_index = e.index
				Input.action_press("jump")
			elif p.distance_to(_push_center()) < _push_radius() * 1.2:
				push_index = e.index
				Input.action_press("push")
			elif p.x < size.x * 0.6 and joy_index == -1:
				joy_index = e.index
				joy_center = p
				joy_pos = p
		else:
			if e.index == jump_index:
				jump_index = -1
				Input.action_release("jump")
			if e.index == push_index:
				push_index = -1
				Input.action_release("push")
			if e.index == joy_index:
				joy_index = -1
				_set_joy(Vector2.ZERO)
	elif e is InputEventScreenDrag:
		if e.index == joy_index:
			joy_pos = (make_input_local(e) as InputEventScreenDrag).position
			var v := (joy_pos - joy_center) / (85.0 * _u())
			if v.length() > 1.0:
				v = v.normalized()
			_set_joy(v)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_tap((make_input_local(e) as InputEventMouseButton).position)


## Toque o clic en un boton (animales o "otra carrera"). Devuelve true si lo uso.
func _tap(p: Vector2) -> bool:
	if p.distance_to(_mute_center()) < 34.0 * _u():
		Sfx.toggle_mute()
		return true
	if main.state == "done" and main.done_t > 1.2:
		if results_btn.has_point(p):
			main.next_stage()
			return true
		if repeat_btn.has_point(p):
			main.restart()
			return true
	var rects := _slot_rects()
	for i in rects.size():
		if (rects[i] as Rect2).grow(6.0 * _u()).has_point(p):
			main.player_choose(i)
			return true
	return false


func _set_joy(v: Vector2) -> void:
	_axis("move_left", "move_right", v.x)
	_axis("move_forward", "move_back", v.y)


func _axis(neg: String, pos: String, val: float) -> void:
	if val < -0.15:
		Input.action_press(neg, minf(-val * 1.15, 1.0))
		Input.action_release(pos)
	elif val > 0.15:
		Input.action_press(pos, minf(val * 1.15, 1.0))
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


# ---------------------------------------------------------------- dibujo
func _text(s: String, pos: Vector2, fs: float, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, outline := 0.0) -> void:
	var isz := maxi(8, int(fs))
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz).x
	var p := pos
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= w
	if outline > 0.0:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, int(outline), INK)
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, isz, col)


func _panel(r: Rect2, col: Color, radius: float, border := 0.0, border_col := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	if border > 0.0:
		sb.set_border_width_all(int(border))
		sb.border_color = border_col
	sb.anti_aliasing = true
	draw_style_box(sb, r)


func _draw() -> void:
	if main == null or main.player == null:
		return
	var u := _u()
	_draw_top(u)
	_draw_mute(u)
	_draw_banner(u)
	_draw_slots(u)
	if touch_mode:
		_draw_touch(u)
	_draw_center(u)
	if main.state == "done" and main.done_t > 1.2:
		_draw_results(u)
	if touch_mode:
		_text(version, Vector2(size.x - 80.0 * u, 26.0 * u) if not _portrait() else Vector2(size.x - 10.0 * u, 84.0 * u), 18.0 * u, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT, 4.0 * u)
	else:
		_text(version, Vector2(size.x - 10.0 * u, size.y - 10.0 * u), 18.0 * u, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT, 4.0 * u)


func _fmt_time(t: float) -> String:
	var m := int(t / 60.0)
	var s := t - m * 60.0
	var ss := "%.1f" % s
	if s < 10.0:
		ss = "0" + ss
	return "%d:%s" % [m, ss]


func _draw_top(u: float) -> void:
	# posicion y tiempo
	var pl: int = main.player_place()
	_text("%dº" % pl, Vector2(22.0 * u, 78.0 * u), 74.0 * u, Color(1.0, 0.9, 0.3), HORIZONTAL_ALIGNMENT_LEFT, 12.0 * u)
	var w := font.get_string_size("%dº" % pl, HORIZONTAL_ALIGNMENT_LEFT, -1, int(74.0 * u)).x
	_text("/ %d" % main.racers.size(), Vector2(30.0 * u + w, 78.0 * u), 34.0 * u, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT, 8.0 * u)
	var t: float = main.player.finish_time if main.player.finished else main.race_time
	_text(_fmt_time(t), Vector2(24.0 * u, 120.0 * u), 32.0 * u, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_LEFT, 8.0 * u)

	# barra de progreso con un punto por corredor
	var bw := size.x * (0.62 if _portrait() else 0.4)
	var x0 := (size.x - bw) * 0.5
	var y := 40.0 * u
	_panel(Rect2(x0 - 14.0 * u, y - 16.0 * u, bw + 28.0 * u, 32.0 * u), Color(0.15, 0.05, 0.35, 0.55), 16.0 * u)
	draw_line(Vector2(x0, y), Vector2(x0 + bw, y), Color(1, 1, 1, 0.6), 4.0 * u)
	for i in range(1, main.level.sections.size()):
		var sx: float = x0 + bw * float(main.level.sections[i]["from"]) / main.level.finish_d
		draw_line(Vector2(sx, y - 7.0 * u), Vector2(sx, y + 7.0 * u), Color(1, 1, 1, 0.5), 2.0 * u)
	for k in 4:   # banderita a cuadros
		draw_rect(Rect2(x0 + bw + (k % 2) * 6.0 * u, y - 10.0 * u + (k / 2) * 6.0 * u, 6.0 * u, 6.0 * u), Color.WHITE if (k + k / 2) % 2 == 0 else Color.BLACK)
	for r in main.racers:
		if r == main.player:
			continue
		var f := clampf(r.dist / main.level.finish_d, 0.0, 1.0)
		draw_circle(Vector2(x0 + bw * f, y), 8.0 * u, r.color)
	var pf := clampf(main.player.dist / main.level.finish_d, 0.0, 1.0)
	draw_circle(Vector2(x0 + bw * pf, y), 12.0 * u, Color.WHITE)
	draw_circle(Vector2(x0 + bw * pf, y), 9.0 * u, main.player.color)
	var title := "ETAPA %d: %s" % [Game.stage + 1, main.level.name]
	if main.level.laps > 1:
		title += "    VUELTA %d / %d" % [main.level.lap_at(main.player.dist), main.level.laps]
	_text(title, Vector2(size.x * 0.5, 82.0 * u), 22.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u)


## Boton de parlante (tecla M).
func _draw_mute(u: float) -> void:
	var c := _mute_center()
	draw_circle(c, 26.0 * u, Color(0.15, 0.05, 0.35, 0.6))
	draw_rect(Rect2(c + Vector2(-14, -5) * u, Vector2(8, 10) * u), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -5) * u, c + Vector2(2, -13) * u, c + Vector2(2, 13) * u, c + Vector2(-7, 5) * u]), Color.WHITE)
	if Sfx.muted:
		draw_line(c + Vector2(6, -6) * u, c + Vector2(17, 6) * u, Color(1.0, 0.4, 0.4), 4.0 * u)
		draw_line(c + Vector2(17, -6) * u, c + Vector2(6, 6) * u, Color(1.0, 0.4, 0.4), 4.0 * u)
	else:
		draw_arc(c + Vector2(3, 0) * u, 6.0 * u, -0.9, 0.9, 10, Color.WHITE, 3.0 * u)
		draw_arc(c + Vector2(3, 0) * u, 12.0 * u, -0.9, 0.9, 12, Color.WHITE, 3.0 * u)


func _draw_banner(u: float) -> void:
	var t: float = main.banner_t
	if t > 4.5 or main.state == "done" or main.player_section <= 0:
		return
	var a := clampf(minf(t * 5.0, (4.5 - t) * 2.0), 0.0, 1.0)
	var sec: Dictionary = main.level.sections[main.player_section]
	var y := 112.0 * u if not _portrait() else 150.0 * u
	var hw := minf(size.x * 0.46, 420.0 * u)
	_panel(Rect2(size.x * 0.5 - hw, y - 6.0 * u, hw * 2.0, 92.0 * u), Color(0.15, 0.05, 0.35, 0.6 * a), 20.0 * u)
	_text(sec["name"], Vector2(size.x * 0.5, y + 40.0 * u), 44.0 * u, Color(1.0, 0.9, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, 10.0 * u * a)
	_text(sec["hint"], Vector2(size.x * 0.5, y + 74.0 * u), 22.0 * u, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u * a)


func _draw_slots(u: float) -> void:
	var rects := _slot_rects()
	var pl = main.player
	var rec_sec: int = main.level.section_at(pl.dist + 8.0)
	var rec: String = main.level.sections[rec_sec]["best"]
	var s: float = (rects[0] as Rect2).size.x
	# energia de vuelo del pajaro
	if pl.stats.get("fly", false):
		var r0: Rect2 = rects[0]
		var bw := minf(570.0 * u, size.x * 0.9)
		var bar := Rect2((size.x - bw) * 0.5, r0.position.y - 26.0 * u, bw, 14.0 * u)
		_panel(bar, Color(0, 0, 0, 0.45), 7.0 * u)
		var f := clampf(pl.stamina / Racer.FLY_TIME, 0.0, 1.0)
		if f > 0.0:
			_panel(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), Color(0.4, 0.85, 1.0), 7.0 * u)
		_text("VUELO", Vector2(bar.position.x + 8.0 * u, bar.position.y - 6.0 * u), 18.0 * u, Color(0.7, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT, 5.0 * u)
	for i in rects.size():
		var kind: String = Animals.ORDER[i]
		var data: Dictionary = Animals.DATA[kind]
		var r: Rect2 = rects[i]
		var active: bool = pl.animal == kind
		if active:
			r = Rect2(r.position - Vector2(0, 10.0 * u), r.size)
		var col: Color = data["color"]
		_panel(r, col.darkened(0.05) if active else col.darkened(0.35), 18.0 * u, 6.0 * u if active else 3.0 * u, Color.WHITE if active else Color(1, 1, 1, 0.35))
		Icons.draw(self, kind, r.position + Vector2(s * 0.5, s * 0.42), s * 0.27)
		_text(data["name"], Vector2(r.position.x + s * 0.5, r.end.y - 9.0 * u), s * 0.17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5.0 * u)
		if not touch_mode:
			_text(str(i + 1), r.position + Vector2(9.0 * u, 24.0 * u), 20.0 * u, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT, 4.0 * u)
		if pl.change_cd > 0.0 and not active:
			var f: float = pl.change_cd / Racer.CHANGE_COOLDOWN
			_panel(Rect2(r.position.x, r.position.y, r.size.x, r.size.y * f), Color(0, 0, 0, 0.45), 18.0 * u)
		if kind == rec and not active and main.state != "done":
			var bc := r.position + Vector2(s - 8.0 * u, 8.0 * u)
			draw_circle(bc, 15.0 * u, Color(1.0, 0.85, 0.2))
			draw_arc(bc, 15.0 * u, 0.0, TAU, 20, Color.WHITE, 3.0 * u)
			_text("!", bc + Vector2(0, 8.0 * u), 24.0 * u, INK, HORIZONTAL_ALIGNMENT_CENTER)
	var info: Dictionary = Animals.DATA[pl.animal]
	var r0b: Rect2 = rects[0]
	if not pl.stats.get("fly", false):
		_text("%s: %s" % [info["name"], info["skill"]], Vector2(size.x * 0.5, r0b.position.y - 20.0 * u), 22.0 * u, Color(1, 1, 1, 0.95), HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u)


func _draw_touch(u: float) -> void:
	var jc := _jump_center()
	var jr := _jump_radius()
	var pressed := jump_index != -1
	draw_circle(jc, jr, Color(1.0, 0.85, 0.25, 0.75 if pressed else 0.5))
	draw_arc(jc, jr, 0.0, TAU, 40, Color(1, 1, 1, 0.9), 4.0 * u)
	var label := "VOLAR" if main.player.stats.get("fly", false) or main.player.stats.has("glide") else "SALTO"
	_text(label, jc + Vector2(0, 10.0 * u), 30.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u)
	var pc := _push_center()
	var pr := _push_radius()
	var ready_p: bool = main.player.push_cd <= 0.0
	draw_circle(pc, pr, Color(1.0, 0.35, 0.5, 0.75 if push_index != -1 else (0.55 if ready_p else 0.25)))
	draw_arc(pc, pr, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - main.player.push_cd / Racer.PUSH_COOLDOWN), 36, Color(1, 1, 1, 0.9), 4.0 * u)
	_text("EMPUJAR", pc + Vector2(0, 7.0 * u), 21.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5.0 * u)
	var c := joy_center if joy_index != -1 else _joy_home()
	var k := joy_pos if joy_index != -1 else c
	var rad := 85.0 * u
	if k.distance_to(c) > rad:
		k = c + (k - c).normalized() * rad
	draw_circle(c, rad, Color(1, 1, 1, 0.16))
	draw_arc(c, rad, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 3.0 * u)
	draw_circle(k, 38.0 * u, Color(1, 1, 1, 0.55))


func _draw_center(u: float) -> void:
	var c := size * 0.5
	if main.state == "countdown":
		var t: float = main.countdown
		var txt := "PREPARADOS" if t > 3.0 else str(int(ceil(t)))
		var pulse := 1.0 + (fmod(t, 1.0)) * 0.25
		_text(txt, Vector2(c.x, c.y - 20.0 * u), (70.0 if t > 3.0 else 150.0) * u * pulse, Color(1.0, 0.9, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 16.0 * u)
		var hint := "Toca un animal abajo para transformarte" if touch_mode else "Elige un animal con las teclas 1-9 (o haz clic abajo)"
		_text(hint, Vector2(c.x, c.y + 50.0 * u), 26.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 7.0 * u)
	elif main.state == "race" and main.race_time < 0.9:
		_text("¡YA!", Vector2(c.x, c.y), 160.0 * u, Color(0.5, 1.0, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 18.0 * u)
	elif main.state == "race" and main.race_time < 7.0 and not touch_mode:
		_text("Mover: WASD / flechas    Saltar: Espacio (pajaro: mantener para volar)    Empujar: F    Animal: 1-9, Q / E    Sonido: M", Vector2(c.x, size.y - 178.0 * u), minf(20.0 * u, size.x / 58.0), Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 5.0 * u)
	if main.state == "done" and main.done_t <= 1.2 and main.player.finished:
		_text("¡LLEGASTE %dº!" % main.player.place, Vector2(c.x, c.y - 40.0 * u), 96.0 * u, Color(1.0, 0.9, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 16.0 * u)


func _draw_results(u: float) -> void:
	var rows: Array = main.ranking
	var w := minf(600.0 * u, size.x * 0.92)
	var row_h := 54.0 * u
	var h := 130.0 * u + row_h * rows.size() + 90.0 * u
	var r := Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.02, 0.25, 0.35))
	_panel(r, Color(0.2, 0.08, 0.45, 0.94), 26.0 * u, 5.0 * u, Color(1.0, 0.85, 0.3))
	var title := "¡GANASTE!" if main.player.place == 1 else ("LLEGASTE %dº" % main.player.place if main.player.finished else "FIN DE LA CARRERA")
	_text(title, Vector2(size.x * 0.5, r.position.y + 72.0 * u), 54.0 * u, Color(1.0, 0.9, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 12.0 * u)
	var y := r.position.y + 120.0 * u
	for i in rows.size():
		var rc = rows[i]
		var ry := y + i * row_h
		if rc == main.player:
			_panel(Rect2(r.position.x + 18.0 * u, ry, w - 36.0 * u, row_h - 6.0 * u), Color(1, 1, 1, 0.14), 12.0 * u)
		_text("%dº" % (i + 1), Vector2(r.position.x + 40.0 * u, ry + 36.0 * u), 30.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5.0 * u)
		Icons.draw(self, rc.animal, Vector2(r.position.x + 120.0 * u, ry + 24.0 * u), 19.0 * u, Kids.DATA[rc.kid_id])
		draw_circle(Vector2(r.position.x + 160.0 * u, ry + 24.0 * u), 9.0 * u, rc.color)
		_text("TÚ" if rc == main.player else rc.racer_name, Vector2(r.position.x + 182.0 * u, ry + 36.0 * u), 30.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5.0 * u)
		var tt := _fmt_time(rc.finish_time) if rc.finished else "corriendo..."
		_text(tt, Vector2(r.end.x - 36.0 * u, ry + 36.0 * u), 26.0 * u, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, 5.0 * u)
	# botones: seguir a la etapa siguiente (principal) y repetir
	var next: bool = main.can_advance()
	var label := "REPETIR"
	if next:
		label = "SIGUIENTE ETAPA" if Game.stage + 1 < Level.COUNT else "VOLVER AL INICIO"
	var bw := (w - 60.0 * u) * (0.62 if next else 0.7)
	var bw2 := (w - 60.0 * u) - bw
	var by := r.end.y - 78.0 * u
	results_btn = Rect2(r.position.x + 24.0 * u, by, bw, 58.0 * u) if next else Rect2(size.x * 0.5 - bw * 0.5, by, bw, 58.0 * u)
	_panel(results_btn, Color(1.0, 0.5, 0.15), 29.0 * u, 4.0 * u, Color.WHITE)
	_text(label, results_btn.get_center() + Vector2(0, 10.0 * u), 28.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u)
	repeat_btn = Rect2()
	if next:
		repeat_btn = Rect2(results_btn.end.x + 12.0 * u, by, bw2, 58.0 * u)
		_panel(repeat_btn, Color(0.45, 0.35, 0.85), 29.0 * u, 4.0 * u, Color.WHITE)
		_text("REPETIR", repeat_btn.get_center() + Vector2(0, 10.0 * u), 26.0 * u, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6.0 * u)
	if not touch_mode:
		_text("Enter: %s    R: repetir" % label.to_lower(), Vector2(size.x * 0.5, r.end.y + 30.0 * u), 20.0 * u, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 4.0 * u)
