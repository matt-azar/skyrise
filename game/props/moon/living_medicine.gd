extends Prop
## Dr. Achterberg's medicine cabinet. The origin is on the wall, in the middle of the case, and the
## case is in the data.

const WHAT: Array[Array] = [
	["For homesickness", "#8a3a1c", "Take: one window, twice a day."],
	["Aspirin", "#e9ebe5", "Mostly for whoever has been on the radio."],
	["Sleep", "#33506a", "It's sugar. Don't tell Mr. Lamb."],
	["Dust, removal of", "#6f7a3a", "It's a clothes brush in a jar."],
	["Seasickness", "#c89a34", "For the ride over. Full to the top. She drives slower than she says."],
	["Do not take", "#2a2d2e", "It's empty."],
]

var _open := false
var _door: Node3D
var _use: Interactable


func _ready() -> void:
	for i: int in WHAT.size():
		var at := Vector3(-0.14 + (i % 3) * 0.14, -0.2 + (i / 3) * 0.24, 0.07)
		var bottle := pivot(at)
		lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.006), Vector2(0.038, 0.09), Vector2(0.02, 0.115), Vector2(0.02, 0.13), Vector2(0, 0.13)], Vector3.ZERO, String(WHAT[i][1]) + " r0.18", bottle)
		cylinder(0.024, 0.022, Vector3(0, 0.138, 0), "#e9ebe5 r0.45" if i != 1 else "#d2571e r0.45", bottle)
		box(Vector3(0.056, 0.042, 0.002), Vector3(0, 0.05, 0.038), "#f4efdc r0.85", bottle)
		MoonLivingKit.Squash.parts(bottle)
		var label := words(String(WHAT[i][0]), 0.0088, Vector3(0, 0.05, 0.0395), Color("23282a"), "typed", bottle)
		label.width = 380.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		handle(String(WHAT[i][0]), Vector3(0.1, 0.17, 0.09), Vector3(0, 0.075, 0), func(_player: Player) -> void:
			sound("moon_living_pills", at, -8.0, randf_range(0.9, 1.1))
			var shake := create_tween()
			for turn: float in [0.25, -0.2, 0.12, 0.0]:
				shake.tween_property(bottle, "rotation:z", turn, 0.1)
			Captions.say(self, String(WHAT[i][2])), bottle)
	_door = pivot(Vector3(-0.25, 0, 0.15))
	rounded(Vector3(0.5, 0.6, 0.02), 0.012, Vector3(0.25, 0, 0), "#e9ebe5 r0.4", _door)
	rounded(Vector3(0.13, 0.036, 0.004), 0.002, Vector3(0.25, 0.08, 0.011), "#d2571e r0.4", _door)
	rounded(Vector3(0.036, 0.13, 0.004), 0.002, Vector3(0.25, 0.08, 0.0112), "#d2571e r0.4", _door)
	rounded(Vector3(0.02, 0.1, 0.022), 0.007, Vector3(0.46, 0, 0.02), "#b4b9bb r0.25 m0.85", _door)
	words("S. ACHTERBERG, M.D.", 0.022, Vector3(0.25, -0.06, 0.0112), Color("23302a"), "sign", _door)
	words("Walk in. There's nobody else.", 0.02, Vector3(0.25, -0.1, 0.0112), Color("25356b"), "hand", _door)
	MoonLivingKit.Squash.parts(_door)
	_use = handle("Open the cabinet", Vector3(0.5, 0.6, 0.04), Vector3(0.25, 0, 0), func(_player: Player) -> void:
		_open = not _open
		sound("cupboard_open" if _open else "cupboard_close", Vector3.ZERO, -8.0, 1.2)
		MoonLivingKit.swing(_door, "y", -2.0 if _open else 0.0, 0.5)
		_use.prompt = "Close the cabinet" if _open else "Open the cabinet", _door)
