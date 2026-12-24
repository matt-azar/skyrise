class_name HauntedSafetyCoffin
extends HauntedProp
## A coffin with a bell on top and a cord inside, for customers who change their
## minds. Pull the cord, and it is answered. It always wants the last word.

const BELL_AT := Vector3(0.62, 1.62, 0.42)
const PATIENCE := 1.7

var rung := 0
var answers := 0

var _bell: Node3D
var _cord: Node3D
var _since := -1.0
var _busy := false


func _ready() -> void:
	_bell = pivot(BELL_AT)
	lathe([Vector2(0.052, -0.1), Vector2(0.048, -0.098), Vector2(0.034, -0.06), Vector2(0.026, -0.02), Vector2(0.012, -0.004), Vector2(0, 0)], Vector3.ZERO, "haunted_brass", _bell)
	ball(0.01, Vector3(0, -0.1, 0), "haunted_iron", _bell)
	_cord = pivot(BELL_AT)
	tube([Vector3(-0.02, -0.03, 0), Vector3(-0.05, -0.3, 0.0), Vector3(-0.05, -0.62, 0)], 0.004, "#8a7448 r0.9", _cord)
	lathe([Vector2(0, 0), Vector2(0.016, 0.005), Vector2(0.018, 0.04), Vector2(0.006, 0.06), Vector2(0, 0.06)], Vector3(-0.05, -0.68, 0), "haunted_wood", _cord)
	handle("Pull the bell cord", Vector3(0.16, 0.8, 0.16), BELL_AT + Vector3(-0.05, -0.32, 0), func(_by: Player) -> void: pull())
	handle("Listen at the lid", Vector3(1.4, 0.2, 0.5), Vector3(-0.2, 1.0, 0.4), func(_by: Player) -> void:
		Captions.say(self, "Breathing. It stops when you do." if answers == 0 else "Somebody inside is trying not to laugh."))
	set_process(false)


func pull() -> void:
	if _busy:
		return
	rung += 1
	_since = 0.0
	_swing("haunted_under_bell", -4.0)
	set_process(true)


func _process(delta: float) -> void:
	_since += delta
	if _since < PATIENCE:
		return
	set_process(false)
	_answer(rung + 1)


## The same number of rings, and one more.
func _answer(times: int) -> void:
	_busy = true
	rung = 0
	var house := HauntedHouse.of(self)
	for i: int in mini(times, 9):
		_swing("haunted_under_bell_below", -3.0)
		await get_tree().create_timer(0.55).timeout
	if answers == 0:
		Captions.say(self, String(HauntedTomb.written().bell))
	elif answers % 3 == 2:
		sound("haunted_under_lid_knock", Vector3(-0.3, 0.8, 0.4), -4.0)
		if house != null:
			house.gutter(global_position, 5.0)
	answers += 1
	_busy = false
	fact("haunted_safety_coffin")


func _swing(what: String, volume: float) -> void:
	sound(what, BELL_AT, volume, randf_range(0.98, 1.02))
	for node: Node3D in [_bell, _cord]:
		var swing := node.create_tween()
		swing.tween_property(node, ^"rotation:z", 0.4 if node == _bell else 0.06, 0.07)
		swing.tween_property(node, ^"rotation:z", 0.0, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
