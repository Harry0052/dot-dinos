extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.
## A children's game: settings sit behind the grown-ups gate, nothing in the
## child's screens leads outside the app (blueprint T05), and every sound can
## be switched off at once (T06).

const HOW_TO_PLAY := "For grown-ups: Dot Dinos is a calm dot-to-dot game for young children.\n\nThe big glowing dot is the next one. Your child drags a finger (or taps) from dot to dot in number order; a finger near the right dot always counts. A wrong dot just wobbles and points at the right one - there is no losing, no timer and no score.\n\nWhen the last dot is joined, the outline turns into a dinosaur that dances and moves into the park. Tap dinosaurs in the park to make them dance, and give them names from a list of friendly names. Every finished picture adds a sticker to the sticker book.\n\nThe game works offline, shows no ads, has no purchases, no chat, no links and collects nothing. Settings (sound, motion, vibration, reset) are behind this grown-ups question."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Fredoka-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 700), UI.weight(body, 800), UI.weight(display, 600), 22.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	Save.settings_changed.connect(_on_setting)
	apply_mute()
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"select": load("res://scenes/select.tscn"),
			"draw": load("res://scenes/draw.tscn"),
			"park": load("res://scenes/park.tscn"),
			"stickers": load("res://scenes/stickers.tscn"),
		},
		"first": "home",
		"bg": Pal.CREAM,
		"gate_settings": true,
		"how_to_play": _how_to_play,
		"extra_toggles": [{"label": "All sound off", "key": "mute_all", "icon": "sound_on"}],
		"version": "Dot Dinos %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Dot Dinos\nGame design, pictures, code, art and sound are original to this project.\n\nFonts: Nunito and Fredoka, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("For grown-ups", HOW_TO_PLAY))


func _on_setting(key: String) -> void:
	if key == "mute_all":
		apply_mute()


## "All sound off" silences everything at once: music, sounds, every bus (T06).
static func apply_mute() -> void:
	AudioServer.set_bus_mute(0, bool(Save.setting("mute_all", false)))
