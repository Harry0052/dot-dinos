extends Screen
## Home: a dinosaur bouncing on the grass, one big PLAY button, and two more
## big buttons for the park and the sticker book. The settings button asks a
## grown-up first.

var _t: float = 0.0


class Hello extends Control:
	var _t: float = 0.0
	var dino: Dictionary

	func _init(d: Dictionary) -> void:
		dino = d
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var ground := size.y * 0.86
		Draw.ellipse(self, Vector2(size.x * 0.5, ground), Vector2(size.x * 0.45, minf(size.y * 0.12, 40.0)), Pal.GRASS, 30)
		# standing on the grass: the picture's feet (at 92%) on the ground line
		DinoArt.draw(self, dino, Rect2(Vector2((size.x - s) * 0.5, ground - s * 0.92), Vector2(s, s)), _t, "hop", App.reduced_motion())


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var park := Progress.park(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.SKY_PALE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(16.0, 560.0)
	add_child(safe)
	var col := UI.vbox(12)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("%d of %d dinos" % [park.collected().size(), park.dinos().size()], Pal.WHITE, Pal.INK, 18)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 56.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("DOT DINOS", 52.0 / UI.text_scale, Pal.SKY_DEEP)), 0.8))
	var show: Dictionary = park.dinos()[0]
	if not park.collected().is_empty():
		show = park.dino(str(park.collected()[park.collected().size() - 1]))
	col.add_child(Hello.new(show))
	var play := UI.button("PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 80
	play.pressed.connect(func() -> void: App.go("select", {}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)
	var row := UI.hbox(10)
	col.add_child(row)
	var parkb := UI.button("Park", "secondary", "home")
	parkb.name = "ParkButton"
	parkb.custom_minimum_size.y = 72
	parkb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parkb.pressed.connect(func() -> void: App.go("park", {}))
	row.add_child(parkb)
	var stick := UI.button("Stickers", "secondary", "star")
	stick.name = "StickersButton"
	stick.custom_minimum_size.y = 72
	stick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stick.pressed.connect(func() -> void: App.go("stickers", {}))
	row.add_child(stick)


func on_back() -> bool:
	return false
