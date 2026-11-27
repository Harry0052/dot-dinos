class_name Park
extends RefCounted
## The dinosaur park and the sticker book: every picture's progress (how many
## dots joined, kept through any interruption - blueprint T03), the dinosaurs
## collected (each once, however often its picture is finished again - T04),
## the habitat each lives in, its name (from a list of safe preset names
## only), and which habitats are open (more open as more dinosaurs hatch).

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


func dinos() -> Array:
	return db["dinos"]["dinos"]


func dino(id: String) -> Dictionary:
	for d in dinos():
		if str(d["id"]) == id:
			return d
	return {}


func habitats() -> Array:
	return db["dinos"]["habitats"]


func names() -> Array:
	return db["dinos"]["names"]


func collected() -> Array:
	return s["collected"]


func has(id: String) -> bool:
	return collected().has(id)


func habitat_open(hid: String) -> bool:
	for h in habitats():
		if str(h["id"]) == hid:
			return collected().size() >= int(h["unlock"])
	return false


func open_habitats() -> Array:
	return habitats().filter(func(h: Dictionary) -> bool: return collected().size() >= int(h["unlock"]))


func board(id: String) -> DotBoard:
	var prog: Dictionary = s["progress"]
	if not prog.has(id):
		prog[id] = {"reached": 1}
	return DotBoard.new(dino(id), db["tuning"], prog[id])


func in_progress(id: String) -> bool:
	return (s["progress"] as Dictionary).has(id) and int(s["progress"][id]["reached"]) > 1 and int(s["progress"][id]["reached"]) < (dino(id)["dots"] as Array).size()


## A picture finished: its dinosaur joins the park - the first time only. Returns what was new.
func finish(id: String) -> Dictionary:
	var out := {"new": false, "opened": []}
	if dino(id).is_empty():
		return out
	var before := open_habitats().size()
	if not has(id):
		collected().append(id)
		out["new"] = true
		s["homes"][id] = str(habitats()[0]["id"])
		s["names"][id] = str(dino(id)["name"])
		events.append({"type": "collected", "dino": id})
		var now := open_habitats()
		for i in range(before, now.size()):
			(out["opened"] as Array).append(str(now[i]["id"]))
	return out


func home_of(id: String) -> String:
	return str(s["homes"].get(id, ""))


func move_home(id: String, hid: String) -> bool:
	if not has(id) or not habitat_open(hid):
		return false
	s["homes"][id] = hid
	return true


func name_of(id: String) -> String:
	return str(s["names"].get(id, dino(id).get("name", "")))


## Names come only from the preset list (or the dinosaur's own name): no typing in a child's game.
func rename(id: String, name: String) -> bool:
	if not has(id) or not (names().has(name) or name == str(dino(id)["name"])):
		return false
	s["names"][id] = name
	return true


func living_in(hid: String) -> Array:
	return collected().filter(func(id: Variant) -> bool: return home_of(str(id)) == hid)


func repair() -> void:
	var ids: Array = []
	for d in dinos():
		ids.append(str(d["id"]))
	var col: Array = s["collected"] if typeof(s.get("collected")) == TYPE_ARRAY else []
	var seen := {}
	for c in col.duplicate():
		if typeof(c) != TYPE_STRING or not ids.has(str(c)) or seen.has(str(c)):
			col.erase(c)
		else:
			seen[str(c)] = true
	s["collected"] = col
	var prog: Dictionary = s["progress"] if typeof(s.get("progress")) == TYPE_DICTIONARY else {}
	for k in prog.keys():
		if not ids.has(str(k)) or typeof(prog[k]) != TYPE_DICTIONARY:
			prog.erase(k)
		else:
			# repaired in place: an open drawing holds this very dictionary, and must keep seeing its saves
			var n := (dino(str(k))["dots"] as Array).size()
			var pd: Dictionary = prog[k]
			var r: Variant = pd.get("reached", 1)
			pd["reached"] = clampi(int(r) if typeof(r) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(r)) else 1, 1, n)
			for kk in pd.keys():
				if kk != "reached":
					pd.erase(kk)
	s["progress"] = prog
	var hids: Array = []
	for h in habitats():
		hids.append(str(h["id"]))
	var homes: Dictionary = s["homes"] if typeof(s.get("homes")) == TYPE_DICTIONARY else {}
	var nm: Dictionary = s["names"] if typeof(s.get("names")) == TYPE_DICTIONARY else {}
	s["homes"] = homes
	s["names"] = nm
	for k in homes.keys():
		if not col.has(k):
			homes.erase(k)
	for k in nm.keys():
		if not col.has(k):
			nm.erase(k)
	for id in col:
		if not hids.has(str(homes.get(id, ""))) or not habitat_open(str(homes.get(id, ""))):
			homes[id] = hids[0]
		var n2: Variant = nm.get(id, "")
		if typeof(n2) != TYPE_STRING or not (names().has(n2) or n2 == str(dino(str(id))["name"])):
			nm[id] = str(dino(str(id))["name"])
	for k in s.keys():
		if not ["collected", "progress", "homes", "names"].has(k):
			s.erase(k)
