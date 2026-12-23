extends Prop
## A fume hood: a sash that slides, a fan and a light.

var raised := false
var fan := false

var _sash: Node3D
var _slide: Interactable
var _switch: Interactable
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _ribbon: Node3D


func _ready() -> void:
	remember()
	_sash = pivot(Vector3(0, 1.3, 0.33))
	box(Vector3(1.2, 0.72, 0.008), Vector3.ZERO, "glass", _sash)
	for y: float in [-0.36, 0.36]:
		box(Vector3(1.22, 0.035, 0.02), Vector3(0, y, 0), "#c9c4b4 r0.4", _sash)
	rounded(Vector3(0.4, 0.02, 0.03), 0.008, Vector3(0, -0.36, 0.025), "chrome", _sash)
	_slide = handle("", Vector3(1.2, 0.72, 0.04), Vector3.ZERO, func(_player: Player) -> void: _move(not raised), _sash)
	_light = lamp(Vector3(0, 1.75, 0.1), Color("f4f6e8"), 0.8, 1.8)
	_hum = loop("loop_museum_lab_fan", Vector3(0, 2.2, 0), -14.0, 12.0)
	_ribbon = pivot(Vector3(0.3, 1.7, 0.05))
	box(Vector3(0.012, 0.16, 0.001), Vector3(0, -0.08, 0), "#c03030", _ribbon)
	_switch = handle("", Vector3(0.14, 0.2, 0.06), Vector3(0.66, 1.35, 0.36), func(_player: Player) -> void:
		fan = not fan
		sound("breaker", Vector3(0.66, 1.35, 0.36), -14.0)
		_show())
	_show()
	_move(false, true)


func capture() -> Dictionary:
	return {"raised": raised, "fan": fan}


func restore(state: Dictionary) -> void:
	fan = state.get("fan", false)
	_show()
	_move(state.get("raised", false), true)


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_ribbon.rotation = Vector3(-1.1 - sin(time * 9.0) * 0.12, sin(time * 5.0) * 0.2, 0)


func _move(now: bool, instant := false) -> void:
	raised = now
	_slide.prompt = "Lower the sash" if now else "Raise the sash"
	var to := 1.86 if now else 1.3
	if instant:
		_sash.position.y = to
		return
	sound("museum_lab_sash", Vector3(0, 1.5, 0.33), -12.0)
	create_tween().tween_property(_sash, "position:y", to, 0.6).set_trans(Tween.TRANS_SINE)


func _show() -> void:
	_light.visible = fan
	_switch.prompt = "Switch off the fan" if fan else "Switch on the fan"
	set_process(fan)
	if fan:
		_hum.play()
	else:
		_hum.stop()
		_ribbon.rotation = Vector3.ZERO
