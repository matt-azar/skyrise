class_name HauntedFrontLamp
extends HauntedProp
## A gas lamp to light: the post in the yard, and the lamps on the newels.
## Its still parts are data. The origin is the ground, or the newel's top.

@export var flame_at := Vector3(0, 2.7, 0)
@export var reach_at := Vector3(0, 1.2, 0)
@export var lit := false
@export var energy := 1.1
@export var reach := 7.0
@export var globe := 0.0
@export var moths := false

var _flame: HauntedFlame
var _use: Interactable
var _moths: Array[Node3D] = []
var _own := randf() * 9.0


func _ready() -> void:
	remember()
	_flame = HauntedFlame.add_to(self, flame_at, 2.4, energy, reach)
	if globe > 0.0:
		var glass := lathe([Vector2(0.03, 0), Vector2(globe * 0.8, globe * 0.4), Vector2(globe, globe), Vector2(globe * 0.8, globe * 1.65), Vector2(globe * 0.45, globe * 2.0)], flame_at + Vector3(0, -globe * 0.5, 0), "#f0dcc0 r0.25 a0.24")
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_use = handle("", Vector3(0.36, 0.7, 0.36), reach_at, func(_by: Player) -> void: set_lit(not lit, true))
	if moths:
		for i: int in 5:
			_moths.append(_moth())
	set_lit(lit)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	_flame.lit = now
	_use.prompt = "Turn down the lamp" if now else "Light the lamp"
	for moth: Node3D in _moths:
		moth.visible = now
	set_process(now and moths)
	if heard:
		sound("haunted_gas_on" if now else "haunted_gas_off", flame_at, -8.0)
		fact("haunted_front_lamp")


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 + _own
	for i: int in _moths.size():
		var speed := 1.3 + 0.37 * i
		var wide := 0.26 + 0.08 * sin(t * 0.7 + i * 2.0)
		var at := Vector3(cos(t * speed + i * 1.3) * wide, sin(t * 2.1 + i * 2.2) * 0.16 + 0.05, sin(t * speed * 1.13 + i) * wide)
		_moths[i].position = flame_at + at
		_moths[i].rotation.y = -t * speed - i * 1.3
		var flap := sin(t * (19.0 + i)) * 0.9
		(_moths[i].get_child(0) as Node3D).rotation.z = flap
		(_moths[i].get_child(1) as Node3D).rotation.z = -flap


func _moth() -> Node3D:
	var body := pivot(flame_at)
	for side: float in [-1.0, 1.0]:
		var wing := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, -0.012), Vector2(side * 0.032, -0.02), Vector2(side * 0.036, 0.008), Vector2(0, 0.012)]), 0.0006, Blocks.material("#b0a084 r1")), Vector3.ZERO, body)
		wing.rotation_order = EULER_ORDER_ZXY
		wing.rotation.x = PI / 2.0
	return body
