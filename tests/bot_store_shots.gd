extends Bot
## Captures the store-listing screenshots at full device resolution (portrait).
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


func _board() -> DotBoard:
	return App.current.get("board")


func _dot(i: int) -> Vector2:
	var c: Control = App.current.get("canvas")
	return c.get_global_rect().position + c.call("origin") + _board().dot(i, c.call("side"))


func _join(count: int) -> void:
	for k in count:
		if _board().complete():
			return
		await tap(_dot(_board().reached()))
		await wait(0.1)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_join_the_dots", SIZE)
	# the first picture, guided
	await tap_node("PlayButton")
	await wait_screen("select")
	await wait(0.3)
	await tap_node("Picture1Button")
	await wait_screen("draw")
	await wait(0.6)
	await _join(2)
	await wait(0.4)
	await shot_hires("02_drag_from_dot_to_dot", SIZE)
	await _join(10)
	# the hatching: the outline fills, spins round and dances
	await wait_until(func() -> bool: return bool(App.current.get("revealing")) and float(App.current.get("reveal_t")) > float(App.current.call("reveal_secs")) * 0.8, 6.0)
	await shot_hires("03_watch_it_hatch", SIZE)
	await tap(App.viewport_size() * 0.5)
	await wait_for("HomeModal", 5.0)
	await tap_node("HomeMeadowButton")
	await wait_screen("park")
	# a park with friends in it
	var park := Progress.park(Save.data)
	for id in ["spike", "trio", "bronto", "zoom", "tank", "honk"]:
		park.finish(id)
	park.move_home("trio", "lagoon")
	park.move_home("bronto", "lagoon")
	park.move_home("honk", "volcano")
	park.move_home("tank", "volcano")
	park.rename("bronto", "Noodle")
	Save.flush()
	# a picture half done, from the picture list
	App.go("select", {})
	await wait_screen("select")
	await wait(0.4)
	await tap_node("Picture4Button")
	await wait_screen("draw")
	await wait(0.4)
	await _join(6)
	await wait(0.5)
	await shot_hires("04_every_number_in_order", SIZE)
	App.go("select", {})
	await wait_screen("select")
	await wait(0.6)
	await shot_hires("05_eight_dinosaurs_to_find", SIZE)
	App.go("park", {})
	await wait_screen("park")
	await wait(0.8)
	await shot_hires("06_a_park_of_your_own", SIZE)
	await tap_node("HabitatLagoonButton")
	await wait(0.8)
	await shot_hires("07_meadow_lagoon_and_volcano", SIZE)
	var view: Control = App.current.get("view")
	var spots: Dictionary = view.call("spots")
	if spots.has("bronto"):
		await tap(view.get_global_rect().position + (spots["bronto"] as Rect2).get_center())
		await wait_for("DinoModal")
		await wait(0.5)
		await shot_hires("08_name_them_move_them", SIZE)
		await tap_node("OkButton")
		await wait(0.3)
	App.go("stickers", {})
	await wait_screen("stickers")
	await wait(0.6)
	await shot_hires("09_a_sticker_for_each", SIZE)
