extends RefCounted
## Iconos 2D de los animales (caritas dibujadas con figuras) para el HUD y la portada.

const Kids := preload("res://scripts/actors/kids.gd")
const BLACK := Color(0.1, 0.07, 0.12)
const SKIN := Color(1.0, 0.8, 0.66)


## style: diseño del niño (kids.gd) para el icono "nino"; vacio = el del jugador.
static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float, style: Dictionary = {}) -> void:
	match kind:
		"nino":
			_kid(ci, c, r, style if not style.is_empty() else Kids.DATA[Kids.PLAYER])
		"perro":
			ci.draw_circle(c, r * 0.8, Color(0.82, 0.6, 0.35))
			_ellipse(ci, c + Vector2(-r * 0.78, r * 0.05), Vector2(r * 0.28, r * 0.6), 0.35, Color(0.45, 0.27, 0.12))
			_ellipse(ci, c + Vector2(r * 0.78, r * 0.05), Vector2(r * 0.28, r * 0.6), -0.35, Color(0.45, 0.27, 0.12))
			_ellipse(ci, c + Vector2(0, r * 0.4), Vector2(r * 0.42, r * 0.3), 0.0, Color(0.97, 0.88, 0.72))
			ci.draw_circle(c + Vector2(0, r * 0.26), r * 0.14, BLACK)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.1, r * 0.55), Vector2(r * 0.2, r * 0.22)), Color(1.0, 0.45, 0.55))
			_eyes(ci, c + Vector2(0, -r * 0.12), r)
		"gato":
			var oc := Color(1.0, 0.62, 0.25)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.78 * s, -r * 0.1), c + Vector2(r * 0.62 * s, -r * 1.0), c + Vector2(r * 0.12 * s, -r * 0.6)]), oc)
			ci.draw_circle(c, r * 0.8, oc)
			for k in [-1.0, 0.0, 1.0]:
				ci.draw_line(c + Vector2(r * 0.22 * k, -r * 0.78), c + Vector2(r * 0.18 * k, -r * 0.45), oc.darkened(0.35), maxf(2.0, r * 0.08))
			_eyes(ci, c + Vector2(0, -r * 0.05), r, Color(0.2, 0.55, 0.15))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.1, r * 0.2), c + Vector2(r * 0.1, r * 0.2), c + Vector2(0, r * 0.32)]), Color(1.0, 0.5, 0.6))
			for s in [-1.0, 1.0]:
				for k in [-1.0, 1.0]:
					ci.draw_line(c + Vector2(r * 0.25 * s, r * 0.32), c + Vector2(r * 0.95 * s, r * (0.25 + 0.14 * k)), Color(1, 1, 1, 0.9), maxf(1.0, r * 0.04))
		"mono":
			var bc := Color(0.5, 0.32, 0.18)
			var fc := Color(0.95, 0.78, 0.6)
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(r * 0.82 * s, 0), r * 0.3, bc)
				ci.draw_circle(c + Vector2(r * 0.82 * s, 0), r * 0.17, fc)
			ci.draw_circle(c, r * 0.78, bc)
			_ellipse(ci, c + Vector2(0, r * 0.18), Vector2(r * 0.58, r * 0.48), 0.0, fc)
			_ellipse(ci, c + Vector2(0, -r * 0.18), Vector2(r * 0.5, r * 0.25), 0.0, fc)
			_eyes(ci, c + Vector2(0, -r * 0.15), r)
			ci.draw_circle(c + Vector2(-r * 0.08, r * 0.2), r * 0.05, BLACK)
			ci.draw_circle(c + Vector2(r * 0.08, r * 0.2), r * 0.05, BLACK)
			ci.draw_arc(c + Vector2(0, r * 0.3), r * 0.22, 0.4, PI - 0.4, 10, Color(0.45, 0.2, 0.15), maxf(2.0, r * 0.07))
		"pajaro":
			var bl := Color(0.3, 0.6, 1.0)
			for k in 3:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.3 + k * r * 0.22, -r * 0.6), c + Vector2(-r * 0.12 + k * r * 0.22, -r * 0.6), c + Vector2(-r * 0.3 + k * r * 0.3, -r * 1.05)]), Color(1.0, 0.5, 0.12))
			ci.draw_circle(c, r * 0.8, bl)
			_ellipse(ci, c + Vector2(0, r * 0.35), Vector2(r * 0.5, r * 0.38), 0.0, Color(1.0, 0.95, 0.75))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.22, r * 0.05), c + Vector2(r * 0.22, r * 0.05), c + Vector2(0, r * 0.42)]), Color(1.0, 0.62, 0.1))
			_eyes(ci, c + Vector2(0, -r * 0.2), r)

		"ciervo":
			var dc := Color(0.75, 0.45, 0.25)
			var hc := Color(0.93, 0.82, 0.6)
			var lw := maxf(2.0, r * 0.1)
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(r * 0.25 * s, -r * 0.5), c + Vector2(r * 0.55 * s, -r * 1.1), hc, lw)
				ci.draw_line(c + Vector2(r * 0.4 * s, -r * 0.8), c + Vector2(r * 0.78 * s, -r * 0.88), hc, lw)
				_ellipse(ci, c + Vector2(r * 0.78 * s, -r * 0.3), Vector2(r * 0.32, r * 0.16), -0.4 * s, dc)
			_ellipse(ci, c, Vector2(r * 0.66, r * 0.78), 0.0, dc)
			_ellipse(ci, c + Vector2(0, r * 0.45), Vector2(r * 0.4, r * 0.34), 0.0, Color(0.97, 0.88, 0.72))
			ci.draw_circle(c + Vector2(0, r * 0.35), r * 0.13, BLACK)
			_eyes(ci, c + Vector2(0, -r * 0.1), r)
		"leopardo":
			var lc := Color(0.96, 0.74, 0.3)
			var sc := Color(0.32, 0.18, 0.08)
			for s in [-1.0, 1.0]:
				ci.draw_circle(c + Vector2(r * 0.58 * s, -r * 0.62), r * 0.27, lc)
				ci.draw_circle(c + Vector2(r * 0.58 * s, -r * 0.62), r * 0.13, sc)
			ci.draw_circle(c, r * 0.8, lc)
			for q in [Vector2(0, -0.6), Vector2(-0.28, -0.5), Vector2(0.28, -0.5), Vector2(-0.62, -0.1), Vector2(0.62, -0.1), Vector2(-0.6, 0.2), Vector2(0.6, 0.2)]:
				ci.draw_circle(c + q * r, r * 0.08, sc)
			_ellipse(ci, c + Vector2(0, r * 0.38), Vector2(r * 0.42, r * 0.3), 0.0, Color(1.0, 0.94, 0.82))
			ci.draw_circle(c + Vector2(0, r * 0.24), r * 0.12, BLACK)
			_eyes(ci, c + Vector2(0, -r * 0.12), r, Color(0.15, 0.4, 0.2))
		"pinguino":
			ci.draw_circle(c, r * 0.82, Color(0.13, 0.17, 0.3))
			for s in [-1.0, 1.0]:
				_ellipse(ci, c + Vector2(r * 0.28 * s, r * 0.02), Vector2(r * 0.33, r * 0.42), 0.0, Color(1, 1, 1))
			_ellipse(ci, c + Vector2(0, r * 0.4), Vector2(r * 0.52, r * 0.34), 0.0, Color(1, 1, 1))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.2, r * 0.1), c + Vector2(r * 0.2, r * 0.1), c + Vector2(0, r * 0.4)]), Color(1.0, 0.6, 0.12))
			_eyes(ci, c + Vector2(0, -r * 0.08), r)
		"buho":
			var wc := Color(0.55, 0.42, 0.66)
			for s in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.75 * s, -r * 0.25), c + Vector2(r * 0.68 * s, -r * 1.05), c + Vector2(r * 0.2 * s, -r * 0.7)]), wc.darkened(0.2))
			ci.draw_circle(c, r * 0.82, wc)
			for s in [-1.0, 1.0]:
				var ec := c + Vector2(r * 0.34 * s, -r * 0.08)
				ci.draw_circle(ec, r * 0.36, Color(0.98, 0.9, 0.75))
				ci.draw_circle(ec, r * 0.25, Color(1.0, 0.78, 0.15))
				ci.draw_circle(ec, r * 0.14, BLACK)
				ci.draw_circle(ec + Vector2(r * 0.04, -r * 0.05), r * 0.05, Color(1, 1, 1))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.12, r * 0.18), c + Vector2(r * 0.12, r * 0.18), c + Vector2(0, r * 0.45)]), Color(1.0, 0.62, 0.1))


static func _eyes(ci: CanvasItem, c: Vector2, r: float, col := BLACK) -> void:
	for s in [-1.0, 1.0]:
		var e := c + Vector2(r * 0.3 * s, 0)
		ci.draw_circle(e, r * 0.14, col)
		ci.draw_circle(e + Vector2(r * 0.04, -r * 0.05), r * 0.05, Color(1, 1, 1))


static func _ellipse(ci: CanvasItem, c: Vector2, rad: Vector2, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * float(i) / 20.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y).rotated(rot))
	ci.draw_colored_polygon(pts, col)


## Carita del niño segun su diseño: pelo/capucha/gorro, ojos azules grandes, lentes y cuello del poleron.
static func _kid(ci: CanvasItem, c: Vector2, r: float, k: Dictionary) -> void:
	var hair: Color = k["hair"]
	var acc: Color = k["accent"]
	var top: Color = k["top"]
	var style: String = k["hair_style"]
	_ellipse(ci, c + Vector2(0, r * 0.95), Vector2(r * 0.75, r * 0.32), 0.0, top)              # cuello del poleron
	match style:
		"hood":
			ci.draw_circle(c + Vector2(0, -r * 0.05), r * 1.0, acc)
		"ponytail":
			_ellipse(ci, c + Vector2(r * 0.85, -r * 0.2), Vector2(r * 0.28, r * 0.5), -0.5, hair)
			ci.draw_circle(c + Vector2(r * 0.68, -r * 0.55), r * 0.1, acc)
			ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.88, hair)
		"pigtails":
			for s in [-1.0, 1.0]:
				_ellipse(ci, c + Vector2(r * 0.88 * s, r * 0.2), Vector2(r * 0.24, r * 0.42), 0.0, hair)
				ci.draw_circle(c + Vector2(r * 0.78 * s, -r * 0.18), r * 0.09, acc)
			ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.88, hair)
		"messy":
			for i in 6:
				var a := -2.4 + i * 0.32
				var base := c + Vector2(cos(a), sin(a)) * r * 0.7
				ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-r * 0.15, 0).rotated(a + PI / 2), base + Vector2(r * 0.15, 0).rotated(a + PI / 2), c + Vector2(cos(a), sin(a)) * r * 1.12]), hair)
			ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.86, hair)
		_:
			ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.86, hair)
	ci.draw_circle(c + Vector2(0, r * 0.12), r * 0.72, SKIN)                                     # cara
	if style == "beanie":
		ci.draw_circle(c + Vector2(0, -r * 0.32), r * 0.8, acc)
		ci.draw_rect(Rect2(c + Vector2(-r * 0.84, -r * 0.42), Vector2(r * 1.68, r * 0.26)), acc.darkened(0.15))
	else:
		for i in 4:   # flequillo
			ci.draw_circle(c + Vector2(-r * 0.42 + i * r * 0.28, -r * 0.4), r * 0.2, hair)
	if style == "hood":
		ci.draw_arc(c + Vector2(0, r * 0.08), r * 0.78, 0.0, TAU, 28, acc.darkened(0.1), r * 0.14)
	for s in [-1.0, 1.0]:   # ojos azules grandes
		var e := c + Vector2(r * 0.28 * s, r * 0.12)
		_ellipse(ci, e, Vector2(r * 0.15, r * 0.19), 0.0, Color(0.12, 0.08, 0.1))
		_ellipse(ci, e + Vector2(0, r * 0.02), Vector2(r * 0.12, r * 0.15), 0.0, Color(0.2, 0.5, 0.95))
		ci.draw_circle(e + Vector2(0, r * 0.03), r * 0.06, BLACK)
		ci.draw_circle(e + Vector2(r * 0.05 * s, -r * 0.06), r * 0.045, Color(1, 1, 1))
		ci.draw_circle(c + Vector2(r * 0.45 * s, r * 0.4), r * 0.08, Color(1.0, 0.62, 0.6, 0.8))
	ci.draw_line(c + Vector2(-r * 0.08, r * 0.5), c + Vector2(r * 0.08, r * 0.5), Color(0.5, 0.22, 0.18), maxf(1.5, r * 0.06))
	if k["glasses"]:
		for s in [-1.0, 1.0]:
			ci.draw_arc(c + Vector2(r * 0.28 * s, r * 0.12), r * 0.25, 0.0, TAU, 24, BLACK, maxf(2.0, r * 0.08))
		ci.draw_line(c + Vector2(-r * 0.04, r * 0.08), c + Vector2(r * 0.04, r * 0.08), BLACK, maxf(2.0, r * 0.07))
