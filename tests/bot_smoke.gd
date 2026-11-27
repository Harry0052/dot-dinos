extends Bot
## Play-test bot: plays Dot Dinos with real touch events - the first picture
## dragged dot to dot with a finger, taps that land 20 px off the dot (T01), a
## wrong dot and its gentle nudge (T02), the app sent to the background mid-
## drawing (T03), the hatching skipped with a tap and the dinosaur's new home,
## every picture to the end (each dinosaur once: T04), the park (a dance, a
## preset name, a move), the sticker book, and the grown-ups gate in front of
## the settings, then "All sound off" (T05, T06). On every screen, every piece
## of text is checked for size and contrast, and no button anywhere leads out.
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 16


func _board() -> DotBoard:
	return App.current.get("board")


func _dot(i: int) -> Vector2:
	var c: Control = App.current.get("canvas")
	return c.get_global_rect().position + c.call("origin") + _board().dot(i, c.call("side"))


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	var outward: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		for w in ["www", "http", "Rate", "Buy", "Shop", "Share", "Website", "More games"]:
			if text.contains(w):
				outward.append(text.left(24))
		var px := c.get_theme_font_size("font_size")
		# the grown-ups' screens (behind the gate) may use ordinary sizes; the child's never go below 16 px
		var least := 13 if where in ["SettingsModal", "ParentGate"] else MIN_PX
		if px < least:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])
	expect(outward.is_empty(), "%s: nothing leads outside the game %s" % [where, ", ".join(outward)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.CREAM


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout(48.0)
	_audit_text(App.screen_name if App.modal_count() == 0 else str(App.top_modal().name))


## A finger dragged from dot to dot, along the lines, for `count` dots.
func _drag_dots(count: int) -> void:
	var start := _board().reached() - 1
	touch_down(_dot(start))
	for i in range(start + 1, mini(start + 1 + count, _board().count())):
		var a := _dot(i - 1)
		var b := _dot(i)
		for k in 6:
			touch_move(a.lerp(b, (k + 1) / 6.0))
			await wait_frames(2)
	touch_up(_dot(mini(start + count, _board().count() - 1)))
	await wait(0.2)


func _finish_picture() -> void:
	while not _board().complete():
		await tap(_dot(_board().reached()))
		await wait(0.08)
	await wait(0.3)


func _hatch_and_home() -> void:
	await tap(App.viewport_size() * Vector2(0.5, 0.5))
	await wait_for("HomeModal", 5.0)
	await wait(0.3)


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")

	step("the first picture, with a finger")
	await tap_node("PlayButton")
	await wait_screen("select")
	await wait(0.4)
	_screen()
	await shot("pictures")
	await tap_node("Picture1Button")
	await wait_screen("draw")
	await wait(0.5)
	_screen()
	expect(App.state == "TUTORIAL", "the first picture is guided")
	expect(_text("NextLabel") == "Next: 2", "the next number is shown big: '%s'" % _text("NextLabel"))
	await shot("first_picture")
	await _drag_dots(2)
	expect(_board().reached() == 3, "dragging along the dots joins them, in order (%d)" % _board().reached())

	step("T03: the app goes to the background mid-drawing")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(int(_disk()["park"]["progress"]["pebble"]["reached"]) == 3, "the dots joined are on disk")
	await _finish_picture()
	expect(bool(App.current.get("revealing")), "the outline turns into a dinosaur")
	await wait(0.8)
	await shot("hatching")
	expect(Progress.park(Save.data).collected() == ["pebble"], "Pebble is collected")
	await _hatch_and_home()
	expect(App.state == "PLAYING", "the guide is done after the first picture")
	_screen()
	await shot("home_choice")
	await tap_node("HomeMeadowButton")
	await wait_screen("park")
	await wait(0.6)
	_screen()
	await shot("park_first")

	step("T01 + T02: taps 20 px off, and a wrong dot")
	App.go("draw", {"dino": "spike"})
	await wait_screen("draw")
	await wait(0.4)
	for i in 3:
		var a := float(i) * 2.1
		await tap(_dot(_board().reached()) + Vector2(cos(a), sin(a)) * 20.0)
		await wait(0.1)
	expect(_board().reached() == 4, "three taps, each 20 px off the dot, join three dots (T01)")
	expect(_text("NextLabel") == "Next: %d" % _board().next_number(), "and the next number is shown, with no nudge: '%s'" % _text("NextLabel"))
	var before := _board().reached()
	await tap(_dot(6))
	await wait(0.15)
	expect(_board().reached() == before, "a tap on the wrong dot joins nothing and undoes nothing")
	expect(_text("NextLabel") == "Try %d!" % _board().next_number(), "and says which is next: '%s'" % _text("NextLabel"))
	await shot("wrong_dot")
	await _finish_picture()
	await _hatch_and_home()
	await tap_node("HomeMeadowButton")
	await wait_screen("park")
	await wait(0.3)

	step("T04: every picture, each dinosaur once")
	for n in range(3, 9):
		App.go("select", {})
		await wait_screen("select")
		await wait(0.2)
		var card := find("Picture%dButton" % n)
		var sc := _scroll_parent(card)
		if sc != null:
			sc.ensure_control_visible(card)
			await wait(0.2)
		await tap(card.get_global_rect().get_center())
		await wait_screen("draw")
		await wait(0.3)
		await _finish_picture()
		await _hatch_and_home()
		if n == 3:
			_screen()
			await shot("lagoon_opens")
		var homes := ["HomeMeadowButton", "HomeLagoonButton", "HomeVolcanoButton"]
		var want: String = homes[n % 3]
		if find(want) == null:
			want = "HomeMeadowButton"
		await tap_node(want)
		await wait_screen("park")
		await wait(0.3)
	var park := Progress.park(Save.data)
	expect(park.collected().size() == 8, "all eight dinosaurs, once each")
	expect(park.open_habitats().size() == 3, "all three places open")
	App.go("draw", {"dino": "pebble"})
	await wait_screen("draw")
	await wait(0.3)
	await _finish_picture()
	await _hatch_and_home()
	expect(Progress.park(Save.data).collected().size() == 8, "drawing Pebble again adds no second Pebble")
	await tap_node("ParkButton")
	await wait_screen("park")
	await wait(0.4)

	step("the park: a dance, a name, a move")
	var view: Control = App.current.get("view")
	var spots: Dictionary = view.call("spots")
	var first := str(spots.keys()[0])
	await tap(view.get_global_rect().position + (spots[first] as Rect2).get_center())
	expect(await wait_for("DinoModal") != null, "tapping a dinosaur says hello")
	await wait(0.4)
	_screen()
	await shot("dino")
	await tap_node("RenameButton")
	await wait_for("NameModal")
	await wait(0.3)
	_screen()
	var sc2 := _scroll_parent(find("NameNoodleButton"))
	if sc2 != null:
		sc2.ensure_control_visible(find("NameNoodleButton"))
		await wait(0.2)
	await tap_node("NameNoodleButton")
	await wait(0.4)
	expect(Progress.park(Save.data).name_of(first) == "Noodle", "a name picked from the list")
	await shot("named")
	await tap_node("HabitatVolcanoButton")
	await wait(0.4)
	_screen()
	await shot("volcano")

	step("the sticker book")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.3)
	await tap_node("StickersButton")
	await wait_screen("stickers")
	await wait(0.4)
	_screen()
	expect(_text("StickerCount").begins_with("8 of 8"), "every sticker")
	await shot("stickers")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.3)

	step("T05 + T06: the grown-ups gate, then all sound off")
	await tap_node("SettingsButton")
	var gate := await wait_for("ParentGate")
	expect(gate != null, "the settings ask a grown-up first")
	await wait(0.3)
	_screen()
	await shot("gate")
	await tap_node("RightButton")
	expect(await wait_for("SettingsModal") != null, "the right answer opens the settings")
	await wait(0.4)
	var t := await wait_for("MuteAllToggle")
	if t != null:
		var sc3 := _scroll_parent(t)
		if sc3 != null:
			sc3.ensure_control_visible(t)
			await wait(0.2)
		await tap(t.get_global_rect().get_center())
		await wait(0.2)
	expect(AudioServer.is_bus_mute(0), "'All sound off' silences everything (T06)")
	_screen()
	await shot("settings")
