extends Screen
## Picture select: every picture as a big card - its dots (and the lines
## joined so far), or the dinosaur itself once hatched - with how many dots it
## has. All of them are open: no locks, no stars, no pressure.

var park: Park


class PictureCard extends Button:
	var dino: Dictionary
	var park: Park
	var _t: float = 0.0

	func _init(p_park: Park, d: Dictionary) -> void:
		park = p_park
		dino = d
		custom_minimum_size = Vector2(150, 190)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flat = true
		focus_mode = Control.FOCUS_NONE

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var have := park.has(str(dino["id"]))
		Draw.rounded_rect(self, r, Pal.WHITE, 20.0)
		Draw.rounded_outline(self, r, Pal.ORANGE if have else Pal.CREAM_DEEP, 20.0, 4.0)
		var side := minf(r.size.x - 20.0, r.size.y - 56.0)
		var pic := Rect2(Vector2((r.size.x - side) * 0.5, 10), Vector2(side, side))
		if have:
			DinoArt.draw(self, dino, pic, _t, "", App.reduced_motion())
		else:
			var reached := 1
			if (park.s["progress"] as Dictionary).has(str(dino["id"])):
				reached = int(park.s["progress"][str(dino["id"])]["reached"])
			DinoArt.dots_preview(self, dino, pic, reached, Color(str(dino["color"])))
		if UI.font_bold != null:
			var label := str(park.name_of(str(dino["id"]))) if have else "%d dots" % (dino["dots"] as Array).size()
			Draw.text(self, UI.font_bold, Vector2(r.size.x * 0.5, r.size.y - 22), label, UI.fs(20), Pal.INK)


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	park = Progress.park(Save.data)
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
	var title := UI.fit(UI.title("Pick a picture", 30, Pal.INK))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var grid := GridContainer.new()
	grid.name = "Pictures"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(UI.scroll(grid))
	for i in park.dinos().size():
		var d: Dictionary = park.dinos()[i]
		var card := PictureCard.new(park, d)
		card.name = "Picture%dButton" % (i + 1)
		var id := str(d["id"])
		card.pressed.connect(func() -> void:
			Audio.play("tap")
			App.go("draw", {"dino": id}))
		grid.add_child(card)


func on_back() -> bool:
	App.go("home", {})
	return true
