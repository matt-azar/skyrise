class_name HauntedMedicine
extends HauntedNursery
## The family's medicine cabinet. Undertakers' children are given a great many
## tonics. Each bottle may be tried. The origin is on the wall, at the middle.

const SIZE := Vector3(0.52, 0.62, 0.16)
## Title, color, shape, what the label says, what it does.
const CURES: Array[Array] = [
	["Merrow's Composing Syrup", "#6a2a14", 0, "For fidgets. One spoonful, and lie straight.", "You feel very composed."],
	["Essence of Lily", "#dfe4d0", 1, "Keeps for years. So will you.", "It tastes of front parlors."],
	["Dr. Ambrose's Reviver", "#2a5a4a", 2, "Do not exceed one drop. Do not use after the third day.", "Your heart beats twice for each beat, and stops doing it."],
	["Sleeping Drops", "#24406a", 0, "Wakes in the morning guaranteed. Morning not specified.", "A yawn. It was not yours."],
	["Growing Pills", "#8a7a3a", 3, "For P., aged seven. One each birthday until tall enough.", "The shelf looks lower."],
	["Smelling Salts", "#c8d0d8", 1, "For the bereaved, the faint, and the prematurely buried.", "Oh! That works."],
	["Cough Lozenges", "#7a2a3a", 3, "For mourners who must not cough until the hymn.", "Honey, coal and violets."],
	["Eyebright", "#3a5a2a", 2, "Three drops to see clearly. Four to see who else is there.", "For a moment there are more people in the room."],
]

var _bottles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var root := pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.02, SIZE.y, SIZE.z), 0.004, Vector3(side * (SIZE.x / 2.0 - 0.01), 0, SIZE.z / 2.0), "haunted_wood", root)
		rounded(Vector3(SIZE.x + 0.05, 0.026, SIZE.z + 0.03), 0.008, Vector3(0, side * SIZE.y / 2.0, SIZE.z / 2.0 + 0.006), "haunted_wood", root)
	box(Vector3(SIZE.x, SIZE.y, 0.01), Vector3(0, 0, 0.005), "#4a5a50 r0.7", root)
	box(Vector3(SIZE.x - 0.03, 0.012, SIZE.z - 0.03), Vector3(0, 0.0, SIZE.z / 2.0 - 0.01), "haunted_wood", root)
	fuse(root)
	for i: int in CURES.size():
		_bottle(i)
	var leaf := door(Vector3(-SIZE.x / 2.0, 0, SIZE.z + 0.004), Vector3(SIZE.x, SIZE.y - 0.03, 0.02), 1.0, "the medicine cabinet", "haunted_wood", 115.0)
	box(Vector3(SIZE.x - 0.12, SIZE.y - 0.16, 0.004), Vector3(SIZE.x / 2.0, 0, 0.0105), "#5a6a62 r0.12", leaf)
	box(Vector3(0.1, 0.028, 0.004), Vector3(SIZE.x / 2.0, 0, 0.0125), "#c8c4b4 r0.4", leaf)
	box(Vector3(0.028, 0.1, 0.004), Vector3(SIZE.x / 2.0, 0, 0.0125), "#c8c4b4 r0.4", leaf)
	ball(0.012, Vector3(SIZE.x - 0.03, 0, 0.022), "haunted_brass", leaf)
	moving[0].changed = func(now: bool, _instant: bool) -> void:
		for one: Interactable in _bottles:
			one.enabled = now
			one.collision_layer = Interactable.LAYER if now else 0
	move(moving[0], false, true)


func _bottle(i: int) -> void:
	var cure := CURES[i]
	var at := Vector3(-0.18 + (i % 4) * 0.12, 0.007 if i < 4 else -0.297, 0.075)
	var one := pivot(at)
	one.rotation.y = sin(i * 2.7) * 0.3
	var glass := String(cure[1]) + " r0.08 a0.86"
	match int(cure[2]):
		0:
			lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.1), Vector2(0.011, 0.13), Vector2(0.011, 0.155), Vector2(0, 0.155)], Vector3.ZERO, glass, one)
		1:
			lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.034, 0.03), Vector2(0.03, 0.06), Vector2(0.01, 0.085), Vector2(0.01, 0.11), Vector2(0, 0.11)], Vector3.ZERO, glass, one)
		2:
			rounded(Vector3(0.058, 0.12, 0.036), 0.007, Vector3(0, 0.06, 0), glass, one)
			cylinder(0.01, 0.03, Vector3(0, 0.133, 0), glass, one)
		_:
			lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.07), Vector2(0.035, 0.072), Vector2(0.035, 0.09), Vector2(0, 0.092)], Vector3.ZERO, glass, one)
	var tall: float = [0.16, 0.115, 0.15, 0.092][int(cure[2])]
	cylinder(0.009, 0.018, Vector3(0, tall + 0.004, 0), "#8a6a44 r0.9", one)
	box(Vector3(0.05, 0.036, 0.0012), Vector3(0, 0.045, 0.0305 if int(cure[2]) != 2 else 0.0186), "#e8dcc0 r0.9", one)
	var label := words(String(cure[0]).to_upper(), 0.0062, Vector3(0, 0.05, 0.0315 if int(cure[2]) != 2 else 0.0195), Color("3a1c14"), "serif_bold", one)
	label.width = 440
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	var tried := [false]
	_bottles.append(handle("Read " + String(cure[0]), Vector3(0.09, 0.17, 0.09), Vector3(0, 0.08, 0), func(_by: Player) -> void:
		var up := create_tween()
		up.tween_property(one, ^"position", at + Vector3(0, 0.015, 0.05), 0.2)
		up.tween_interval(1.6)
		up.tween_property(one, ^"position", at, 0.3)
		if not tried[0]:
			sound("hotel_glass", at, -16.0, 1.2)
			say("%s. \"%s\"" % [cure[0], cure[3]])
			_bottles[i].prompt = "Try " + String(cure[0])
		else:
			sound("hotel_cork", at, -14.0, 1.2)
			say(cure[4])
			_bottles[i].prompt = "Read " + String(cure[0])
			if int(i) == 2:
				for beat: int in 4:
					sound(N + "heart", Vector3.ZERO, -4.0)
					if not await pause(0.45):
						return
		tried[0] = not tried[0], one))
