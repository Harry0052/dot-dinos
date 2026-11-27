extends Screen
## The dinosaur park: three habitats (more open as more dinosaurs hatch), each
## with the dinosaurs that live there idling about. Tap a dinosaur to make it
## dance and see its name; there you can give it a new name from a list of
## friendly names, or move it to another habitat.

var park: Park
var habitat: String = "meadow"
var view: HabitatView
var _tabs: GridContainer
var _title: Label


class HabitatView extends Control:
	var screen: Variant
	var _t: float = 0.0
	var dancing: Dictionary = {}       # dino id -> seconds left
	var arrived: String = ""

	func _init(p: Variant) -> void:
		screen = p
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _process(d: float) -> void:
		_t += d
		for k in dancing.keys():
			dancing[k] = float(dancing[k]) - d
			if float(dancing[k]) <= 0.0:
				dancing.erase(k)
		queue_redraw()

	func spots() -> Dictionary:
		var p: Park = screen.park
		var ids: Array = p.living_in(screen.habitat)
		var out := {}
		var n := ids.size()
		var cols := 2 if size.x < 520.0 else 3
		var cell := Vector2(size.x / float(cols), (size.y * 0.62) / maxf(1.0, ceil(float(n) / float(cols))))
		var side := minf(cell.x, cell.y) * 0.95
		side = minf(side, size.x * 0.45)
		for i in n:
			var c := i % cols
			var r := i / cols
			var wander := 0.0 if App.reduced_motion() else sin(_t * 0.4 + i * 1.7) * 10.0
			var center := Vector2(cell.x * (c + 0.5) + wander, size.y * 0.36 + cell.y * (r + 0.5))
			out[str(ids[i])] = Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
		return out

	func dino_at(p: Vector2) -> String:
		var sp := spots()
		for id in sp:
			if (sp[id] as Rect2).grow(-8.0).has_point(p):
				return str(id)
		return ""

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var id := dino_at((event as InputEventMouseButton).position)
			if not id.is_empty():
				screen.tap_dino(id)
			accept_event()

	func _draw() -> void:
		var h: Dictionary = screen.habitat_def()
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Color(str(h["sky"])), 24.0)
		var ground := Rect2(0, size.y * 0.42, size.x, size.y * 0.58)
		Draw.rounded_rect(self, ground, Color(str(h["ground"])), 24.0)
		match str(h["id"]):
			"meadow":
				draw_circle(Vector2(size.x * 0.85, size.y * 0.12), 34.0, Color("FFE27A"))
				for i in 9:
					var fp := Vector2(fmod(i * 97.0, size.x - 20) + 10, size.y * 0.47 + fmod(i * 53.0, size.y * 0.45))
					draw_circle(fp, 6.0, [Pal.PINK, Color("FFE27A"), Pal.WHITE][i % 3])
			"lagoon":
				Draw.ellipse(self, Vector2(size.x * 0.5, size.y * 0.5), Vector2(size.x * 0.4, size.y * 0.06), Color("8FD3F0"), 24)
				for i in 3:
					Draw.capsule(self, Vector2(30 + i * 30, size.y * 0.44), Vector2(36 + i * 30, size.y * 0.3), 6.0, Color("3E7A2E"))
			"volcano":
				draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.55, size.y * 0.44), Vector2(size.x * 0.72, size.y * 0.1), Vector2(size.x * 0.82, size.y * 0.1), Vector2(size.x * 0.98, size.y * 0.44)]), Color("8E5A3E"))
				Draw.ellipse(self, Vector2(size.x * 0.77, size.y * 0.1), Vector2(size.x * 0.05, 8), Color("F26B3A"), 12)
		var sp := spots()
		var p: Park = screen.park
		if sp.is_empty() and UI.font_bold != null:
			Draw.text(self, UI.font_bold, Vector2(size.x * 0.5, size.y * 0.66), "No dinosaurs here yet!", UI.fs(22), Pal.INK)
		for id in sp:
			var d := p.dino(str(id))
			var pose := "dance" if dancing.has(id) else ""
			DinoArt.draw(self, d, sp[id], _t + float(str(id).length()), pose, App.reduced_motion())
			if UI.font_bold != null:
				var tag := (sp[id] as Rect2)
				var name := p.name_of(str(id))
				var w := UI.font_bold.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.fs(18)).x + 20.0
				var box := Rect2(Vector2(tag.get_center().x - w * 0.5, tag.end.y - 6), Vector2(w, UI.fs(18) + 10.0))
				Draw.rounded_rect(self, box, Pal.WHITE, 10.0)
				Draw.text(self, UI.font_bold, box.get_center(), name, UI.fs(18), Pal.INK)


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	park = Progress.park(Save.data)
	habitat = str(screen_args.get("show", park.habitats()[0]["id"]))
	if not park.habitat_open(habitat):
		habitat = str(park.habitats()[0]["id"])
	var bg := ColorRect.new()
	bg.color = Pal.CREAM
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 640.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("home", 64.0, "secondary")
	back.name = "HomeButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	_title = UI.fit(UI.title("", 30, Pal.INK))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	view = HabitatView.new(self)
	view.name = "Habitat"
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(view)
	# two to a row: every habitat's name stays big enough to read
	_tabs = GridContainer.new()
	_tabs.columns = 2
	_tabs.add_theme_constant_override("h_separation", 8)
	_tabs.add_theme_constant_override("v_separation", 8)
	_tabs.name = "Habitats"
	col.add_child(_tabs)
	_build_tabs()
	var arrived := str(screen_args.get("new", ""))
	if not arrived.is_empty():
		view.dancing[arrived] = 2.5
		Audio.play("cheer")


func habitat_def() -> Dictionary:
	for h in park.habitats():
		if str(h["id"]) == habitat:
			return h
	return park.habitats()[0]


func _build_tabs() -> void:
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_title.text = str(habitat_def()["name"])
	for h in park.habitats():
		var hid := str(h["id"])
		var open := park.habitat_open(hid)
		var b := UI.button(str(h["name"]).split(" ")[-1], "primary" if hid == habitat else "secondary", "" if open else "lock")
		b.name = "Habitat%sButton" % hid.to_pascal_case()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 64
		b.pressed.connect(func() -> void: show_habitat(hid))
		_tabs.add_child(b)


func show_habitat(hid: String) -> void:
	if not park.habitat_open(hid):
		Audio.play("boop")
		var need := 0
		for h in park.habitats():
			if str(h["id"]) == hid:
				need = int(h["unlock"])
		App.toast("Hatch %d dinosaurs to open this place!" % need)
		return
	Audio.play("tap")
	habitat = hid
	_build_tabs()


func tap_dino(id: String) -> void:
	view.dancing[id] = 2.0
	Audio.play("giggle", 0.0, 0.9 + randf() * 0.25)
	App.haptic(10)
	var m := KitModal.new(park.name_of(id), true, 420.0)
	m.name = "DinoModal"
	var pic := DinoPicture.new(park.dino(id))
	m.add(pic)
	var kind := UI.label("%s is %s." % [park.name_of(id), str(park.dino(id)["kind"])], 20, Pal.INK, true)
	kind.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(kind)
	m.add_button("New name", "primary", "rename", Callable(), "list")
	if park.open_habitats().size() > 1:
		m.add_button("Move home", "secondary", "move", Callable(), "home")
	m.add_button("Back to the park", "secondary", "ok")
	m.closed.connect(func(r: String) -> void:
		if r == "rename":
			_rename(id)
		elif r == "move":
			_move(id))
	App.push_modal(m)


## Names come from a list: tap one. No typing anywhere in a child's game.
func _rename(id: String) -> void:
	var m := KitModal.new("Pick a name", true, 440.0)
	m.name = "NameModal"
	var grid := GridContainer.new()
	grid.name = "Names"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for n in [str(park.dino(id)["name"])] + park.names():
		var b := UI.button(str(n), "secondary")
		b.name = "Name%sButton" % str(n).to_pascal_case()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 56
		var nn := str(n)
		b.pressed.connect(func() -> void:
			park.rename(id, nn)
			Save.flush()
			Audio.play("cheer")
			m.close("named"))
		grid.add_child(b)
	m.add(grid)
	App.push_modal(m)


func _move(id: String) -> void:
	var m := KitModal.new("Where to?", true, 420.0)
	m.name = "MoveModal"
	for h in park.open_habitats():
		m.add_button(str(h["name"]), "primary" if str(h["id"]) != park.home_of(id) else "secondary", "to_" + str(h["id"]), Callable(), "home")
	m.closed.connect(func(r: String) -> void:
		if r.begins_with("to_"):
			park.move_home(id, r.trim_prefix("to_"))
			Save.flush()
			show_habitat(r.trim_prefix("to_"))
			view.dancing[id] = 2.0)
	App.push_modal(m)


class DinoPicture extends Control:
	var dino: Dictionary
	var _t: float = 0.0

	func _init(d: Dictionary) -> void:
		dino = d
		custom_minimum_size = Vector2(0, 200)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y)
		DinoArt.draw(self, dino, Rect2(Vector2((size.x - s) * 0.5, 0), Vector2(s, s)), _t, "dance", App.reduced_motion())


func on_back() -> bool:
	App.go("home", {})
	return true
