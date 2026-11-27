class_name DinoArt
extends RefCounted
## The dinosaurs, drawn from their outlines: a filled body in the dinosaur's
## colour with a lighter belly, an eye, a smile and a few spots, inside a
## square `rect`. `pose` animates them: bob, hop, wag, stomp, sway, flap or
## dance; `spin` (0..1) turns them round like a toy on a turntable (the
## reveal's 3D moment).


static func points(dino: Dictionary, rect: Rect2, squash: Vector2 = Vector2.ONE, pivot: Vector2 = Vector2(50, 92)) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in dino["outline"]:
		var v := Vector2(float(p[0]), float(p[1]))
		v = pivot + (v - pivot) * squash
		out.append(rect.position + v * rect.size.x / 100.0)
	return out


static func to_px(rect: Rect2, v: Vector2, squash: Vector2 = Vector2.ONE, pivot: Vector2 = Vector2(50, 92)) -> Vector2:
	return rect.position + (pivot + (v - pivot) * squash) * rect.size.x / 100.0


## The pose at time t: how the body squashes, and how far it lifts.
static func pose_at(kind: String, t: float, calm: bool) -> Dictionary:
	if calm:
		return {"squash": Vector2.ONE, "lift": 0.0}
	match kind:
		"hop":
			var h := absf(sin(t * 3.2))
			return {"squash": Vector2(1.0 - 0.05 * (1.0 - h), 1.0 + 0.05 * (1.0 - h)), "lift": h * 8.0}
		"wag", "sway":
			return {"squash": Vector2(1.0 + 0.03 * sin(t * 2.4), 1.0 - 0.02 * sin(t * 2.4)), "lift": 0.0}
		"stomp":
			var st := maxf(0.0, sin(t * 4.0))
			return {"squash": Vector2(1.0 + 0.06 * st, 1.0 - 0.06 * st), "lift": 0.0}
		"flap":
			return {"squash": Vector2(1.0, 1.0 + 0.06 * sin(t * 6.0)), "lift": 6.0 + sin(t * 3.0) * 6.0}
		"dance":
			var d := sin(t * 7.0)
			return {"squash": Vector2(1.0 + 0.08 * d, 1.0 - 0.08 * d), "lift": absf(sin(t * 3.5)) * 14.0}
		_:
			return {"squash": Vector2(1.0, 1.0 + 0.02 * sin(t * 2.0)), "lift": 0.0}


static func draw(ci: CanvasItem, dino: Dictionary, rect: Rect2, t: float = 0.0, pose: String = "", calm: bool = false, spin: float = 0.0, alpha: float = 1.0, grey: bool = false) -> void:
	var ps := pose_at(pose if not pose.is_empty() else str(dino.get("idle", "bob")), t, calm)
	var squash: Vector2 = ps["squash"]
	# the turntable: the width folds through zero and back
	if spin > 0.0:
		squash.x *= cos(spin * TAU)
	var r := Rect2(rect.position - Vector2(0, float(ps["lift"]) * rect.size.x / 260.0), rect.size)
	var col := Color(str(dino["color"]))
	if grey:
		col = Color("C9C4BA")
	col.a = alpha
	var flipped := squash.x < 0.0
	# a soft shadow on the ground
	Draw.ellipse(ci, rect.position + Vector2(50, 93) * rect.size.x / 100.0, Vector2(32, 4) * rect.size.x / 100.0, Color(0, 0, 0, 0.12 * alpha), 20)
	var pts := points(dino, r, squash)
	if pts.size() >= 3:
		ci.draw_colored_polygon(pts, col)
		var outline := pts.duplicate()
		outline.append(pts[0])
		ci.draw_polyline(outline, Draw.alpha(Draw.darken(col, 0.3), alpha), maxf(2.0, rect.size.x / 70.0), true)
	if grey:
		return
	# a lighter belly, a few spots, the eye and a smile (on the side we are looking at)
	var belly := to_px(r, Vector2(50, 70), squash)
	Draw.ellipse(ci, belly, Vector2(18 * absf(squash.x), 7) * rect.size.x / 100.0, Draw.alpha(Draw.lighten(col, 0.25), alpha), 20)
	for sp in [Vector2(36, 58), Vector2(46, 54), Vector2(58, 57)]:
		ci.draw_circle(to_px(r, sp, squash), rect.size.x / 70.0, Draw.alpha(Draw.darken(col, 0.12), alpha))
	if absf(squash.x) > 0.25:
		var e: Array = dino["eye"]
		var ep := to_px(r, Vector2(float(e[0]), float(e[1])), squash)
		var er := rect.size.x / 30.0
		ci.draw_circle(ep, er, Draw.alpha(Pal.WHITE, alpha))
		var look := Vector2(er * 0.25 * (-1.0 if flipped else 1.0), 0)
		var blink := not calm and fmod(t + float(e[0]), 3.7) < 0.12
		if blink:
			ci.draw_line(ep - Vector2(er, 0), ep + Vector2(er, 0), Draw.alpha(Pal.INK, alpha), maxf(1.5, er * 0.35))
		else:
			ci.draw_circle(ep + look, er * 0.55, Draw.alpha(Pal.INK, alpha))
			ci.draw_circle(ep + look + Vector2(-er * 0.2, -er * 0.25), er * 0.18, Draw.alpha(Pal.WHITE, alpha))
		# a rosy cheek and a smile just below the eye
		var cheek := ep + Vector2(er * 1.4 * (-1.0 if flipped else 1.0), er * 1.6)
		ci.draw_circle(cheek, er * 0.6, Draw.alpha(Color("F5A3B5"), 0.7 * alpha))
		Draw.arc(ci, ep + Vector2(er * 0.6 * (-1.0 if flipped else 1.0), er * 1.4), er * 0.9, 0.3, PI - 0.3, Draw.alpha(Pal.INK, alpha), maxf(1.5, er * 0.3))
	_extras(ci, dino, r, squash, col, alpha)


## A few species touches: plates, horns, a crest, wing bones, a tail club.
static func _extras(ci: CanvasItem, dino: Dictionary, r: Rect2, squash: Vector2, col: Color, alpha: float) -> void:
	var dark := Draw.alpha(Draw.darken(col, 0.25), alpha)
	match str(dino["id"]):
		"spike":
			for p in [Vector2(26, 38), Vector2(40, 30), Vector2(56, 28), Vector2(68, 34)]:
				ci.draw_circle(to_px(r, p + Vector2(0, 5), squash), r.size.x / 45.0, Draw.alpha(Color("F7D08A"), alpha))
		"trio":
			ci.draw_line(to_px(r, Vector2(88, 48), squash), to_px(r, Vector2(98, 40), squash), Draw.alpha(Pal.CREAM, alpha), r.size.x / 60.0)
		"tank":
			for x in [30, 42, 54, 66]:
				ci.draw_circle(to_px(r, Vector2(x, 52), squash), r.size.x / 50.0, dark)
		"zoom":
			ci.draw_line(to_px(r, Vector2(62, 40), squash), to_px(r, Vector2(92, 60), squash), dark, r.size.x / 120.0)
			ci.draw_line(to_px(r, Vector2(40, 40), squash), to_px(r, Vector2(10, 62), squash), dark, r.size.x / 120.0)
		"honk":
			ci.draw_line(to_px(r, Vector2(56, 24), squash), to_px(r, Vector2(40, 16), squash), Draw.alpha(Draw.lighten(col, 0.3), alpha), r.size.x / 70.0)


## A picture still being drawn: the numbered dots and the lines between those joined.
static func dots_preview(ci: CanvasItem, dino: Dictionary, rect: Rect2, reached: int, line_col: Color) -> void:
	var dots: Array = dino["dots"]
	var px := func(i: int) -> Vector2: return rect.position + Vector2(float(dots[i][0]), float(dots[i][1])) * rect.size.x / 100.0
	for i in range(1, mini(reached, dots.size())):
		ci.draw_line(px.call(i - 1), px.call(i), line_col, maxf(2.0, rect.size.x / 50.0), true)
	for i in dots.size():
		ci.draw_circle(px.call(i), maxf(2.5, rect.size.x / 32.0), Pal.INK_SOFT if i >= reached else line_col)
