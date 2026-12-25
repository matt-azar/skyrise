class_name B13Scale
extends Prop
## A great pair of scales that stopped out of level, with a purse in the low pan.
## A coin in the other brings it level.

const TILT := 0.21
const ARM := 1.75
const HIGH := 3.42

var coin := false

var _beam: Node3D
var _pans: Array[Node3D] = []
var _coin: Node3D
var _handle: Interactable
var _lean := TILT
var _speed := 0.0


func _ready() -> void:
	var hall := B13Hall.of(self)
	var whole := pivot(Vector3.ZERO)
	whole.scale = Vector3.ONE * 0.82
	var bronze := hall.stone(Color("#3a3024"), 0.0, 0.55, 0.0, Vector2(0.95, 0))
	hall.put("scale_post", hall.stone(Color("#5d564c"), 0.6, 0.25), Vector3.ZERO, whole)
	_beam = pivot(Vector3(0, HIGH, 0), whole)
	hall.put("scale_beam", bronze, Vector3.ZERO, _beam)
	for i: int in 2:
		_pans.append(pivot(Vector3.ZERO, whole))
		hall.put("scale_pan", bronze, Vector3.ZERO, _pans[i])
	hall.put("sack", hall.stone(Color("#6b5a42"), 0.35, 0.3), Vector3(0, -1.6, 0), _pans[0]).scale = Vector3.ONE * 0.36
	_coin = hall.put("coin_big", hall.stone(Color("#6d5026"), 0.0, 0.9, 1.0), Vector3(0, -1.58, 0), _pans[1])
	_coin.scale = Vector3.ONE * 1.3
	_coin.hide()
	Blocks.add_shape(self, "Shape", Vector3(0.9, 2.8, 0.9), Vector3(0, 1.4, 0))
	_handle = handle("Push the pan down", Vector3(1.3, 0.8, 1.3), Vector3(ARM * 0.82, 1.6, 0), _use)
	remember()
	_pose()


func capture() -> Dictionary:
	return {"coin": coin}


func restore(state: Dictionary) -> void:
	coin = state.get("coin", false)
	_coin.visible = coin
	_lean = _rest()
	_pose()


func is_level() -> bool:
	return absf(_lean) < 0.02


func _rest() -> float:
	return 0.0 if coin else TILT


func _use(who: Player) -> void:
	if coin:
		coin = false
		Hands.of(who).take(B13Heap.coin(self))
	elif Hands.has(self, "b13_coin"):
		Hands.of(who).discard()
		coin = true
		sound("casino_back_coin", _handle.position, 0.0, 0.9)
	else:
		_speed -= 1.1
	_coin.visible = coin
	sound("deep_creak", Vector3(0, 2.8, 0), -6.0, 0.8)


func _physics_process(delta: float) -> void:
	_handle.prompt = "Take the coin" if coin else "Put the coin on the scale" if Hands.has(self, "b13_coin") else "Push the pan down"
	if absf(_lean - _rest()) < 0.0005 and absf(_speed) < 0.001:
		return
	_speed += ((_rest() - _lean) * 5.0 - _speed * 1.1) * delta
	_lean += _speed * delta
	_pose()


## The pan with the purse is on the left, and goes down with a positive lean.
func _pose() -> void:
	_beam.rotation.z = _lean
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_pans[i].position = _beam.position + Vector3(side * (ARM + 0.13) * cos(_lean), 0.04 + side * (ARM + 0.13) * sin(_lean), 0)
