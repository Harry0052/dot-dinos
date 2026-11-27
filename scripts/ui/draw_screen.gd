extends Screen
## The drawing canvas: big numbered dots, the next one glowing, and a thick
## line that follows the finger from the last dot joined. Drag (or tap) from
## dot to dot. A wrong dot wobbles and the right one glows brighter - nothing
## is undone. The last dot closes the outline and the dinosaur hatches: it
## fills with colour, spins round, dances (any tap moves on), then chooses a
## home in the park. Every dot joined is saved at once (blueprint T03).

var park: Park
var board: DotBoard
var dino_id: String = ""
var canvas: Canvas
var revealing: bool = false
var reveal_t: float = 0.0
var hatched: Dictionary = {}

var _next: Label
var _leaving: bool = false
var _coach: Coach


## The square where the dots are.
class Canvas extends Control:
	var screen: Variant
	var finger: Vector2 = Vector2.ZERO
	var dragging: bool = false
	var wobble: Dictionary = {}     # dot index -> seconds left
	var _t: float = 0.0
	var _burst: Array = []

	func _init(p_screen: Variant) -> void:
		screen = p_screen
		mouse_filter = Control.MOUSE_FILTER_STOP

	func side() -> float:
		return minf(size.x, size.y)

	func origin() -> Vector2:
		return (size - Vector2(side(), side())) * 0.5

	func local(p: Vector2) -> Vector2:
		return p - origin()

	func _process(d: float) -> void:
		_t += d
		for k in wobble.keys():
			wobble[k] = float(wobble[k]) - d
			if float(wobble[k]) <= 0.0:
				wobble.erase(k)
		for b in _burst:
			b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * d
			b["v"] = (b["v"] as Vector2) + Vector2(0, 260) * d
			b["life"] = float(b["life"]) - d
		_burst = _burst.filter(func(b: Dictionary) -> bool: return float(b["life"]) > 0.0)
		queue_redraw()

	func confetti(at: Vector2) -> void:
		if App.reduced_motion():
			return
		for i in 28:
			var a := randf() * TAU
			_burst.append({"p": at, "v": Vector2(cos(a), sin(a) - 1.2) * randf_range(120, 300), "life": randf_range(0.8, 1.4), "c": [Pal.ORANGE, Pal.SKY, Pal.GRASS, Pal.PINK][i % 4]})

	func _gui_input(event: InputEvent) -> void:
		if screen.revealing:
			if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
				screen.skip_reveal()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var e := event as InputEventMouseButton
			if e.pressed:
				dragging = true
				finger = e.position
				screen.finger_at(local(e.position))
			else:
				dragging = false
				screen.finger_up(local(e.position))
			accept_event()
		elif event is InputEventMouseMotion and dragging:
			finger = (event as InputEventMouseMotion).position
			screen.finger_at(local(finger))
			accept_event()

	func _draw() -> void:
		var b: DotBoard = screen.board
		var s := side()
		var o := origin()
		var col := Color(str(b.def["color"]))
		Draw.rounded_rect(self, Rect2(o, Vector2(s, s)), Pal.WHITE, 24.0)
		Draw.rounded_outline(self, Rect2(o, Vector2(s, s)), Pal.CREAM_DEEP, 24.0, 3.0)
		if screen.revealing or b.complete():
			_draw_reveal(o, s)
			for bt in _burst:
				draw_circle(bt["p"], 5.0, Draw.alpha(bt["c"], clampf(float(bt["life"]), 0.0, 1.0)))
			return
		var r := b.radius(s)
		var width := maxf(8.0, s / 40.0)
		# the lines joined so far
		for i in range(1, b.reached()):
			draw_line(o + b.dot(i - 1, s), o + b.dot(i, s), col, width, true)
			draw_circle(o + b.dot(i, s), width * 0.5, col)
		# the live line to the finger
		if dragging:
			draw_line(o + b.dot(b.reached() - 1, s), finger, Draw.alpha(col, 0.55), width, true)
		# the dots, numbered
		for i in b.count():
			var p := o + b.dot(i, s)
			if wobble.has(i):
				p.x += sin(_t * 40.0) * 5.0 * float(wobble[i])
			var joined := i < b.reached()
			var is_next := i == b.reached()
			if is_next:
				var pulse := 1.0 if App.reduced_motion() else 1.0 + 0.12 * sin(_t * 5.0)
				var strong := 1.8 if wobble.size() > 0 else 1.0
				Draw.glow(self, p, r * 2.4 * pulse * strong, Draw.alpha(Pal.ORANGE, 0.45), 18)
				Draw.ring(self, p, r * 1.35 * pulse, Pal.ORANGE_DEEP, 4.0)
			draw_circle(p, r, col if joined else (Pal.ORANGE if is_next else Pal.SKY_DEEP))
			Draw.ring(self, p, r, Pal.WHITE, 3.0)
			if UI.font_bold != null:
				Draw.text(self, UI.font_bold, p + Vector2(0, 1), str(i + 1), int(r * 1.15), Pal.INK if is_next else Pal.WHITE)
		for bt in _burst:
			draw_circle(bt["p"], 5.0, Draw.alpha(bt["c"], clampf(float(bt["life"]), 0.0, 1.0)))

	func _draw_reveal(o: Vector2, s: float) -> void:
		var b: DotBoard = screen.board
		var k := 1.0 if not screen.revealing else clampf(float(screen.reveal_t) / float(screen.reveal_secs()), 0.0, 1.0)
		# the same square the dots sit in: the outline turns into the dinosaur exactly where it was drawn
		var rect := Rect2(o + Vector2.ONE * s * DotBoard.INSET, Vector2.ONE * s * (1.0 - 2.0 * DotBoard.INSET))
		# 1: the closed outline of dots fades into the coloured dinosaur; 2: it spins round; 3: it dances
		var fill := clampf(k / 0.3, 0.0, 1.0)
		var spin := clampf((k - 0.3) / 0.3, 0.0, 1.0) if not App.reduced_motion() else 0.0
		var pose := "dance" if k > 0.6 or not screen.revealing else ""
		if fill < 1.0:
			var col := Color(str(b.def["color"]))
			for i in b.count():
				draw_line(o + b.dot(i, s), o + b.dot((i + 1) % b.count(), s), Draw.alpha(col, 1.0 - fill), maxf(8.0, s / 40.0), true)
		DinoArt.draw(self, b.def, rect, _t, pose, App.reduced_motion(), spin, fill)


func _enter() -> void:
	park = Progress.park(Save.data)
	dino_id = str(screen_args.get("dino", ""))
	if park.dino(dino_id).is_empty():
		dino_id = str(park.dinos()[0]["id"])
	board = park.board(dino_id)
	# a finished picture can always be drawn again, for fun (its dinosaur stays collected)
	if board.complete():
		board.restart()
	Save.flush()
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	var bg := ColorRect.new()
	bg.color = Pal.SKY_PALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("back", 64.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: leave_to("select"))
	head.add_child(back)
	var badge := UI.card(10.0, Pal.WHITE, false)
	badge.name = "NextBadge"
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next = UI.label("", 28, Pal.INK, true)
	_next.name = "NextLabel"
	badge.add_child(_next)
	head.add_child(badge)
	canvas = Canvas.new(self)
	canvas.name = "Canvas"
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(canvas)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 20.0
	_coach.bubble_color = Pal.WHITE
	_coach.text_color = Pal.INK
	add_child(_coach)
	_refresh()


func reveal_secs() -> float:
	return 0.6 if App.reduced_motion() else float(park.db["tuning"]["reveal_secs"])


func _refresh() -> void:
	if revealing or board.complete():
		_next.text = "It's %s!" % park.name_of(dino_id) if park.has(dino_id) else "It's %s!" % str(board.def["name"])
	else:
		_next.text = "Next: %d" % board.next_number()


# ---- fingers -----------------------------------------------------------------------------------------------
var _last_finger: Vector2 = Vector2.INF


## The finger along its whole path since the last event, so a quick drag over several dots joins each in turn.
func finger_at(p: Vector2) -> void:
	if _leaving:
		return
	var from := p if _last_finger == Vector2.INF else _last_finger
	_last_finger = p
	var steps := maxi(1, int(from.distance_to(p) / 6.0))
	var n := 0
	for i in steps:
		n += board.touch(from.lerp(p, float(i + 1) / float(steps)), canvas.side())
	if n > 0:
		_on_events()


func finger_up(p: Vector2) -> void:
	_last_finger = Vector2.INF
	if _leaving:
		return
	if board.release(p, canvas.side()) == "wrong":
		_on_events()


func _on_events() -> void:
	for e in board.events:
		match str(e["type"]):
			"dot":
				# a rising note for every dot: a sound cue for counting, no voice
				Audio.play("dot", 0.0, 1.0 + 0.04 * float(int(e["number"]) % 12))
				App.haptic(8)
			"wrong":
				Audio.play("boop")
				canvas.wobble[int(e["number"]) - 1] = 0.5
				canvas.wobble[board.reached()] = 0.8
				_next.text = "Try %d!" % int(e["next"])
			"complete":
				_complete()
	var wrong := board.events.any(func(e: Dictionary) -> bool: return str(e["type"]) == "wrong")
	board.events.clear()
	if not revealing and not wrong:
		_refresh()
	Save.flush()


func _complete() -> void:
	canvas.dragging = false
	hatched = park.finish(dino_id)
	park.events.clear()
	if App.state == "TUTORIAL":
		Save.data["tutorial_complete"] = true
		App.set_state("PLAYING")
	Save.flush()
	Audio.play("hatch")
	App.haptic(30)
	revealing = true
	reveal_t = 0.0
	canvas.confetti(canvas.origin() + Vector2(canvas.side(), canvas.side()) * 0.5)
	_refresh()


func _process(delta: float) -> void:
	if revealing:
		reveal_t += delta
		if reveal_t >= reveal_secs():
			_end_reveal()
	_update_coach()


## Any tap during the reveal moves straight on to choosing a home.
func skip_reveal() -> void:
	if revealing:
		reveal_t = reveal_secs()
		_end_reveal()


func _end_reveal() -> void:
	if not revealing:
		return
	revealing = false
	Audio.play("cheer")
	var m := KitModal.new("%s hatched!" % park.name_of(dino_id) if bool(hatched.get("new", false)) else "Well drawn!", false, 420.0)
	m.name = "HomeModal"
	if bool(hatched.get("new", false)):
		m.add(_wrap("Where should %s live?" % park.name_of(dino_id), 22))
		for h in park.open_habitats():
			m.add_button(str(h["name"]), "primary" if h == park.open_habitats()[0] else "secondary", "home_" + str(h["id"]), Callable(), "home")
		for hid in hatched.get("opened", []):
			m.add(_wrap("New place in the park: %s!" % str(_habitat(str(hid))["name"]), 18))
	else:
		m.add(_wrap("%s is already in the park." % park.name_of(dino_id), 20))
		m.add_button("Visit the park", "primary", "park", Callable(), "home")
		m.add_button("More pictures", "secondary", "pictures", Callable(), "grid")
	m.closed.connect(func(r: String) -> void:
		if r.begins_with("home_"):
			park.move_home(dino_id, r.trim_prefix("home_"))
			Save.flush()
			leave_to("park", {"show": r.trim_prefix("home_"), "new": dino_id})
		elif r == "park":
			leave_to("park", {"show": park.home_of(dino_id)})
		else:
			leave_to("select"))
	App.push_modal(m)


func _habitat(hid: String) -> Dictionary:
	for h in park.habitats():
		if str(h["id"]) == hid:
			return h
	return {}


func _wrap(text: String, px: float) -> Label:
	var l := UI.label(text, px, Pal.INK, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ---- the guide: the first picture -------------------------------------------------------------------------------
func _update_coach() -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0 or revealing or board.complete():
		_coach.hide_hint()
		return
	if board.reached() >= 3:
		_coach.hide_hint()
		return
	var p := canvas.get_global_rect().position + canvas.origin() + board.dot(board.reached(), canvas.side())
	var from := canvas.get_global_rect().position + canvas.origin() + board.dot(board.reached() - 1, canvas.side())
	_coach.gap = 50.0
	_coach.path_to = p
	_coach.show_hint("Drag from dot to dot!", from, "path", "above")


func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go(screen, args)


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	if revealing:
		skip_reveal()
		return true
	leave_to("select")
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if canvas != null:
			canvas.dragging = false
		if Save != null and park != null:
			Save.flush()
