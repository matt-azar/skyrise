extends Prop
## A jack-in-the-box. Each push of the crank plays a little more of the tune.

const Kit := preload("res://game/props/mall/east15/kit.gd")

## Pop Goes the Weasel, in beats of a jig. [length, note].
const TUNE: Array[Array] = [
	[2, 0], [1, 0], [2, 2], [1, 2], [1, 4], [1, 7], [1, 4], [3, 0],
	[2, 0], [1, 0], [2, 2], [1, 2], [3, 4], [3, 0],
	[2, 0], [1, 0], [2, 2], [1, 2], [1, 4], [1, 7], [1, 4], [3, 0], [3, 9], [2, 2], [1, 5], [3, 4], [3, 0],
]
const POP := 22

var opened := false
var _at := 0
var _until := 0
var _wait := 0.0
var _crank: Node3D
var _lid: Node3D
var _card: Node3D
var _grip: Interactable


func _ready() -> void:
	Kit.gather(self)
	_lid = pivot(Vector3(0, 0.22, -0.11))
	rounded(Vector3(0.23, 0.02, 0.23), 0.006, Vector3(0, 0.01, 0.11), "#d8443c r0.4", _lid)
	_crank = pivot(Vector3(0.115, 0.12, 0))
	var kit := Kit.new()
	kit.rod(0.006, 0.03, Kit.turned(0.012, 0, 0, Vector3(0, 0, 90)), "#e8c060")
	kit.box(Vector3(0.006, 0.07, 0.012), Kit.at(0.026, 0.03, 0), "#e8c060")
	kit.rod(0.009, 0.04, Kit.turned(0.045, 0.06, 0, Vector3(0, 0, 90)), "#4a2246")
	part(kit.mesh(0.3, 0.4), Vector3.ZERO, _crank)
	_card = pivot(Vector3(0, 0.06, 0))
	box(Vector3(0.13, 0.085, 0.002), Vector3.ZERO, "#fbf0dc r0.8", _card)
	words("OUT FOR\nREPAIR", 0.022, Vector3(0, 0, 0.002), Color("4a2246"), "hand", _card)
	_card.visible = false
	_grip = handle("Turn the crank", Vector3(0.36, 0.3, 0.28), Vector3(0.03, 0.14, 0), _used)


func _used(_player: Player) -> void:
	if opened:
		opened = false
		_at = 0
		_until = 0
		_grip.prompt = "Turn the crank"
		create_tween().tween_property(_lid, "rotation:x", 0.0, 0.25)
		var down := create_tween()
		down.tween_property(_card, "position:y", 0.06, 0.2)
		down.tween_callback(func() -> void: _card.visible = false)
		sound("door_close", Vector3(0, 0.2, 0), -18.0, 2.0)
		return
	_until = mini(_until + 8, TUNE.size())


func _process(delta: float) -> void:
	if opened or _at >= _until:
		return
	_crank.rotation.x -= delta * 5.0
	_wait -= delta
	if _wait > 0.0:
		return
	sound("mall_toys_chime", Vector3(0, 0.15, 0), -12.0, pow(2.0, (float(TUNE[_at][1]) + 5.0) / 12.0))
	_wait = float(TUNE[_at][0]) * 0.17
	if _at == POP:
		opened = true
		_grip.prompt = "Close it"
		sound("mall_toys_spring", Vector3(0, 0.2, 0), -12.0)
		_card.visible = true
		create_tween().tween_property(_lid, "rotation:x", -1.9, 0.7).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(_card, "position:y", 0.29, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		Captions.say(self, "The doll is missing. There is a card on the spring.")
	_at += 1
