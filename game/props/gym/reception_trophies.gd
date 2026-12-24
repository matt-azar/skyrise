extends Prop
## The trophy case. The doors open, and each cup can be read and rung.

const CUPS: Array[Array] = [ ## Place, height and shape.
	[Vector3(-0.8, 0.5, 0.02), 0.36, "cup"], [Vector3(-0.22, 0.5, 0.02), 0.22, "plate"], [Vector3(0.45, 0.5, 0.0), 0.44, "lapwing"],
	[Vector3(-0.85, 1.032, 0.0), 0.3, "ball"], [Vector3(-0.32, 1.032, 0.0), 0.34, "cup"], [Vector3(0.2, 1.032, 0.0), 0.24, "bowl"], [Vector3(0.78, 1.032, 0.0), 0.36, "cup"],
	[Vector3(-0.45, 1.572, 0.0), 0.2, "bowl"],
]

var is_open := false

var _doors: Array[Node3D] = []
var _panes: Array[Interactable] = []


func _ready() -> void:
	remember()
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		var hinge := pivot(Vector3(way * 1.12, 1.29, 0.21))
		var frame := BowlingAssembly.new()
		for y: float in [-0.765, 0.765]:
			frame.box(Vector3(1.11, 0.024, 0.02), Vector3(-way * 0.557, y, 0), GymReception.CHROME)
		for x: float in [0.012, 1.1]:
			frame.box(Vector3(0.024, 1.55, 0.02), Vector3(-way * x, 0, 0), GymReception.CHROME)
		frame.rounded(Vector3(0.018, 0.2, 0.03), 0.007, Vector3(-way * 1.06, 0, 0.022), GymReception.CHROME)
		part(frame.build(), Vector3.ZERO, hinge)
		var pane := box(Vector3(1.07, 1.51, 0.004), Vector3(-way * 0.556, 0, 0), "glass", hinge)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_doors.append(hinge)
		_panes.append(handle("", Vector3(1.11, 1.55, 0.03), Vector3(-way * 0.556, 0, 0), func(_player: Player) -> void: _open(not is_open), hinge))
	var all: Array = GymReception.data().trophies
	var made := BowlingAssembly.new()
	for i: int in CUPS.size():
		var at: Vector3 = CUPS[i][0]
		_cup(made, at, CUPS[i][1], CUPS[i][2])
		var tall: float = CUPS[i][1]
		var cup := handle("Read and ring the trophy", Vector3(0.3, tall + 0.04, 0.24), at + Vector3(0, tall / 2.0, 0), func(_player: Player) -> void:
			sound("gym_reception_cup", at + Vector3(0, tall, 0), -10.0, clampf(0.36 / tall, 0.7, 1.8))
			Captions.say(self, (String(all[i][0]) + " " + String(all[i][1])).strip_edges()))
		cup.set_meta(&"cup", i)
	made.text("SILVERWARE", 0.075, Vector3(0.52, 1.7, -0.19), GymClub.YELLOW, "round")
	made.text("Please ring gently", 0.042, Vector3(0.52, 1.62, -0.19), GymClub.WHITE, "bold")
	part(made.build(), Vector3.ZERO)
	lamp(Vector3(0, 1.95, 0.1), Color("fff0d0"), 0.6, 1.9)
	_open(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_open(bool(state), true)


func _open(now: bool, instant := false) -> void:
	is_open = now
	for i: int in 2:
		_panes[i].prompt = "Close the case" if now else "Open the case"
		var turn := (-1.75 if i == 0 else 1.75) if now else 0.0
		if instant:
			_doors[i].rotation.y = turn
		else:
			create_tween().tween_property(_doors[i], "rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("bowling_glass_door", Vector3(0, 1.2, 0.2), -10.0)


func _cup(made: BowlingAssembly, at: Vector3, tall: float, shape: String) -> void:
	var foot := 0.07 if shape != "plate" else 0.05
	made.rounded(Vector3(0.15, foot, 0.12), 0.006, at + Vector3(0, foot / 2.0, 0), GymClub.INK)
	made.box(Vector3(0.1, 0.028, 0.002), at + Vector3(0, foot / 2.0, 0.061), GymReception.CHROME)
	var up := at + Vector3(0, foot, 0)
	var high := tall - foot
	var silver := "#dfe3e6 r0.18 m0.45" if shape != "lapwing" else "#e6c050 r0.2 m0.4"
	match shape:
		"cup", "lapwing":
			made.lathe([Vector2(0.045, 0), Vector2(0.04, 0.012), Vector2(0.012, high * 0.18), Vector2(0.011, high * 0.34), Vector2(0.04, high * 0.42), Vector2(0.072, high * 0.62), Vector2(0.082, high * 0.98), Vector2(0.086, high), Vector2(0.078, high * 0.98), Vector2(0.066, high * 0.64), Vector2(0, high * 0.48)], up, silver, Vector3.ZERO, 28)
			for side: float in [-1.0, 1.0]:
				made.tube([up + Vector3(side * 0.075, high * 0.9, 0), up + Vector3(side * 0.13, high * 0.88, 0), up + Vector3(side * 0.135, high * 0.7, 0), up + Vector3(side * 0.1, high * 0.56, 0), up + Vector3(side * 0.06, high * 0.55, 0)], 0.006, silver)
			if shape == "lapwing": # The club's bird sits on the lid, crest and all.
				made.lathe([Vector2(0.084, 0), Vector2(0.05, 0.022), Vector2(0, 0.028)], up + Vector3(0, high, 0), silver)
				made.ball(Vector3(0.05, 0.045, 0.036), up + Vector3(0, high + 0.05, 0), silver)
				made.ball(Vector3.ONE * 0.026, up + Vector3(0.022, high + 0.078, 0), silver)
				made.tube([up + Vector3(0.016, high + 0.088, 0), up + Vector3(-0.004, high + 0.102, 0), up + Vector3(-0.022, high + 0.12, 0)], 0.0025, silver)
		"bowl":
			made.lathe([Vector2(0.05, 0), Vector2(0.03, 0.02), Vector2(0.03, high * 0.3), Vector2(0.09, high * 0.5), Vector2(0.125, high), Vector2(0.119, high), Vector2(0.085, high * 0.54), Vector2(0, high * 0.42)], up, silver, Vector3.ZERO, 28)
		"plate":
			made.lathe([Vector2(0, 0), Vector2(0.09, 0.002), Vector2(0.112, 0.014), Vector2(0.11, 0.018), Vector2(0.088, 0.008), Vector2(0, 0.006)], up + Vector3(0, high * 0.62, -0.01), silver, Vector3(80, 0, 0), 32)
		"ball":
			made.lathe([Vector2(0.045, 0), Vector2(0.012, 0.03), Vector2(0.012, high - 0.13), Vector2(0.04, high - 0.11), Vector2(0, high - 0.12)], up, silver)
			made.ball(Vector3.ONE * 0.13, up + Vector3(0, high - 0.055, 0), "#e07a3a r0.4", Vector3.ZERO, 20)
			for turn: float in [0.0, 60.0, 120.0]:
				made.lathe([Vector2(0.0655, -0.001), Vector2(0.0662, 0), Vector2(0.0655, 0.001)], up + Vector3(0, high - 0.055, 0), GymClub.INK, Vector3(90, turn, 0), 28)
