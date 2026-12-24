extends Prop
## The judge's table: a score on flip cards, and a bell. The cards also turn by
## themselves after a landing, and nobody is sitting there.

const FLIP := 0.16
const WIDE := 0.15
const TALL := 0.21

var shown: Array[int] = [0, 0, 0] ## Tens, ones and tenths.

var _leaves: Array[Node3D] = []
var _digits: Array[Array] = [] # Front and back labels of each stack.
var _busy: Array[bool] = [false, false, false]
var _plunger: Node3D


func _ready() -> void:
	remember()
	add_to_group(GymClub.LISTENERS)
	for i: int in 3:
		var x := -0.3 + i * 0.19 + (0.05 if i == 2 else 0.0)
		var stand := pivot(Vector3(x, 0.79, -0.2))
		for face: float in [1.0, -1.0]: # The score shows on both sides.
			var card := rounded(Vector3(WIDE, TALL, 0.004), 0.002, Vector3(0, TALL / 2.0, face * 0.034), "#f1ece0 r0.6", stand)
			card.rotation.x = -face * 0.22
		var leaf := pivot(Vector3(0, TALL, 0), stand)
		for side: float in [-0.025, 0.025]:
			tube([Vector3(side * 2, -0.01, 0.012), Vector3(side * 2, 0.012, 0.0), Vector3(side * 2, -0.01, -0.012)], 0.002, "chrome", leaf)
		var both: Array = []
		for face: float in [1.0, -1.0]:
			var label := words("0", 0.2, Vector3(0, TALL / 2.0, face * 0.0385), Color("1c2b4a"), "bold", stand)
			label.basis = Basis(Vector3.UP, 0.0 if face > 0.0 else PI) * Basis(Vector3.RIGHT, -0.22)
			label.visibility_range_end = 16.0
			both.append(label)
		_leaves.append(stand)
		_digits.append(both)
		handle("Turn the card", Vector3(WIDE + 0.02, TALL + 0.04, 0.12), Vector3(x, 0.79 + TALL / 2.0, -0.2), func(_player: Player) -> void: flip(i, (shown[i] + 1) % 10))
	ball(0.011, Vector3(0.0 + 0.105, 0.8, -0.18), "#1c2b4a r0.5")
	# The bell.
	cylinder(0.045, 0.012, Vector3(0.52, 0.796, 0.05), "#1c2b4a r0.4")
	lathe([Vector2(0.043, 0), Vector2(0.041, 0.018), Vector2(0.028, 0.035), Vector2(0.0, 0.04)], Vector3(0.52, 0.804, 0.05), "chrome")
	_plunger = pivot(Vector3(0.52, 0.846, 0.05))
	cylinder(0.006, 0.014, Vector3.ZERO, "chrome", _plunger)
	handle("Ring the bell", Vector3(0.12, 0.1, 0.12), Vector3(0.52, 0.83, 0.05), func(_player: Player) -> void:
		sound("gym_hall_desk_bell", Vector3(0.52, 0.83, 0.05), -4.0)
		var press := create_tween()
		press.tween_property(_plunger, "position:y", 0.838, 0.04)
		press.tween_property(_plunger, "position:y", 0.846, 0.12)
		fact("gym_judge_bell"))


func capture() -> Dictionary:
	return {"shown": shown.duplicate()}


func restore(state: Dictionary) -> void:
	for i: int in 3:
		shown[i] = int(state.shown[i])
		_write(i)


func heard(what: StringName, details: Dictionary) -> void:
	if what != &"hall_landing":
		return
	var tenths := roundi(float(details.score) * 10.0)
	await get_tree().create_timer(1.6).timeout
	for i: int in 3:
		var wanted: int = [tenths / 100, tenths / 10 % 10, tenths % 10][i]
		if wanted != shown[i]:
			flip(i, wanted)
			await get_tree().create_timer(0.28).timeout


func flip(which: int, digit: int) -> void:
	shown[which] = digit
	sound("gym_hall_card", _leaves[which].position, -4.0, randf_range(0.94, 1.08))
	if _busy[which]:
		_write(which)
		return
	_busy[which] = true
	# A card swings over the rings from the front to the back.
	var card := pivot(Vector3(0, TALL, 0), _leaves[which])
	rounded(Vector3(WIDE, TALL, 0.003), 0.0015, Vector3(0, -TALL / 2.0, 0.036), "#f1ece0 r0.6", card)
	var old := words((_digits[which][0] as Label3D).text, 0.2, Vector3(0, -TALL / 2.0, 0.039), Color("1c2b4a"), "bold", card)
	old.visibility_range_end = 16.0
	_write(which)
	var turning := create_tween().set_trans(Tween.TRANS_SINE)
	turning.tween_property(card, "rotation:x", -PI, FLIP * 1.6).from(-0.1)
	turning.tween_callback(func() -> void:
		_busy[which] = false
		card.queue_free())


func _write(which: int) -> void:
	for label: Label3D in _digits[which]:
		label.text = str(shown[which])
