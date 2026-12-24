extends Prop
## The bar's till. It rings, and its drawer holds one slip of paper.

const MODEL := "res://art/models/CashRegister_01/CashRegister_01.gltf"
const SIZE := 0.8

var is_open := false
var slip := "bowling_bar/iou" ## What lies in the drawer.

var _drawer: Node3D
var _shut := 0.0
var _slip: Document
var _handle: Interactable


func _ready() -> void:
	remember()
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	Blocks.light_from_probes(model)
	_drawer = model.find_child("*drawer*", true, false) as Node3D
	_shut = _drawer.position.z
	_slip = Document.new()
	_slip.text = slip
	_slip.position = Vector3(0.05, 0.062, 0.1)
	_slip.rotation.y = 0.25
	_slip.enabled = false
	_drawer.add_child(_slip)
	_handle = handle("Ring it up", Vector3(0.44, 0.44, 0.3), Vector3(0.06, 0.24, 0.02), func(_player: Player) -> void: _slide(not is_open))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	_slip.enabled = now
	_handle.prompt = "Close the drawer" if now else "Ring it up"
	var to := _shut + (0.2 if now else 0.0)
	if instant:
		_drawer.position.z = to
		return
	sound("bowling_bar_till" if now else "door_close", Vector3(0, 0.2, 0.2), -7.0 if now else -14.0, 1.0 if now else 1.7)
	create_tween().tween_property(_drawer, "position:z", to, 0.28).set_trans(Tween.TRANS_BACK if now else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
