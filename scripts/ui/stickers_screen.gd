extends Screen
## The sticker book: a sticker for every dinosaur hatched and every habitat
## opened; the rest wait as grey shapes to find.


class Sticker extends Control:
	var dino: Dictionary
	var got: bool
	var _t: float = 0.0

	func _init(d: Dictionary, p_got: bool) -> void:
		dino = d
		got = p_got
		custom_minimum_size = Vector2(150, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Pal.WHITE if got else Pal.CREAM_DEEP, 22.0)
		var side := minf(size.x, size.y) - 16.0
		var pic := Rect2((size - Vector2(side, side)) * 0.5, Vector2(side, side))
		DinoArt.draw(self, dino, pic, _t, "", true, 0.0, 1.0, not got)
		if got:
			Draw.star(self, r.position + Vector2(20, 20), 14.0, Pal.ORANGE, 6.0)


func _enter() -> void:
	App.set_state("HOME")
	var park := Progress.park(Save.data)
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
	var title := UI.fit(UI.title("Sticker book", 30, Pal.INK))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var body := UI.vbox(10)
	col.add_child(UI.scroll(body))
	var count := UI.label("%d of %d dinosaurs" % [park.collected().size(), park.dinos().size()], 22, Pal.INK, true)
	count.name = "StickerCount"
	body.add_child(count)
	var grid := GridContainer.new()
	grid.name = "Stickers"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for d in park.dinos():
		var st := Sticker.new(d, park.has(str(d["id"])))
		st.name = "Sticker%s" % str(d["id"]).to_pascal_case()
		grid.add_child(st)
	body.add_child(grid)
	body.add_child(UI.label("Places in the park", 22, Pal.INK, true))
	for h in park.habitats():
		var open := park.habitat_open(str(h["id"]))
		var card := UI.card(12.0, Color(str(h["ground"])) if open else Pal.CREAM_DEEP, false)
		card.name = "Place%s" % str(h["id"]).to_pascal_case()
		var l := UI.label(str(h["name"]) if open else "Hatch %d dinosaurs to open" % int(h["unlock"]), 20, Pal.INK, true)
		card.add_child(l)
		body.add_child(card)


func on_back() -> bool:
	App.go("home", {})
	return true
