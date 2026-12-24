extends Prop
## A little door in the paneling with a slot behind it, through which the staff can see
## from the passage if a course is finished. Somebody on the other side shuts it.

const AT := Vector3(0, 1.56, 0.0)
const SIZE := Vector2(0.26, 0.2)

var is_open := false

var _hinge: Node3D
var _shutter: Node3D
var _glow: MeshInstance3D
var _handle: Interactable
var _times := 0


func _ready() -> void:
	_glow = box(Vector3(0.15, 0.03, 0.004), AT + Vector3(0, 0, 0.006), "#ffcf8a g1.6")
	_shutter = pivot(AT + Vector3(-0.16, 0, 0.01))
	box(Vector3(0.16, 0.036, 0.003), Vector3.ZERO, "#8a6a34 r0.4 m0.8", _shutter)
	_hinge = pivot(AT + Vector3(-SIZE.x / 2.0, 0, 0.026))
	rounded(Vector3(SIZE.x, SIZE.y, 0.014), 0.004, Vector3(SIZE.x / 2.0, 0, 0), "rest_wood_loose", _hinge)
	tube([Vector3(0.03, -0.07, 0.008), Vector3(0.025, 0.02, 0.008), Vector3(0.06, 0.07, 0.008), Vector3(0.13, 0.05, 0.008), Vector3(0.2, 0.07, 0.008), Vector3(0.235, 0.02, 0.008), Vector3(0.23, -0.07, 0.008)], 0.0045, "#b08a45 r0.34 m0.85", _hinge)
	ball(0.011, Vector3(0.215, 0, 0.018), "#b08a45 r0.34 m0.85", _hinge)
	var inside := words("Look.\nWait.\nLook again.\nThen knock.", 0.019, Vector3(SIZE.x / 2.0, 0, -0.0085), Color("e4d8bb"), "hand", _hinge)
	inside.rotation.y = PI
	inside.visibility_range_end = 3.0
	_handle = handle("Open the little door", Vector3(SIZE.x + 0.04, SIZE.y + 0.04, 0.1), AT + Vector3(0, 0, 0.05), func(_player: Player) -> void: swing(not is_open))
	_shutter.position.x = AT.x - 0.16
	_shutter.hide()


func swing(now: bool) -> void:
	is_open = now
	_handle.prompt = "Shut the little door" if now else "Open the little door"
	sound("drawer_open" if now else "drawer_close", AT, -18.0, 1.6)
	create_tween().tween_property(_hinge, ^"rotation:y", -2.1 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if not now:
		return
	_times += 1
	_shutter.show()
	_shutter.position.x = AT.x - 0.16
	await get_tree().create_timer(1.3, false).timeout
	if not is_open:
		return
	sound("restaurant_salon_slot", AT, -10.0)
	create_tween().tween_property(_shutter, ^"position:x", AT.x, 0.32)
	await get_tree().create_timer(0.9, false).timeout
	Captions.say(self, ["A slot into the passage. Somebody on the other side has shut it.", "Shut again. They are quick.", "This time it was shut politely."][mini(_times - 1, 2)])
