extends Prop
## The rabbit is out, says the sign. The mirror says otherwise.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const LAYER := 1 << (Theater.ONLY_ON_FILM - 1)

var _body: Node3D
var _head: Node3D
var _ears: Array[Node3D] = []
var _door: Node3D
var _next_twitch := 2.0
var _place := 0


func _ready() -> void:
	_door = pivot(Vector3(-0.42, 1.08, 0.3))
	var bars := Kit.Join.new()
	for x: float in [0.0, 0.4]:
		bars.box(Vector3(0.025, 0.42, 0.025), Vector3(x + 0.012, 0, 0), "wood")
	for y: float in [-0.2, 0.2]:
		bars.box(Vector3(0.4, 0.025, 0.025), Vector3(0.21, y, 0), "wood")
	for i: int in 7:
		bars.cylinder(0.003, 0.4, Vector3(0.06 + i * 0.05, 0, 0), "chrome")
	part(bars.done(), Vector3.ZERO, _door)
	_door.rotation.y = -1.7
	var open := handle("Close the hutch", Vector3(0.42, 0.44, 0.06), Vector3(0.21, 0, 0), func(_player: Player) -> void: pass, _door)
	open.used.connect(func(_player: Player) -> void:
		var shut := open.prompt == "Close the hutch"
		open.prompt = "Open the hutch" if shut else "Close the hutch"
		sound("creak", Vector3(0, 1.1, 0.3), -14.0, 1.7)
		create_tween().tween_property(_door, "rotation:y", 0.0 if shut else -1.7, 0.4))
	_body = pivot(Vector3(0.14, 0.9, 0.05))
	_body.visible = false # Until the player's eyes are known not to see it.
	var fur := "#fbf8f2 r1"
	var trunk := Kit.Join.new()
	trunk.ball(Vector3(0.2, 0.2, 0.28), Vector3(0, 0.1, -0.05), fur)
	trunk.ball(Vector3(0.16, 0.17, 0.16), Vector3(0, 0.1, 0.06), fur)
	trunk.ball(Vector3.ONE * 0.075, Vector3(0, 0.09, -0.2), fur)
	for side: float in [-1.0, 1.0]:
		trunk.ball(Vector3(0.06, 0.04, 0.12), Vector3(side * 0.06, 0.02, 0.1), fur)
		trunk.ball(Vector3(0.09, 0.13, 0.17), Vector3(side * 0.085, 0.07, -0.08), fur)
	part(trunk.done(), Vector3.ZERO, _body)
	_head = pivot(Vector3(0, 0.215, 0.09), _body)
	var face := Kit.Join.new()
	face.ball(Vector3(0.125, 0.12, 0.15), Vector3(0, 0.02, 0.01), fur)
	face.ball(Vector3(0.07, 0.06, 0.06), Vector3(0, 0.0, 0.07), fur)
	face.ball(Vector3(0.022, 0.014, 0.014), Vector3(0, 0.012, 0.1), "#e89aa8 r0.6")
	for side: float in [-1.0, 1.0]:
		face.ball(Vector3.ONE * 0.026, Vector3(side * 0.052, 0.04, 0.045), "#8a1c2c r0.1 g0.4")
		var ear := pivot(Vector3(side * 0.03, 0.065, -0.02), _head)
		ear.rotation.z = -side * 0.16
		var shape := Kit.Join.new()
		shape.ball(Vector3(0.05, 0.19, 0.022), Vector3(0, 0.09, 0), fur)
		shape.ball(Vector3(0.028, 0.15, 0.012), Vector3(0, 0.09, 0.008), "#f0b4bc r1")
		part(shape.done(), Vector3.ZERO, ear)
		_ears.append(ear)
	part(face.done(), Vector3.ZERO, _head)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).layers = LAYER
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(node as MeshInstance3D).visibility_range_end = 0.0


func _process(delta: float) -> void:
	var eyes := Kit.eyes(self)
	if eyes == null:
		return
	if not _body.visible:
		eyes.set_cull_mask_value(Theater.ONLY_ON_FILM, Kit.player_of(self) != null and Hands.has(self, "mall_specs") and eyes.get_cull_mask_value(Theater.ONLY_ON_FILM))
		_body.visible = true
	var away := Kit.distance(self)
	if away > 9.0:
		if away > 12.0 and _next_twitch > 0.0: # It moves about while nobody is near.
			_next_twitch = -1.0
			_place = (_place + 1) % 3
			_body.position = [Vector3(0.14, 0.9, 0.05), Vector3(-0.05, 1.36, 0.0), Vector3(0.0, 0.9, 0.12)][_place]
		return
	var at := _body.to_local(eyes.global_position) - _head.position
	_head.rotation.y = lerp_angle(_head.rotation.y, clampf(atan2(at.x, at.z), -1.4, 1.4), 1.0 - exp(-2.5 * delta))
	_head.rotation.x = lerpf(_head.rotation.x, clampf(-atan2(at.y, Vector2(at.x, at.z).length()), -0.5, 0.5), 1.0 - exp(-2.5 * delta))
	_next_twitch -= delta
	if _next_twitch <= 0.0:
		_next_twitch = randf_range(1.0, 4.0)
		var ear := _ears[randi() % 2]
		var tween := create_tween()
		tween.tween_property(ear, "rotation:x", -0.5, 0.07)
		tween.tween_property(ear, "rotation:x", 0.0, 0.15)
