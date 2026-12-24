extends Prop
## Seven lockers in the bunk room. Each opens. The case is in the data.

const WIDE := 0.46
const REMARKS: Array[String] = [
	"A dress uniform, pressed. The trousers have a crease you could rule a line with.",
	"Eleven rocks. One of them has been knitted a hat.",
	"His shoes are labeled LEFT and RIGHT. So is the locker.",
	"A party dress and hiking boots. She has worn them together.",
	"An apron, a white coat and a second apron.",
	"Golf clubs. Every ball he owns is outside.",
	"One hanger.",
]

var _open: Array[bool] = []
var _doors: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _seen: Array[int] = []
var _hanger: Node3D
var _swing := 0.0
var _clock := 0.0
var _fallen := false
var _rock: Node3D


func _ready() -> void:
	set_process(false)
	for i: int in 7:
		var x := (3 - i) * WIDE
		_fill(i, x)
	MoonLivingKit.Squash.parts(self)
	for i: int in 7:
		var x := (3 - i) * WIDE
		var hinge := pivot(Vector3(x - WIDE / 2.0 + 0.012, 1.02, 0.2))
		rounded(Vector3(WIDE - 0.024, 1.8, 0.02), 0.008, Vector3(WIDE / 2.0 - 0.012, 0, 0), "#8fa392 r0.5", hinge)
		for slot: int in 4:
			box(Vector3(0.22, 0.008, 0.002), Vector3(WIDE / 2.0 - 0.012, 0.76 - slot * 0.024, 0.0105), "#2a2d2e r0.8", hinge)
		rounded(Vector3(0.022, 0.13, 0.024), 0.008, Vector3(WIDE - 0.07, 0.0, 0.02), "#d2571e r0.4", hinge)
		box(Vector3(0.27, 0.045, 0.002), Vector3(WIDE / 2.0 - 0.012, 0.56, 0.0105), "#e9ebe5 r0.5", hinge)
		words(MoonLivingKit.CREW[i], 0.026, Vector3(WIDE / 2.0 - 0.012, 0.56, 0.0125), Color("23302a"), "sign", hinge)
		MoonLivingKit.Squash.parts(hinge)
		_doors.append(hinge)
		_open.append(false)
		_uses.append(handle("Open the locker", Vector3(WIDE - 0.03, 1.75, 0.04), Vector3(WIDE / 2.0 - 0.012, 0, 0), func(_player: Player) -> void: _turn(i), hinge))


func _turn(i: int) -> void:
	_open[i] = not _open[i]
	sound("cupboard_open" if _open[i] else "cupboard_close", _doors[i].position, -8.0, 0.8)
	MoonLivingKit.swing(_doors[i], "y", -1.9 if _open[i] else 0.0, 0.55)
	_uses[i].prompt = "Close the locker" if _open[i] else "Open the locker"
	if not _open[i]:
		return
	if i not in _seen:
		_seen.append(i)
		Captions.say(self, REMARKS[i])
	if i == 6:
		_swing = 0.5
		set_process(true)
	elif i == 1 and not _fallen:
		_fallen = true # The top rock has been waiting for this. It takes its time.
		var fall := create_tween()
		fall.tween_property(_rock, "position", _rock.position + Vector3(0, 0.03, 0.26), 0.5)
		fall.tween_property(_rock, "position:y", 0.04, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(_rock, "position:z", 0.52, 1.35)
		fall.parallel().tween_property(_rock, "rotation:x", 3.0, 1.35)
		fall.tween_callback(func() -> void: sound("click", _rock.position, -2.0, 0.45))


func _process(delta: float) -> void:
	_clock += delta
	_swing *= exp(-0.12 * delta)
	_hanger.rotation.z = sin(_clock * 2.2) * _swing
	if _swing < 0.01:
		set_process(false)


func _garment(x: float, color: String, length: float, z := 0.0) -> void:
	rounded(Vector3(0.3, length, 0.055), 0.024, Vector3(x, 1.6 - length / 2.0, z), color)
	rounded(Vector3(0.4, 0.12, 0.05), 0.024, Vector3(x, 1.57, z), color)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.085, 0.5, 0.05), 0.024, Vector3(x + side * 0.165, 1.36, z + 0.012), color).rotation.z = side * 0.08


func _shoes(x: float, color: String) -> void:
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.085, 0.07, 0.25), 0.03, Vector3(x + side * 0.065, 0.16, 0.0), color)
		rounded(Vector3(0.08, 0.1, 0.1), 0.03, Vector3(x + side * 0.065, 0.2, -0.07), color)


func _fill(i: int, x: float) -> void:
	cylinder(0.009, WIDE - 0.03, Vector3(x, 1.7, 0), "#b4b9bb r0.3 m0.8").rotation.z = PI / 2.0
	match i:
		0:
			_garment(x, "#23303e r0.85", 0.95)
			for button: int in 4:
				ball(0.008, Vector3(x, 1.4 - button * 0.09, 0.03), "#c8a24a r0.3 m0.8")
			_shoes(x, "#141414 r0.2")
		1:
			rounded(Vector3(WIDE - 0.05, 0.015, 0.34), 0.004, Vector3(x, 1.18, 0), "#b4b9bb r0.4 m0.7")
			rounded(Vector3(WIDE - 0.05, 0.015, 0.34), 0.004, Vector3(x, 0.7, 0), "#b4b9bb r0.4 m0.7")
			for rock: int in 10:
				var stone := ball(0.045 + 0.008 * (rock % 3), Vector3(x - 0.13 + (rock % 5) * 0.066, (0.735 if rock < 5 else 1.215), -0.05 + 0.07 * (rock % 2)), ["#8d8a84 r1", "#6d6a66 r1", "#a8a49a r1"][rock % 3])
				stone.scale = Vector3(1, 0.75, 1.1)
			ball(0.05, Vector3(x - 0.06, 1.27, 0.02), "#a84e2a r0.95").scale.y = 0.6
			ball(0.015, Vector3(x - 0.06, 1.305, 0.02), "#e9ebe5 r0.95")
			_rock = pivot(Vector3(x + 0.09, 1.225, 0.08))
			ball(0.055, Vector3.ZERO, "#7d7a74 r1", _rock)
		2:
			_garment(x, "#d8dad2 r0.9", 1.15)
			_shoes(x, "#5a4030 r0.6")
			for side: float in [-1.0, 1.0]:
				box(Vector3(0.07, 0.018, 0.001), Vector3(x + side * 0.065, 0.165, 0.1262), "#a8321e r0.35")
				words("RIGHT" if side > 0.0 else "LEFT", 0.015, Vector3(x + side * 0.065, 0.165, 0.1275), Color("f4f0e6"), "sign")
		3:
			_garment(x, "#c89a34 r0.7", 0.85)
			lathe([Vector2(0.24, 0), Vector2(0.17, 0.2), Vector2(0.1, 0.42), Vector2(0.11, 0.5)], Vector3(x, 0.62, 0), "#c89a34 r0.7").scale = Vector3(0.85, 1, 0.45)
			_shoes(x, "#6a4a2c r0.85")
		4:
			_garment(x, "#eceee9 r0.9", 1.0, -0.06)
			_garment(x, "#6f7a3a r0.9", 0.8, 0.05)
			_shoes(x, "#e9ebe5 r0.6")
		5:
			lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.105, 0.02), Vector2(0.1, 0.72), Vector2(0.11, 0.75), Vector2(0.095, 0.76), Vector2(0, 0.7)], Vector3(x, 0.12, 0), "#a84e2a r0.8")
			for club: int in 4:
				var lean := (club - 1.5) * 0.045
				tube([Vector3(x + lean * 0.4, 0.8, 0), Vector3(x + lean, 1.22 + 0.04 * (club % 2), 0.02)], 0.005, "#b4b9bb r0.25 m0.85")
				rounded(Vector3(0.05, 0.06, 0.03), 0.012, Vector3(x + lean + 0.015, 1.24 + 0.04 * (club % 2), 0.03), "#5c3d28 r0.3" if club % 2 == 0 else "#b4b9bb r0.25 m0.85")
			_garment(x, "#d2571e r0.85", 0.4, -0.09)
		6:
			_hanger = pivot(Vector3(x, 1.71, 0))
			tube([Vector3(-0.01, 0.0, 0), Vector3(0.0, 0.014, 0), Vector3(0.012, 0.0, 0), Vector3(0, -0.03, 0), Vector3(0, -0.05, 0), Vector3(0.19, -0.13, 0), Vector3(-0.19, -0.13, 0), Vector3(0, -0.05, 0)], 0.003, "#b4b9bb r0.3 m0.8", _hanger)
