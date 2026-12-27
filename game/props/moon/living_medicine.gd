extends Prop
## Dr. Achterberg's medicine cabinet. The origin is on the wall, in the middle of the case, and the
## case is in the data.

const WHAT: Array[Array] = [ # label, bottle
	["Sleeping tablets", "pills"], ["Aspirin", "jar"], ["Antacid", "jar"],
	["Iodine", "dropper"], ["Motion sickness tablets", "pills"], ["Eye drops", "dropper"],
]

var _open := false
var _door: Node3D
var _use: Interactable


func _ready() -> void:
	for i: int in WHAT.size():
		var at := Vector3(-0.14 + (i % 3) * 0.14, -0.2 + (i / 3) * 0.24, 0.07)
		var bottle := pivot(at)
		part(MoonLivingKit.piece("parts_bunks", String(WHAT[i][1])), Vector3.ZERO, bottle)
		var low: bool = WHAT[i][1] == "dropper"
		var label := words(String(WHAT[i][0]), 0.0088, Vector3(0, 0.033 if low else 0.047, 0.0335 if low else 0.0422), Color("23282a"), "typed", bottle)
		label.width = 340.0
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		handle("Shake the bottle", Vector3(0.1, 0.17, 0.09), Vector3(0, 0.075, 0), func(_player: Player) -> void:
			sound("moon_living_pills", at, -8.0, randf_range(0.9, 1.1))
			var shake := create_tween()
			for turn: float in [0.25, -0.2, 0.12, 0.0]:
				shake.tween_property(bottle, "rotation:z", turn, 0.1), bottle)
	_door = pivot(Vector3(-0.25, 0, 0.15))
	part(MoonLivingKit.piece("parts_bunks", "medicine_door"), Vector3.ZERO, _door)
	words("S. ACHTERBERG, M.D.", 0.022, Vector3(0.25, -0.06, 0.0136), Color("23302a"), "sign", _door)
	_use = handle("Open the cabinet", Vector3(0.5, 0.6, 0.04), Vector3(0.25, 0, 0), func(_player: Player) -> void:
		_open = not _open
		sound("cupboard_open" if _open else "cupboard_close", Vector3.ZERO, -8.0, 1.2)
		MoonLivingKit.swing(_door, "y", -2.0 if _open else 0.0, 0.5)
		_use.prompt = "Close the cabinet" if _open else "Open the cabinet", _door)
