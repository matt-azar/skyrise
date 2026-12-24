extends Prop
## How many days the Annex has gone without a visitor. While nobody looks, after
## the player has been by, somebody turns it back to nothing.

const SINCE := 5610 # From July 8, 1947 to November 16, 1962.

var days := SINCE
var is_told := false

var _cards: Array[Node3D] = []
var _digits: Array[Label3D] = []


func _ready() -> void:
	remember()
	part(LabFrontKit.picture("days"), Vector3(0, 0, 0.017))
	for i: int in 4:
		var card := pivot(Vector3(-0.21 + i * 0.14, 0.095, 0.03))
		part(LabFrontKit.join([[Blocks.rounded_mesh(Vector3(0.12, 0.165, 0.004), 0.0015, "#26282a r0.5"), LabFrontKit.at(0, -0.0875, 0)],
			[Blocks.box_mesh(Vector3(0.12, 0.002, 0.005), "#0e0f10 r0.9"), LabFrontKit.at(0, -0.0875, 0)]]), Vector3.ZERO, card)
		for x: float in [-0.035, 0.035]:
			part(Shapes.tube(PackedVector3Array([Vector3(x, -0.012, 0.004), Vector3(x, 0.008, 0.006), Vector3(x, 0.012, -0.006), Vector3(x, -0.008, -0.01)]), 0.0025, Blocks.material("#b9bcbd r0.3 m0.9"), 6), Vector3.ZERO, card)
		_digits.append(words("0", 0.17, Vector3(0, -0.0875, 0.0035), Color("efe9d8"), "sign", card))
		_cards.append(card)
	handle("Turn a number", Vector3(0.62, 0.24, 0.08), Vector3(0, 0.01, 0.04), func(_player: Player) -> void:
		days = (days + 1) % 10000
		_flip(days))
	_show()
	FloorManager.when_complete(_wait)


func capture() -> Dictionary:
	return {"days": days, "told": is_told}


func restore(state: Dictionary) -> void:
	days = int(state.get("days", SINCE))
	is_told = bool(state.get("told", false))
	_show()


func _wait() -> void:
	var lab := SecretLab.of(self)
	while not is_told and lab != null and is_inside_tree():
		await get_tree().create_timer(0.5, false).timeout
		if is_inside_tree() and LabFrontKit.is_near(self, 5.0) and lab.is_watched(global_position + global_basis.z * 0.1):
			lab.when_unseen(self, Vector3(0, 0, 0.1), func() -> void:
				is_told = true
				days = 0
				_show(), 3.0)
			return


func _show() -> void:
	for i: int in 4:
		_digits[i].text = "%04d" % days
		_digits[i].text = _digits[i].text[i]


func _flip(now: int) -> void:
	var was := ""
	for digit: Label3D in _digits:
		was += digit.text
	var next := "%04d" % now
	sound("lab_front_flip", Vector3.ZERO, -6.0)
	for i: int in 4:
		if was[i] == next[i]:
			continue
		var turn := create_tween()
		turn.tween_property(_cards[i], "rotation:x", -1.5, 0.12)
		turn.tween_callback(func() -> void: _digits[i].text = next[i])
		turn.tween_property(_cards[i], "rotation:x", 0.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
