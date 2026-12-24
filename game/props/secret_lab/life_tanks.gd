class_name LabLifeTanks
extends LabLife
## Three tanks on a rack. One breathes, one gathers where it is touched, and in one
## it is snowing.

const SIZE := Vector2(0.5, 0.36)
const Y := 1.18
const Z := 0.202

var clock := 0.0
var has_air := true

var _paints: Array[ShaderMaterial] = []
var _finger := Vector2.ZERO
var _touch := 0.0
var _stir := 0.0
var _bubbles: AudioStreamPlayer3D
var _air_handle: Interactable
var _valve: Node3D


func _ready() -> void:
	remember()
	for i: int in 3:
		var paint := ShaderMaterial.new()
		paint.shader = preload("life_tank.gdshader")
		paint.set_shader_parameter(&"kind", i)
		paint.set_shader_parameter(&"size", SIZE)
		_paints.append(paint)
		var quad := QuadMesh.new()
		quad.size = SIZE
		quad.material = paint
		part(quad, _middle(i))
	_valve = pivot(Vector3(-0.6, 0.925, Z + 0.02))
	cylinder(0.018, 0.02, Vector3.ZERO, "#17130f r0.35", _valve).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.02, 0.003), Vector3(0, 0.008, 0.0105), "#e6dfc9 r0.6", _valve)
	_air_handle = handle("", Vector3(0.5, 0.42, 0.06), _middle(0) + Vector3(0, -0.04, 0.02), func(_player: Player) -> void: _breathe(not has_air, true))
	handle("Touch the glass", Vector3(SIZE.x, SIZE.y, 0.05), _middle(1) + Vector3(0, 0, 0.02), func(player: Player) -> void:
		var eye := to_local(player.camera.global_position)
		var way := global_basis.inverse() * -player.camera.global_basis.z
		var on := eye + way * ((Z - eye.z) / minf(way.z, -0.05)) - _middle(1)
		_finger = Vector2(on.x, on.y).clamp(-SIZE * 0.42, SIZE * 0.42)
		_touch = 5.0
		noise("lab_life_glass_tap", _middle(1), -16.0, 1.3)
		say("They come to see who it is."))
	handle("Give it a turn", Vector3(SIZE.x, SIZE.y, 0.05), _middle(2) + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		_stir = 1.0
		noise("lab_life_rod", _middle(2), -14.0, 0.6)
		say("It snows harder. In the house, somebody has left a light on."))
	_bubbles = loop("loop_lab_life_tanks", _middle(0), -14.0, 7.0)
	_breathe(true, false)
	every(0.7, func() -> void:
		var near := away() < 8.0
		set_process(near)
		if near and has_air and not _bubbles.playing:
			_bubbles.play()
		elif not near:
			_bubbles.stop())


static func _middle(i: int) -> Vector3:
	return Vector3((i - 1) * 0.6, Y, Z)


func capture() -> Variant:
	return has_air


func restore(state: Variant) -> void:
	_breathe(bool(state), false)


func _breathe(now: bool, by_hand: bool) -> void:
	has_air = now
	_air_handle.prompt = "Turn off the air" if now else "Turn on the air"
	_valve.rotation.z = 0.0 if now else PI / 2.0
	_paints[0].set_shader_parameter(&"air", 1.0 if now else 0.0)
	if by_hand:
		noise("click", _middle(0), -10.0, 0.8)
		if now:
			_bubbles.play()
		else:
			_bubbles.stop()
			say("The weed holds its breath.")


func _process(delta: float) -> void:
	clock += delta
	_touch = maxf(_touch - delta, 0.0)
	_stir = maxf(_stir - delta * 0.16, 0.0)
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"clock", clock)
	var gather: float = _paints[1].get_shader_parameter(&"gather") if _paints[1].get_shader_parameter(&"gather") != null else 0.0
	_paints[1].set_shader_parameter(&"gather", move_toward(gather, 1.0 if _touch > 0.0 else 0.0, delta * 0.7))
	_paints[1].set_shader_parameter(&"finger", _finger)
	_paints[2].set_shader_parameter(&"stir", _stir)
