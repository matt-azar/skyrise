class_name MoonSuitsRack
extends MoonSuitsProp
## Seven hooks. Six people are out, and what they left hangs there. On the seventh hang a suit,
## a helmet and a pair of boots, and those are what the visitor goes out in.

const WIDE := 0.76 # As in tools/floors/moon_suits.py
const NAMES: Array[String] = ["BRANDYWINE", "CALLOWAY", "POKORNY", "SORRELL", "ACHTERBERG", "LAMB", "IVY"]
const LEFT: Array[Array] = [["liner", "f2efe4"], ["jacket", "8d9c86"], ["liner_2", "e6e2d2"], ["jacket_2", "c98a35"], ["liner", "f2efe4"], ["jacket", "6b4326"]]
const SHOES: Array[String] = ["3a2418", "7a5a3a", "2a2826", "a5482a", "5c4a3a", "d8d2c2"]
const LABELS: Array[String] = ["HOOK", "SHELF", "BOOTS", "HELMET", "GLOVES", "TOOLS", "SAMPLES", "TAPE"]

const BALL := Vector3(2 * WIDE - 0.22, 2.1365, 0.31)

var mints := 0
var labels := 0

var _suit: Node3D
var _ball: MeshInstance3D
var _rolled := -1.0 # Seconds since the ball left its place
var _rise := 0.0
var _tape: Node3D


func _ready() -> void:
	for i: int in 7:
		var x := (i - 3) * WIDE
		var name_words := words(NAMES[i], 0.052, Vector3(x, 2.0325, 0.409), PALE, "sign")
		name_words.visibility_range_end = 16.0
		if i < 6:
			var worn: Array = LEFT[i]
			MoonSuitsModels.add(self, worn[0], Vector3(x, 1.86, 0.20), null, Color(worn[1] as String))
			MoonSuitsModels.add(self, "shoes", Vector3(x, 0.106, 0.22), null, Color(SHOES[i])).rotation.y = [0.0, 0.12, 0.0, -0.3, 0.05, 0.5][i]
			MoonSuitsModels.piece(self, MoonSuitsModels.ROOM % "hanger", "Body", Vector3(x, 1.862, 0.20))
	MoonSuitsModels.add(self, "cap", Vector3(2 * WIDE + 0.12, 2.112, 0.20), null, Color("d2571e")).rotation.y = 0.35
	_suit = pivot(Vector3(3 * WIDE - 0.02, 0.104, 0.56))
	MoonSuitsModels.add_suit(self, Vector3.ZERO, _suit)
	MoonSuitsModels.add_helmet(self, Vector3.ZERO, _suit)
	# Small things over the hooks
	handle("Take a mint", Vector3(0.14, 0.18, 0.14), Vector3(WIDE - 0.17, 2.18, 0.26), func(_player: Player) -> void: _take_mint())
	_ball = ball(0.0215, BALL, "#f2f0e8 r0.35")
	handle("Drop a golf ball", Vector3(0.2, 0.12, 0.16), Vector3(2 * WIDE - 0.2, 2.15, 0.28), func(_player: Player) -> void: _drop_ball())
	_tape = pivot(Vector3(-WIDE, 0, 0))
	rounded(Vector3(0.15, 0.05, 0.05), 0.015, Vector3(-WIDE + 0.24, 2.14, 0.25), ORANGE)
	cylinder(0.036, 0.018, Vector3(-WIDE + 0.27, 2.172, 0.25), BLACK)
	handle("Print a label", Vector3(0.2, 0.12, 0.14), Vector3(-WIDE + 0.24, 2.16, 0.26), func(_player: Player) -> void: _punch())
	remember()
	_label()
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var base := MoonBase.of(self) if is_inside_tree() else null
	if base != null:
		base.suited_changed.connect(_show_suit)
		_show_suit(base.suited)


## The visitor wears the seventh suit.
func _show_suit(worn: bool) -> void:
	_suit.visible = not worn


func _take_mint() -> void:
	mints += 1
	sound("moon_suits_cup", Vector3(WIDE, 2.2, 0.3), -14.0, 1.6)


## It falls as things do here, and bounces for a good while.
func _drop_ball() -> void:
	if _rolled < 0.0:
		_rolled = 0.0
		_rise = 0.0
		set_process(true)


func _process(delta: float) -> void:
	_rolled += delta
	_ball.rotation.x += delta * 4.0
	if _rolled < 0.4: # Along the shelf and over its edge
		_ball.position.z = BALL.z + 0.2 * _rolled / 0.4
		return
	_ball.position.z += delta * 0.07
	_rise -= MoonBase.GRAVITY * delta
	_ball.position.y += _rise * delta
	if _ball.position.y < 0.0225 and _rise < 0.0:
		_ball.position.y = 0.0225
		_rise *= -0.74
		sound("moon_suits_wood", _ball.position, -24.0 + _rise * 7.0, 2.4)
		if _rise < 0.2:
			_rolled = -1.0
			_ball.position = BALL
			set_process(false)


func _punch() -> void:
	labels = labels % LABELS.size() + 1
	sound("moon_suits_relay", Vector3(-WIDE + 0.24, 2.2, 0.3), -8.0, 1.3)
	_label()
	if labels == 4:
		MoonBase.enter(self, "suits_labels")


func _label() -> void:
	for old: Node in _tape.get_children():
		old.queue_free()
	for i: int in labels:
		tape(LABELS[i], 0.022, Vector3(-0.2 + 0.32 * (i % 2), 2.03 - 0.045 * (i / 2), 0.03), _tape)


func capture() -> Dictionary:
	return {"mints": mints, "labels": labels}


func restore(state: Dictionary) -> void:
	mints = int(state.get("mints", 0))
	labels = clampi(int(state.get("labels", 0)), 0, LABELS.size())
	_label()
