extends SceneTree
## Content report: every picture checked on canvases from a small phone to a
## tablet. For each dinosaur and size:
##  - the dots never touch (clear space between every pair), and all
##    sit inside the canvas;
##  - joining in order works: a tap 25 px off the next dot, in any of 16
##    directions, always reaches it (blueprint T01);
##  - no number can be skipped: a finger resting on the dot just joined never
##    reaches the one after it, and a tap on any other dot joins nothing (T02);
##  - tapping every dot in order never gets a nudge, and completes the picture
##    exactly once (T04).
##   godot --headless --path . --script res://tools/dots_report.gd
## Writes docs/dots_report.txt.

const SIZES := [300.0, 330.0, 360.0, 420.0, 520.0, 700.0]

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var tn: Dictionary = GameData.db()["tuning"]
	var ok := true
	_say("Dot Dinos content report: every picture, on canvases %s px across." % ", ".join(SIZES.map(func(v: float) -> String: return str(int(v)))))
	_say("Tuning: dot radius %s px (at least), snap %s px, guaranteed reach %s px." % [str(tn["dot_radius"]), str(tn["snap"]), str(tn["guarantee"])])
	_say("")
	for dino in GameData.db()["dinos"]["dinos"]:
		var problems: PackedStringArray = []
		var least_gap := INF
		for size in SIZES:
			var probe := DotBoard.new(dino, tn, {})
			var n := probe.count()
			var r := probe.radius(size)
			# spacing, and inside the canvas
			for i in n:
				var p := probe.dot(i, size)
				if p.x - r < 0.0 or p.y - r < 0.0 or p.x + r > size or p.y + r > size:
					problems.append("%d px: dot %d is cut off by the edge" % [int(size), i + 1])
				for j in range(i + 1, n):
					var g := p.distance_to(probe.dot(j, size))
					least_gap = minf(least_gap, g / size)
					if g < 2.0 * r + 4.0:
						problems.append("%d px: dots %d and %d are only %.0f px apart" % [int(size), i + 1, j + 1, g])
			# every step: a resting finger, a wrong dot, then 16 taps 25 px off
			for k in range(1, n):
				for dir in 16:
					var b := DotBoard.new(dino, tn, {"reached": k})
					var a := float(dir) * TAU / 16.0
					if b.touch(b.dot(k, size) + Vector2(cos(a), sin(a)) * float(tn["guarantee"]), size) != 1:
						problems.append("%d px: a tap 25 px off dot %d misses" % [int(size), k + 1])
						break
				var rest := DotBoard.new(dino, tn, {"reached": k})
				if rest.touch(rest.dot(k - 1, size), size) != 0:
					problems.append("%d px: resting on dot %d joins dot %d" % [int(size), k, k + 1])
				for j in n:
					if j == k:
						continue
					var w := DotBoard.new(dino, tn, {"reached": k})
					if w.touch(w.dot(j, size), size) != 0:
						problems.append("%d px: a tap on dot %d joins dot %d" % [int(size), j + 1, k + 1])
			# in order, start to finish
			var run := DotBoard.new(dino, tn, {})
			var nudges := 0
			for k in range(1, n):
				var tp := run.dot(k, size) + Vector2(5, -3)
				run.touch(tp, size)
				if run.release(tp, size) == "wrong":
					nudges += 1
			if nudges > 0:
				problems.append("%d px: tapping in order says 'not that one' %d times" % [int(size), nudges])
			var completes := run.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "complete").size()
			if not run.complete() or completes != 1:
				problems.append("%d px: joining in order doesn't complete exactly once" % int(size))
			run.touch(run.dot(n - 1, size), size)
			if run.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "complete").size() != 1:
				problems.append("%d px: the picture completes twice" % int(size))
		if not problems.is_empty():
			ok = false
		_say("  %-8s %2d dots  %s  closest pair %.1f%% of the canvas%s" % [str(dino["name"]), (dino["dots"] as Array).size(),
			"OK  " if problems.is_empty() else "FAIL", least_gap * 100.0, "" if problems.is_empty() else "\n      " + "\n      ".join(problems.slice(0, 6))])
	_say("")
	_say("RESULT: %s" % ("every picture is well spaced, forgiving to a finger 25 px off, can't skip a number, and completes once" if ok else "a picture needs work"))
	var f := FileAccess.open("res://docs/dots_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
