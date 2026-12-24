class_name MobyHoldThing
extends Prop
## A small thing that does one thing: its words change each time, with a sound. The shape
## comes from the data, or from a `shape` of MobyHoldBelongings.

@export var prompt := "Look"
@export var lines: Array = []
@export var noise := "moby_hold_wood"
@export var shape := ""
@export var color := ""
@export var reach := Vector3(0.24, 0.2, 0.24)
@export var at := Vector3(0, 0.08, 0)
## What else happens: "whiff" (a breath of smoke) or "mew" (a cat, somewhere above).
@export var also := ""

var _next := 0
var _smoke: MeshInstance3D


func _ready() -> void:
	if not shape.is_empty():
		var kit := MobyHoldKit.new()
		MobyHoldBelongings.put(kit, shape, Vector3.ZERO, 0.0, color)
		add_child(kit.node(SMALL_REACH))
	handle(prompt, reach, at, _use)


func _use(_player: Player) -> void:
	sound(noise, at, -6.0, randf_range(0.95, 1.06))
	if not lines.is_empty():
		Captions.say(self, String(lines[_next % lines.size()]))
		_next += 1
	if also == "mew" and _next % 3 == 2:
		get_tree().create_timer(1.6).timeout.connect(func() -> void: sound("moby_hold_mew", Vector3(2.0, 2.6, -2.0), -6.0))
	elif also == "whiff":
		_puff()


func _puff() -> void:
	if _smoke == null:
		_smoke = ball(0.05, at, "#a9a49a a0.28 r1")
		_smoke.visibility_range_end = 6.0
	_smoke.position = at + Vector3(0, 0.05, 0)
	_smoke.scale = Vector3.ONE * 0.4
	_smoke.transparency = 0.0
	_smoke.visible = true
	var up := create_tween().set_parallel()
	up.tween_property(_smoke, "position:y", at.y + 0.6, 2.6)
	up.tween_property(_smoke, "scale", Vector3(3.2, 1.8, 3.2), 2.6)
	up.tween_property(_smoke, "transparency", 1.0, 2.6)
	up.chain().tween_callback(func() -> void: _smoke.visible = false)
