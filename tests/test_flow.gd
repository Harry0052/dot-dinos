extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> pictures -> the first picture (TUTORIAL) -> a few dots -> the app closed
## and reopened (the dots are still joined: T03) -> the picture finished ->
## the dinosaur hatches (once: T04) -> a home in the park -> the sticker book
## -> the settings, behind the grown-ups gate (T05) -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _join_next() -> void:
	var b: DotBoard = App.current.get("board")
	var c: Control = App.current.get("canvas")
	App.current.call("finger_at", b.dot(b.reached(), c.call("side")))
	App.current.call("finger_up", b.dot(b.reached() - 1, c.call("side")))


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("select"), "the pictures")
	ok(await _press("Picture1Button"), "the first picture")
	ok(await _on("draw"), "the canvas")
	eq(App.state, "TUTORIAL", "a first drawing is guided")
	for i in 2:
		_join_next()
	var b: DotBoard = App.current.get("board")
	eq(b.reached(), 3, "three dots joined")
	eq(int(_disk()["park"]["progress"]["pebble"]["reached"]), 3, "saved at once")

	# ---- T03: closed mid-drawing, reopened
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("select"), "the pictures")
	ok(await _press("Picture1Button"), "the same picture")
	ok(await _on("draw"), "the canvas")
	b = App.current.get("board")
	eq(b.reached(), 3, "the three dots are still joined (T03)")

	# ---- finished: the reveal, once (T04)
	while not b.complete():
		_join_next()
	ok(bool(App.current.get("revealing")), "the dinosaur hatches")
	eq(App.state, "PLAYING", "the guide is done")
	eq(_disk()["park"]["collected"], ["pebble"], "Pebble is collected and saved at once")
	App.current.call("finger_at", b.dot(b.count() - 1, 300.0))
	eq(Progress.park(Save.data).collected(), ["pebble"], "touching again during the reveal adds nothing (T04)")
	App.current.call("skip_reveal")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "HomeModal"), "where should Pebble live?")
	ok(await _press("HomeMeadowButton"), "the meadow")
	ok(await _on("park"), "the park")
	eq(Progress.park(Save.data).living_in("meadow"), ["pebble"], "Pebble lives in the meadow")

	# ---- drawn again for fun: no second Pebble
	App.go("draw", {"dino": "pebble"})
	ok(await _on("draw"), "Pebble's picture again")
	b = App.current.get("board")
	eq(b.reached(), 1, "starts afresh")
	while not b.complete():
		_join_next()
	App.current.call("skip_reveal")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "HomeModal"), "well drawn!")
	eq(Progress.park(Save.data).collected(), ["pebble"], "still one Pebble (T04)")
	ok(await _press("PicturesButton"), "more pictures")
	ok(await _on("select"), "the pictures")
	App.go("stickers", {})
	ok(await _on("stickers"), "the sticker book")
	ok((tree.root.find_children("StickerCount", "Label", true, false)[0] as Label).text.begins_with("1 of 8"), "one sticker")

	# ---- T05: settings ask a grown-up first
	App.go("home", {})
	ok(await _on("home"), "home")
	ok(await _press("SettingsButton"), "the gear")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "ParentGate"), "the grown-ups question comes first (T05)")
	ok(await _press("CancelButton"), "a child taps cancel")
	await _wait(func() -> bool: return App.modal_count() == 0)
	no(tree.root.find_children("SettingsModal", "", true, false).any(func(n: Node) -> bool: return (n as Control).is_visible_in_tree()), "and the settings never open")

	# ---- reset
	Save.reset_progress()
	App.go("draw", {"dino": "pebble"})
	ok(await _on("draw"), "a picture after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(Progress.park(Save.data).collected(), [], "no dinosaurs")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
