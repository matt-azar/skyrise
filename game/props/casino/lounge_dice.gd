class_name CasinoLoungeDice
extends Prop
## Poker dice on the bar: one chip a play, two throws, and any dice may be kept from the first.
## Pays are on the card. Playing well, the house keeps about five in a hundred.

const FACES: Array[String] = ["9", "10", "J", "Q", "K", "A"]
const HANDS: Array[Array] = [["Five of a kind", 10], ["Four of a kind", 2], ["Full house", 2], ["Straight", 2], ["Three of a kind", 1], ["Two pair", 0], ["One pair", 0], ["Nothing", 0]]
const SPOTS := 0.066

var faces: Array[int] = [5, 5, 4, 3, 0]
var kept: Array[bool] = [false, false, false, false, false]
var throws := 0 ## 0 before a game, 1 after the first throw.
var played := 0

var _station: PropStation
var _dice: Array[Node3D] = []
var _marks: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 5:
		var die := pivot(_spot(i))
		rounded(Vector3.ONE * 0.034, 0.005, Vector3.ZERO, "#efe4c8 r0.35", die)
		# Each face's words stand on the side that is up when the die is turned to it.
		for face: int in 6:
			var label := words(FACES[face], 0.021, Vector3.ZERO, Color("a3182a") if face in [1, 3, 5] else Color("1b2340"), "sign", die)
			label.transform = Transform3D(_turn(face).inverse() * Basis(Vector3.RIGHT, -PI / 2.0), _turn(face).inverse() * Vector3(0, 0.0176, 0))
			label.visibility_range_end = 1.8
		_dice.append(die)
		var mark := cylinder(0.026, 0.003, _spot(i) + Vector3(0, -0.018, 0.0), "#ffc978 g2")
		_marks.append(mark)
	words("POKER DICE   ONE CHIP", 0.017, Vector3(0, 0.0165, -0.125), Color("ffe2a4"), "sign").rotation.x = -PI / 2.0
	words("FIVE 10   FOUR 2   FULL HOUSE 2   STRAIGHT 2   THREE 1", 0.0105, Vector3(0, 0.0165, -0.1), Color("ffe2a4"), "sign_light").rotation.x = -PI / 2.0
	for i: int in 5:
		words(str(i + 1), 0.012, _spot(i) + Vector3(0, -0.0175, 0.04), Color("ffe2a4"), "sign_light").rotation.x = -PI / 2.0
	_station = station("Play poker dice", "", Vector3(0.42, 0.16, 0.34), Vector3(0, 0.07, 0), Vector3(0, 0.62, 0.42), Vector3(0, 0.0, -0.01))
	_station.field_of_view = 42.0
	_station.began.connect(func() -> void:
		Casino.stake(self)
		_hint())
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"faces": faces, "played": played}


func restore(state: Variant) -> void:
	played = int(state.get("played", 0))
	var old: Array = state.get("faces", faces)
	for i: int in 5:
		faces[i] = int(old[i])
	throws = 0
	kept.fill(false)
	_show()


static func _spot(i: int) -> Vector3:
	return Vector3((i - 2) * SPOTS, 0.032, 0.045)


## How a die lies with this face up.
static func _turn(face: int) -> Basis:
	return [Basis.IDENTITY, Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.BACK, PI / 2.0), Basis(Vector3.BACK, -PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0), Basis(Vector3.RIGHT, PI)][face]


func _hint() -> void:
	_station.say_hint("[Space]  Throw all five   Chips: %d" % Casino.chips(self) if throws == 0 else "[1] to [5]  Keep a die   [Space]  Throw the rest")


func _on_pressed(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"fire") and _station.is_held():
		throw()
	elif Captions.picked(event) in range(5) and throws == 1:
		keep(Captions.picked(event))


func keep(i: int) -> void:
	kept[i] = not kept[i]
	sound("casino_lounge_count", _spot(i), -8.0, 1.3 if kept[i] else 0.9)
	_show()


func throw() -> void:
	if _busy:
		return
	if throws == 0:
		if Casino.chips(self) < 1:
			Casino.stake(self)
		kept.fill(false)
	_busy = true
	sound("casino_lounge_dice", Vector3.ZERO, -2.0)
	var rolling: Array[int] = []
	for i: int in 5:
		if not kept[i]:
			faces[i] = randi_range(0, 5)
			rolling.append(i)
	var tween := create_tween()
	tween.tween_method(func(along: float) -> void:
		for i: int in rolling:
			var left := 1.0 - along
			_dice[i].position = _spot(i) + Vector3(0, absf(sin(along * 9.0 + i)) * 0.09 * left, -0.06 * left)
			_dice[i].basis = _turn(faces[i]) if along >= 1.0 else Basis.from_euler(Vector3(left * (11.0 + i), left * 7.0, left * (9.0 - i))) * _turn(faces[i]), 0.0, 1.0, 1.05)
	tween.tween_callback(_landed)


func _landed() -> void:
	_busy = false
	throws += 1
	if throws == 1 and false in kept:
		_show()
		_hint()
		Captions.say(self, "%s. Choose the dice to keep." % HANDS[rank(faces)][0], 3.0)
		return
	throws = 0
	played += 1
	kept.fill(false)
	var hand := rank(faces)
	var pays: int = HANDS[hand][1]
	Casino.pay(self, pays - 1)
	if pays > 1:
		sound("hotel_chips", Vector3.ZERO, -2.0)
	Captions.say(self, "%s. %s" % [HANDS[hand][0], "The house takes one chip." if pays == 0 else "Your chip back." if pays == 1 else "Pays %d." % pays], 4.0)
	_show()
	_hint()


## The place of a throw in `HANDS`.
static func rank(of: Array[int]) -> int:
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for face: int in of:
		counts[face] += 1
	var ends := counts[0] == 0 or counts[5] == 0
	counts.sort()
	counts.reverse()
	if counts[0] == 5:
		return 0
	if counts[0] == 4:
		return 1
	if counts[0] == 3:
		return 2 if counts[1] == 2 else 4
	if counts[0] == 2:
		return 5 if counts[1] == 2 else 6
	return 3 if ends else 7


func _show() -> void:
	for i: int in 5:
		_dice[i].transform = Transform3D(_turn(faces[i]), _spot(i))
		_marks[i].visible = kept[i]
