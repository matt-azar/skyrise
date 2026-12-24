extends Prop
## A check writer: levers for the sum, a handle that bites it into the paper.

const ONES: Array[String] = ["", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN", "TWELVE", "THIRTEEN", "FOURTEEN", "FIFTEEN", "SIXTEEN", "SEVENTEEN", "EIGHTEEN", "NINETEEN"]
const TENS: Array[String] = ["", "", "TWENTY", "THIRTY", "FORTY", "FIFTY", "SIXTY", "SEVENTY", "EIGHTY", "NINETY"]

var digits: Array[int] = [0, 1, 4, 7]
var column := 3

var _station: PropStation
var _levers: Array[Node3D] = []
var _arm: Node3D
var _check: Node3D
var _line: Label3D
var _mark: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	rounded(Vector3(0.3, 0.05, 0.22), 0.01, Vector3(0, 0.025, 0), "#1f1d1c r0.35 m0.4")
	var top := rounded(Vector3(0.24, 0.1, 0.14), 0.02, Vector3(-0.02, 0.1, -0.03), "#3a201c r0.35 m0.3")
	top.rotation.x = 0.35
	for i: int in 4:
		var slot := box(Vector3(0.008, 0.08, 0.002), Vector3(-0.1 + i * 0.05, 0.112, 0.041), "#0c0c0c r0.8")
		slot.rotation.x = 0.35 - PI / 2.0 + 1.2
	box(Vector3(0.26, 0.004, 0.09), Vector3(0, 0.052, 0.1), "steel")
	BarMesh.merge(self)
	for i: int in 4:
		var lever := pivot(Vector3(-0.1 + i * 0.05, 0.09, 0.0))
		box(Vector3(0.006, 0.06, 0.006), Vector3(0, 0.06, 0.03), "steel", lever)
		ball(0.009, Vector3(0, 0.09, 0.03), "hotel_brass", lever)
		_levers.append(lever)
	_mark = cylinder(0.006, 0.004, Vector3.ZERO, "#e8c050 r0.3 g1")
	_arm = pivot(Vector3(0.135, 0.08, -0.04))
	tube([Vector3.ZERO, Vector3(0.03, 0.02, 0), Vector3(0.03, 0.09, 0.09)], 0.009, "steel", _arm)
	ball(0.018, Vector3(0.03, 0.1, 0.1), "#16171a r0.3", _arm)
	_check = pivot(Vector3(-0.01, 0.0565, 0.13))
	box(Vector3(0.24, 0.0012, 0.1), Vector3.ZERO, "#cfe0c8 r0.7", _check)
	for text: Array in [["CORN & HARBOR TRUST", 0.011, Vector3(-0.045, 0.001, -0.036), "serif_bold"], ["Pay to  the bearer, whoever you are", 0.01, Vector3(-0.03, 0.001, -0.014), "script"]]:
		words(text[0], text[1], text[2], Color("24402e"), text[3], _check).rotation.x = -PI / 2.0
	_line = words("", 0.0115, Vector3(0, 0.001, 0.014), Color("a02c28"), "bold", _check)
	_line.rotation.x = -PI / 2.0
	_station = station("Write a check", "[A] [D]  Choose a lever      [W] [S]  Move it      [Space]  Pull the handle", Vector3(0.36, 0.26, 0.34), Vector3(0, 0.13, 0.03), Vector3(0, 0.46, 0.4), Vector3(0, 0.08, 0.04))
	_station.pressed.connect(_on_pressed)
	_show()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return digits


func restore(state: Variant) -> void:
	digits.assign((state as Array).map(func(value: Variant) -> int: return int(value)))
	_show()


func sum() -> int:
	return digits[0] * 1000 + digits[1] * 100 + digits[2] * 10 + digits[3]


static func spelled(value: int) -> String:
	if value == 0:
		return "NOTHING"
	var made: Array[String] = []
	@warning_ignore("integer_division")
	var thousands := value / 1000
	@warning_ignore("integer_division")
	var hundreds := value / 100 % 10
	var rest := value % 100
	if thousands > 0:
		made.append(ONES[thousands] + " THOUSAND")
	if hundreds > 0:
		made.append(ONES[hundreds] + " HUNDRED")
	if rest > 0:
		@warning_ignore("integer_division")
		made.append(ONES[rest] if rest < 20 else (TENS[rest / 10] + ("-" + ONES[rest % 10] if rest % 10 > 0 else "")))
	return " ".join(made)


func punch() -> void:
	if _busy:
		return
	_busy = true
	sound("vault_check", Vector3(0, 0.1, 0), -4.0)
	var tween := create_tween()
	tween.tween_property(_arm, "rotation:x", 0.7, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _line.text = "EXACTLY %s\nDOLLARS AND NO CENTS" % spelled(sum()))
	tween.tween_property(_arm, "rotation:x", 0.0, 0.35)
	tween.tween_callback(func() -> void:
		_busy = false
		Captions.say(self, "Exactly %s dollars. Good at any bank that is still a bank." % spelled(sum()).to_lower()))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		column = posmod(column - 1, 4)
	elif event.is_action_pressed(&"right"):
		column = posmod(column + 1, 4)
	elif event.is_action_pressed(&"forward", true):
		digits[column] = mini(digits[column] + 1, 9)
	elif event.is_action_pressed(&"back", true):
		digits[column] = maxi(digits[column] - 1, 0)
	elif event.is_action_pressed(&"fire"):
		punch()
		return
	else:
		return
	sound("vault_tick", Vector3(0, 0.1, 0), -8.0, 0.8)
	_show()


func _show() -> void:
	for i: int in 4:
		_levers[i].rotation.x = lerpf(0.55, -0.5, digits[i] / 9.0)
	_mark.position = _levers[column].position + Vector3(0, -0.025, 0.055)
	if not _busy:
		_line.text = "%d %d %d %d" % [digits[0], digits[1], digits[2], digits[3]]
