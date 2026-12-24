extends Prop
## A vanishing cabinet. Step in, pull the door shut, and step out of the other
## one. A hat hangs inside: shut the door on it and it goes across alone.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const GROUP := &"mall_magic_cabinet"
const WIDE := 1.02
const TALL := 2.06

## Whether the hat starts here.
@export var has_hat := false
## How far the door swings, in degrees.
@export var swing := 112.0

var is_open := true

var _hinge: Node3D
var _solid: CollisionShape3D
var _door_handle: Interactable
var _hat: MeshInstance3D
var _lamp: OmniLight3D
var _busy := false
var _carrying: Player # While they are between cabinets.
var _shade: CanvasLayer


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 1.2, 0.5))
	remember()
	_hinge = pivot(Vector3(-WIDE / 2.0, 0.06, 0.56))
	var join := Kit.Join.new()
	join.box(Vector3(WIDE, TALL, 0.035), Vector3(WIDE / 2.0, TALL / 2.0, 0), "#8e1f2c r0.35")
	for side: float in [-1.0, 1.0]:
		for y: float in [0.52, 1.52]:
			join.rounded(Vector3(0.74, 0.84, 0.016), 0.006, Vector3(WIDE / 2.0, y, side * 0.022), "#a82a36 r0.35")
			for edge: float in [-1.0, 1.0]:
				join.box(Vector3(0.018, 0.88, 0.02), Vector3(WIDE / 2.0 + edge * 0.38, y, side * 0.022), "brass")
				join.box(Vector3(0.78, 0.018, 0.02), Vector3(WIDE / 2.0, y + edge * 0.43, side * 0.022), "brass")
		join.ball(Vector3.ONE * 0.055, Vector3(WIDE - 0.07, 1.02, side * 0.05), "brass")
	join.add(Shapes.prism(_star(0.2, 0.085), 0.012, Blocks.material("#e8bc5a r0.3 m0.6 g0.15")), Vector3(WIDE / 2.0, 1.52, 0.034))
	join.add(Shapes.prism(_moon(), 0.012, Blocks.material("#e8bc5a r0.3 m0.6 g0.15")), Vector3(WIDE / 2.0, 0.52, 0.034))
	part(join.done(), Vector3.ZERO, _hinge)
	_solid = CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(WIDE, TALL, 0.06)
	_solid.shape = slab
	_solid.position = Vector3(0, 0.06 + TALL / 2.0, 0.56)
	add_child(_solid)
	_door_handle = handle("", Vector3(WIDE, TALL, 0.1), Vector3(WIDE / 2.0, TALL / 2.0, 0), _use_door, _hinge)
	for wall: Array in [[Vector3(0.9, 1.7, 0.06), Vector3(0, 1.0, -0.5)], [Vector3(0.06, 1.7, 0.8), Vector3(-0.5, 1.0, 0)], [Vector3(0.06, 1.7, 0.8), Vector3(0.5, 1.0, 0)]]:
		handle("Pull the door shut", wall[0], wall[1], _use_door)
	_hat = part(Kit.hat(), Vector3(0.28, 1.72, -0.42))
	_hat.rotation = Vector3(1.25, 0, 0.1)
	_hat.visible = has_hat
	_lamp = lamp(Vector3(0, 2.0, 0), Color("ffc890"), 0.55, 1.7)
	_turn(true, true)


func capture() -> Variant:
	return {"open": is_open or _busy, "hat": _hat.visible}


func restore(state: Variant) -> void:
	_hat.visible = bool(state.get("hat", has_hat))
	_turn(bool(state.get("open", true)), true)


func waved(_player: Player) -> void:
	if not _busy:
		_turn(not is_open)


func other() -> Prop:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node != self:
			return node as Prop
	return null


func holds(player: Player) -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < 0.5 and at.z > -0.55 and at.z < 0.42 and absf(at.y) < 0.5


func _use_door(player: Player) -> void:
	if _busy:
		return
	if is_open and holds(player):
		_vanish(player)
		return
	var at := to_local(player.global_position)
	if is_open and absf(at.x) < 0.85 and at.z >= 0.42 and at.z < 0.9:
		Captions.say(self, "Step all the way in to use the cabinet.")
		return
	_turn(not is_open)
	if not is_open: # Whatever was left inside goes on its own.
		_busy = true
		await get_tree().create_timer(0.5, false).timeout
		_busy = false
		_send_hat()
		sound("mall_magic_poof", Vector3(0, 1, 0), -20.0, 0.7)


func _send_hat() -> void:
	var twin := other()
	if twin == null:
		return
	var theirs := twin.get(&"_hat") as MeshInstance3D
	var mine := _hat.visible
	_hat.visible = theirs.visible
	theirs.visible = mine


func _vanish(player: Player) -> void:
	var twin := other()
	if twin == null:
		_turn(false)
		return
	_busy = true
	_carrying = player
	player.frozen = true
	twin.call(&"_turn", false, true)
	_turn(false)
	_shade = CanvasLayer.new()
	_shade.layer = 0
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.add_child(black)
	add_child(_shade)
	var dark := create_tween()
	dark.tween_interval(0.45)
	dark.tween_callback(func() -> void: sound("mall_magic_drumroll", Vector3(0, 1, 0), -14.0))
	dark.tween_property(black, "color:a", 1.0, 0.5)
	dark.tween_interval(0.95)
	await dark.finished
	_send_hat()
	var at := to_local(player.global_position)
	var spot := twin.to_global(Vector3(clampf(at.x, -0.15, 0.15), at.y, clampf(at.z, -0.15, 0.1)))
	player.place(spot + Vector3.UP * 0.02, twin.global_rotation.y + PI, 0.0)
	_carrying = null
	player.frozen = false
	fact("vanishing_cabinet")
	var light := create_tween()
	light.tween_interval(0.25)
	light.tween_property(black, "color:a", 0.0, 0.4)
	light.tween_callback(_shade.queue_free)
	_busy = false
	_turn(true, true)
	twin.call(&"_arrive")


func _arrive() -> void:
	_busy = true
	await get_tree().create_timer(0.55, false).timeout
	_busy = false
	_turn(true)
	Kit.sparkle(self, Vector3(0, 1.6, 0.4))
	sound("mall_magic_sparkle", Vector3(0, 1.5, 0), -14.0)


func _exit_tree() -> void:
	if _carrying != null and is_instance_valid(_carrying):
		_carrying.frozen = false


func _turn(now: bool, instant := false) -> void:
	is_open = now
	_door_handle.prompt = "Close the cabinet" if now else "Open the door"
	_solid.set_deferred(&"disabled", now)
	_lamp.light_energy = 0.55 if now else 0.12
	var angle := -deg_to_rad(swing) if now else 0.0
	if instant:
		_hinge.rotation.y = angle
		return
	sound("creak" if now else "door_close", Vector3(0, 1, 0.5), -12.0, 1.0)
	create_tween().tween_property(_hinge, "rotation:y", angle, 0.7 if now else 0.45).set_trans(Tween.TRANS_SINE)


static func _star(big: float, small: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 16:
		var angle := TAU * i / 16.0
		points.append(Vector2(sin(angle), cos(angle)) * (small if i % 2 == 1 else (big if i % 4 == 0 else big * 0.7)))
	return points


static func _moon() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 17:
		var angle := lerpf(-2.2, 2.2, i / 16.0)
		points.append(Vector2(-cos(angle), sin(angle)) * 0.19)
	for i: int in range(1, 16):
		var angle := lerpf(1.75, -1.75, i / 16.0)
		points.append(Vector2(0.075 - cos(angle) * 0.158, sin(angle) * 0.158))
	return points
