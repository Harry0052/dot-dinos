class_name Progress
extends RefCounted
## SaveV1 (kid-safe: nothing personal, nothing typed): every picture's progress,
## the dinosaurs collected, where each lives and its preset name.

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and Park.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"park": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("park")) != TYPE_DICTIONARY:
		d["park"] = {}
	var p := Park.new(GameData.db(), d["park"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for id in p.collected():
			if not (d["completed_level_ids"] as Array).has(str(id)):
				(d["completed_level_ids"] as Array).append(str(id))


static func park(d: Dictionary) -> Park:
	return Park.new(GameData.db(), d["park"])


static func has_played(d: Dictionary) -> bool:
	var p := park(d)
	return not p.collected().is_empty() or not (p.s["progress"] as Dictionary).is_empty()
