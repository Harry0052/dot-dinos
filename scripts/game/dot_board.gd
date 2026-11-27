class_name DotBoard
extends RefCounted
## One picture in progress. The dots are numbered 1 to n; dot 1 is lit at the
## start, and the next dot is always the one to reach (blueprint T02). A
## touch that lands within the snap distance of the next dot's edge reaches it
## - so a finger 25 px off is never a miss (T01) - and the next dot is always
## preferred, however close another dot is. Letting go on a different dot
## gives a gentle "not that one" and points at the right one; nothing is ever
## undone. Reaching the last dot closes the outline: the picture is complete,
## once (T04). Only `reached` is saved, so a drawing comes back exactly after
## an interruption (T03).
## Positions are in canvas pixels: the canvas is a square `size` px across.

var def: Dictionary
var t: Dictionary
var s: Dictionary           # {"reached": int}  dots 1..reached are joined
var events: Array[Dictionary] = []


func _init(dino: Dictionary, tuning: Dictionary, state: Dictionary) -> void:
	def = dino
	t = tuning
	s = state
	s["reached"] = clampi(int(s.get("reached", 1)) if typeof(s.get("reached")) in [TYPE_INT, TYPE_FLOAT] else 1, 1, count())


func count() -> int:
	return (def["dots"] as Array).size()


func reached() -> int:
	return int(s["reached"])


func complete() -> bool:
	return reached() >= count()


## The number on the dot to reach next (1-based), or 0 when complete.
func next_number() -> int:
	return 0 if complete() else reached() + 1


## A dot's position on the canvas: the picture fills the square inside a 6% margin, so no dot touches the edge.
const INSET := 0.06


func dot(i: int, size: float) -> Vector2:
	var d: Array = def["dots"][i]
	return Vector2.ONE * size * INSET + Vector2(float(d[0]), float(d[1])) * size * (1.0 - 2.0 * INSET) / 100.0


func radius(size: float) -> float:
	# the dots grow with the canvas, but never shrink below the tuned size
	return maxf(float(t["dot_radius"]), size * 0.05)


func snap_reach(size: float) -> float:
	return radius(size) + float(t["snap"])


## Does a finger at p reach the next dot? Always within 25 px of its centre (T01); further out (to its edge
## plus the snap distance) only when the next dot is the nearest dot of all - so a finger resting on the dot
## just joined never joins the one after it by accident, and a tap on a different dot is a gentle "not that
## one" rather than a line to somewhere the child didn't touch (T02).
func reaches_next(p: Vector2, size: float) -> bool:
	if complete():
		return false
	var d := p.distance_to(dot(reached(), size))
	if d <= float(t["guarantee"]) + 0.5:
		return true
	if d > snap_reach(size):
		return false
	for i in count():
		if i != reached() and p.distance_to(dot(i, size)) <= d:
			return false
	return true


## A finger at p (pressed, or moving). Reaching the next dot joins it - one dot per touch. Returns 1 or 0.
func touch(p: Vector2, size: float) -> int:
	if not reaches_next(p, size):
		return 0
	s["reached"] = reached() + 1
	events.append({"type": "dot", "number": reached()})
	if complete():
		events.append({"type": "complete"})
	return 1


## A finger lifted at p. On a different dot (not the next, and not the one just joined - where a tap that
## joined it naturally lifts), says so gently. Returns "wrong" or "".
func release(p: Vector2, size: float) -> String:
	if complete():
		return ""
	if reaches_next(p, size):
		return ""
	for i in count():
		if i != reached() and i != reached() - 1 and p.distance_to(dot(i, size)) <= radius(size) + float(t["wrong_radius"]):
			events.append({"type": "wrong", "number": i + 1, "next": next_number()})
			return "wrong"
	return ""


## Starts the picture again from dot 1 (only when asked: a finished picture can be drawn again for fun).
func restart() -> void:
	s["reached"] = 1
