extends RefCounted
## Iconos 2D de los animales (caritas dibujadas con figuras) para el HUD y la portada.

const BLACK := Color(0.1, 0.07, 0.12)


static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float) -> void:
	match kind:
		"nino":
			ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.95, Color(0.35, 0.2, 0.1))
			ci.draw_circle(c + Vector2(0, r * 0.12), r * 0.82, Color(1.0, 0.82, 0.66))
			_ellipse(ci, c + Vector2(0, -r * 0.62), Vector2(r * 0.85, r * 0.42), 0.0, Color(1.0, 0.5, 0.12))
			ci.draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.42), Vector2(r * 1.05, r * 0.16)), Color(1.0, 0.5, 0.12))
			_eyes(ci, c + Vector2(0, r * 0.08), r)
			ci.draw_arc(c + Vector2(0, r * 0.32), r * 0.28, 0.35, PI - 0.35, 12, Color(0.45, 0.15, 0.1), maxf(2.0, r * 0.09))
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
