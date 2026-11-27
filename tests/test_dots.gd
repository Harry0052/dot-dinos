extends TestCase
## The rules: the blueprint tests (T01 a 25 px miss is never a miss, T02 a
## clear order, T03 drawing comes back after an interruption, T04 completion
## once, T05 nothing in the child's screens leads outside the app, T06 every
## sound can be muted) plus the park, names, save repair and random touches.

const SIZES := [320.0, 366.0, 560.0]     # the canvas from the smallest phone (360 px wide) to a tablet


func _db() -> Dictionary:
	return GameData.db()


func _park() -> Park:
	return Park.new(_db(), {})


func _board(d: Dictionary) -> DotBoard:
	return DotBoard.new(d, _db()["tuning"], {"reached": 1})


# ---- T01 ----------------------------------------------------------------------------------------------------
func test_t01_a_finger_25_px_off_still_counts() -> void:
	for d in _park().dinos():
		for size in SIZES:
			var misses := 0
			var far_misses := 0
			var tries := 0
			for i in range(1, (d["dots"] as Array).size()):
				for k in 16:
					var a := TAU * k / 16.0
					# anywhere within 25 px of the next dot: always counts
					for r in [5.0, 15.0, 25.0]:
						var b := _board(d)
						b.s["reached"] = i
						tries += 1
						if b.touch(b.dot(i, size) + Vector2(cos(a), sin(a)) * float(r), size) < 1:
							misses += 1
					# even 25 px beyond the dot's edge, wherever the next dot is still the nearest one
					var b2 := _board(d)
					b2.s["reached"] = i
					var far: Vector2 = b2.dot(i, size) + Vector2(cos(a), sin(a)) * (b2.radius(size) + 25.0)
					var nearest := true
					for j in b2.count():
						if j != i and far.distance_to(b2.dot(j, size)) <= far.distance_to(b2.dot(i, size)):
							nearest = false
					if nearest and b2.touch(far, size) < 1:
						far_misses += 1
			eq(misses, 0, "%s at %d px: a finger within 25 px of the next dot always reaches it (%d tries)" % [str(d["id"]), int(size), tries])
			eq(far_misses, 0, "%s at %d px: and so does one 25 px past its edge, where no other dot is nearer" % [str(d["id"]), int(size)])


## Regression: a tap that joins a dot lifts on that dot - that is not a wrong dot (the screen said "Try 4!"
## after every correct tap; found on the store screenshots).
func test_t02_lifting_on_the_dot_just_joined_is_not_wrong() -> void:
	for d in _park().dinos():
		for size in SIZES:
			var b := _board(d)
			var wrong := 0
			while not b.complete():
				var p := b.dot(b.reached(), size) + Vector2(6, -4)
				b.touch(p, size)
				if b.release(p, size) == "wrong":
					wrong += 1
			eq(wrong, 0, "%s at %d px: tapping every dot in order never says 'not that one'" % [str(d["id"]), int(size)])
			var events := b.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "wrong")
			eq(events.size(), 0, "%s at %d px: and no wrong event is queued" % [str(d["id"]), int(size)])


## Regression: with the next dot 40 px from the one after it, a tap on the one after used to draw the line
## to the next dot instead of saying "Try 3!" (found by tools/dots_report.gd).
func test_t02_a_tap_on_another_dot_never_draws_a_line() -> void:
	for d in _park().dinos():
		for size in SIZES:
			var joined := 0
			var nudged := 0
			var tries := 0
			for i in range(1, (d["dots"] as Array).size()):
				for j in (d["dots"] as Array).size():
					if j == i:
						continue
					var b := _board(d)
					b.s["reached"] = i
					tries += 1
					var p := b.dot(j, size)
					joined += b.touch(p, size)
					if j != i - 1 and b.release(p, size) == "wrong":
						nudged += 1
			eq(joined, 0, "%s at %d px: a tap on any dot but the next joins nothing (%d tries)" % [str(d["id"]), int(size), tries])
			ok(nudged > 0, "%s at %d px: and a different dot gets the gentle nudge" % [str(d["id"]), int(size)])


func test_a_resting_finger_never_skips_a_number() -> void:
	for d in _park().dinos():
		for size in SIZES:
			var b := _board(d)
			var skipped := 0
			while not b.complete():
				var before := b.reached()
				var p := b.dot(b.reached(), size)
				# the finger lands on the dot, then wobbles on it for a moment
				b.touch(p, size)
				for k in 12:
					b.touch(p + Vector2(cos(k), sin(k)) * 8.0, size)
				if b.reached() != before + 1:
					skipped += 1
					break
			eq(skipped, 0, "%s at %d px: a finger resting on a dot joins that dot only" % [str(d["id"]), int(size)])


# ---- T02 ----------------------------------------------------------------------------------------------------
func test_t02_the_dots_follow_a_clear_order() -> void:
	for d in _park().dinos():
		var b := _board(d)
		var n := b.count()
		eq(b.next_number(), 2, "%s: dot 1 is lit, dot 2 is next" % str(d["id"]))
		# the dots are far enough apart that no two numbered circles touch, even on the smallest canvas
		var size: float = SIZES[0]
		var r := b.radius(size)
		var closest := INF
		for i in n:
			for j in range(i + 1, n):
				closest = minf(closest, b.dot(i, size).distance_to(b.dot(j, size)))
		ge(closest, r * 2.0 + 2.0, "%s: no two dots overlap on the smallest canvas (%.0f px apart at least, dots %.0f px)" % [str(d["id"]), closest, r * 2.0])
		# the numbers are big: at least 20 px
		ge(r * 1.15, 20.0, "%s: the numbers are at least 20 px" % str(d["id"]))
		# the path never crosses itself, so 'the next one' is never hidden behind a line
		var crossings := 0
		for i in n:
			for j in range(i + 2, n):
				if i == 0 and j == n - 1:
					continue
				if Geometry2D.segment_intersects_segment(b.dot(i, size), b.dot((i + 1) % n, size), b.dot(j, size), b.dot((j + 1) % n, size)) != null:
					crossings += 1
		eq(crossings, 0, "%s: the outline never crosses itself" % str(d["id"]))
		# reaching a dot always moves on to the next number, in order
		var seen: Array = []
		while not b.complete():
			b.touch(b.dot(b.reached(), size), size)
			seen.append(b.reached())
		var want: Array = range(2, n + 1)
		eq(seen, want, "%s: the numbers go 2, 3, ... %d, one at a time" % [str(d["id"]), n])
	# a wrong dot is never joined, and says which is next
	var b2 := _board(_park().dinos()[2])
	var size2: float = SIZES[1]
	var r2 := b2.release(b2.dot(5, size2), size2)
	eq(r2, "wrong", "letting go on dot 6 when 2 is next: 'not that one'")
	eq(b2.reached(), 1, "nothing is joined or undone")
	eq(int(b2.events[0]["next"]), 2, "and it points at number 2")
	eq(b2.release(Vector2(-200, -200), size2), "", "letting go on empty paper: nothing at all")


# ---- T03 ----------------------------------------------------------------------------------------------------
func test_t03_a_drawing_comes_back_after_an_interruption() -> void:
	var data: Dictionary = Progress.DEFAULTS.duplicate(true)
	var p := Park.new(_db(), data["park"])
	var b := p.board("rex")
	for i in 5:
		b.touch(b.dot(b.reached(), 330.0), 330.0)
	eq(b.reached(), 6, "six dots joined")
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	var p2 := Park.new(_db(), back["park"])
	eq(p2.board("rex").reached(), 6, "after a restart, the same six dots are joined (T03)")
	ok(p2.in_progress("rex"), "and the picture shows as in progress")
	# a save in the middle of a drawing (it repairs the data) must not cut the drawing off from it
	var b3 := p2.board("rex")
	Progress.sanitize(back)
	b3.touch(b3.dot(b3.reached(), 330.0), 330.0)
	eq(int(back["park"]["progress"]["rex"]["reached"]), 7, "a dot joined after a save still reaches the saved data")


# ---- T04 ----------------------------------------------------------------------------------------------------
func test_t04_completion_fires_once() -> void:
	var p := _park()
	var b := p.board("pebble")
	var completes := 0
	for k in 3:
		for i in 10:
			b.touch(b.dot(mini(b.reached(), b.count() - 1), 330.0), 330.0)
		for e in b.events:
			if str(e["type"]) == "complete":
				completes += 1
		b.events.clear()
	eq(completes, 1, "touching the last dot again and again completes the picture once")
	var r1 := p.finish("pebble")
	ok(bool(r1["new"]), "Pebble joins the park")
	var r2 := p.finish("pebble")
	no(bool(r2["new"]), "finishing it again adds nothing")
	eq(p.collected(), ["pebble"], "one Pebble")
	b.restart()
	eq(b.reached(), 1, "the picture can be drawn again for fun")
	for i in b.count():
		b.touch(b.dot(mini(b.reached(), b.count() - 1), 330.0), 330.0)
	no(bool(p.finish("pebble")["new"]), "and finishing it again still adds no second Pebble")


# ---- T05 ----------------------------------------------------------------------------------------------------
func test_t05_nothing_in_the_game_leads_outside_it() -> void:
	var banned := ["shell_open", "OS.execute", "create_process", "HTTPRequest", "HTTPClient", "http://", "https://", "JavaScriptBridge", "request_permission", "StreamPeerTCP", "WebSocket"]
	var found: PackedStringArray = []
	for dir in ["res://scripts", "res://kit"]:
		for f in _scripts(dir):
			var text := FileAccess.get_file_as_string(f)
			for w in banned:
				if text.contains(w):
					found.append("%s: %s" % [f, w])
	eq(found, PackedStringArray(), "no script opens links, other apps, the network or permissions")
	ok(FileAccess.get_file_as_string("res://scripts/core/main.gd").contains("\"gate_settings\": true"), "settings sit behind the grown-ups gate")
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	no(cfg.contains("permissions/internet=true"), "the Android build asks for no internet permission")


func _scripts(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out += _scripts(dir.path_join(sub))
	return out


# ---- T06 ----------------------------------------------------------------------------------------------------
func test_t06_every_sound_can_be_switched_off() -> void:
	var before := bool(Save.setting("mute_all", false))
	Save.set_setting("mute_all", true)
	load("res://scripts/core/main.gd").apply_mute()
	ok(AudioServer.is_bus_mute(0), "'All sound off' mutes the master bus: music and every sound")
	Save.set_setting("mute_all", false)
	load("res://scripts/core/main.gd").apply_mute()
	no(AudioServer.is_bus_mute(0), "and back on")
	Save.set_setting("mute_all", before)
	# every sound goes through the kit's player (and so through those buses): no stray players
	var stray: PackedStringArray = []
	for f in _scripts("res://scripts"):
		var text := FileAccess.get_file_as_string(f)
		if text.contains("AudioStreamPlayer") or text.contains("AudioServer.set_bus_volume"):
			stray.append(f)
	eq(stray, PackedStringArray(), "no screen plays sound around the kit's mutable buses")


# ---- the park -----------------------------------------------------------------------------------------------
func test_habitats_open_and_names_are_presets() -> void:
	var p := _park()
	eq(p.open_habitats().size(), 1, "one place in the park to start")
	var opened: Array = []
	for d in p.dinos():
		var r := p.finish(str(d["id"]))
		opened += r["opened"]
	eq(opened, ["lagoon", "volcano"], "the lagoon opens at three dinosaurs, the volcano at six")
	eq(p.collected().size(), 8, "all eight collected")
	ok(p.move_home("rex", "volcano"), "Rexy moves to the volcano")
	eq(p.living_in("volcano"), ["rex"], "and lives there")
	ok(p.rename("rex", "Noodle"), "a preset name")
	eq(p.name_of("rex"), "Noodle", "Rexy is now Noodle")
	no(p.rename("rex", "bad words here"), "a name not on the list is refused")
	ok(p.rename("rex", "Rexy"), "its own name is always allowed")
	var q := _park()
	no(q.move_home("rex", "lagoon"), "a dinosaur not hatched can't be moved")
	q.finish("rex")
	no(q.move_home("rex", "lagoon"), "nor into a place not yet open")


func test_a_damaged_save_is_repaired() -> void:
	var bad := {"collected": ["rex", "rex", "nope", 3], "progress": {"trio": {"reached": 99}, "zz": {}, "tank": "x", "honk": {"reached": "a"}},
		"homes": {"rex": "volcano", "trio": "meadow"}, "names": {"rex": "Something Rude"}, "junk": true}
	var p := Park.new(_db(), bad)
	eq(p.collected(), ["rex"], "collected: known, once")
	eq(int(p.s["progress"]["trio"]["reached"]), 10, "progress clamped to the picture")
	eq(int(p.s["progress"]["honk"]["reached"]), 1, "nonsense progress starts over")
	no((p.s["progress"] as Dictionary).has("tank"), "broken progress dropped")
	eq(p.home_of("rex"), "meadow", "a home not yet open falls back to the meadow")
	no((p.s["homes"] as Dictionary).has("trio"), "no home for a dinosaur not hatched")
	eq(p.name_of("rex"), "Rexy", "a name not on the list goes back to the dinosaur's own")
	no(p.s.has("junk"), "unknown keys dropped")
	var copy: Dictionary = p.s.duplicate(true)
	p.repair()
	eq(p.s, copy, "repair is stable")


func test_random_touches_never_break_a_picture() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1919
	for d in _park().dinos():
		for size in SIZES:
			var b := _board(d)
			var last := 1
			var completes := 0
			for k in 4000:
				var p := Vector2(rng.randf_range(-40, float(size) + 40), rng.randf_range(-40, float(size) + 40))
				if rng.randf() < 0.7:
					b.touch(p, size)
				else:
					b.release(p, size)
				if b.reached() < last or b.reached() > b.count():
					fail("%s: progress went backwards or past the end" % str(d["id"]))
					break
				last = b.reached()
				for e in b.events:
					if str(e["type"]) == "complete":
						completes += 1
				b.events.clear()
			le(completes, 1, "%s at %d px: random touches complete a picture at most once" % [str(d["id"]), int(size)])
