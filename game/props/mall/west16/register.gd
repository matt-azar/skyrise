extends Prop
## A cash register. The drawer is always empty and the total is always wrong.

const Squash := preload("res://game/props/mall/west16/squash.gd")

@export var totals: PackedStringArray = ["$0.00"]
@export var plastic := "#d8cfbc r0.5"

var is_open := false

var _drawer: Node3D
var _total: Label3D
var _handle: Interactable
var _next := 0


func _ready() -> void:
	rounded(Vector3(0.42, 0.12, 0.42), 0.012, Vector3(0, 0.06, 0), plastic)
	rounded(Vector3(0.4, 0.1, 0.26), 0.02, Vector3(0, 0.165, 0.05), plastic).rotation.x = 0.22
	rounded(Vector3(0.36, 0.12, 0.1), 0.012, Vector3(0, 0.25, -0.13), plastic)
	box(Vector3(0.3, 0.07, 0.004), Vector3(0, 0.25, -0.078), "#0c1a14 r0.2")
	box(Vector3(0.3, 0.07, 0.004), Vector3(0, 0.25, -0.182), "#0c1a14 r0.2")
	for i: int in 15:
		var key := box(Vector3(0.03, 0.014, 0.026), Vector3(-0.13 + i % 5 * 0.045, 0.222 - i / 5 * 0.0085, 0.0 + i / 5 * 0.042), "#4a2246 r0.5" if i % 5 == 4 else "#f8f4ea r0.5")
		key.rotation.x = 0.22
	box(Vector3(0.07, 0.014, 0.1), Vector3(0.14, 0.213, 0.045), "#d04030 r0.5").rotation.x = 0.22
	_total = words("", 0.045, Vector3(0, 0.25, -0.0755), Color("70ffb0"), "terminal")
	_drawer = pivot(Vector3(0, 0.055, 0.0))
	rounded(Vector3(0.38, 0.09, 0.012), 0.004, Vector3(0, 0, 0.21), "#b8b0a0 r0.5", _drawer)
	box(Vector3(0.36, 0.01, 0.34), Vector3(0, -0.035, 0.035), "#3a3c44 r0.6", _drawer)
	for x: float in [-0.18, -0.06, 0.06, 0.18]:
		box(Vector3(0.006, 0.06, 0.34), Vector3(x, 0, 0.035), "#3a3c44 r0.6", _drawer)
	Squash.parts(self)
	Squash.parts(_drawer)
	_handle = handle("", Vector3(0.44, 0.34, 0.46), Vector3(0, 0.17, 0.02), func(_player: Player) -> void: _ring())
	_show()


func _ring() -> void:
	is_open = not is_open
	if is_open:
		_next = (_next + 1) % totals.size()
	sound("mall_register" if is_open else "museum_off_drawer", Vector3(0, 0.1, 0.1), -6.0, 1.0 if is_open else 1.6)
	create_tween().tween_property(_drawer, "position:z", 0.24 if is_open else 0.0, 0.22 if is_open else 0.3).set_trans(Tween.TRANS_BACK if is_open else Tween.TRANS_SINE)
	_show()


func _show() -> void:
	_handle.prompt = "Close the drawer" if is_open else "Ring up a sale"
	_total.text = totals[_next]
