class_name MobyCabinWindow
extends Prop
## A stern window with small panes. The lower sash slides up. Wind, and a little
## of the snow, come in. The origin is on the ground under it, facing the room.

const SILL := 0.8
const WIDE := 1.44
const HIGH := 1.28

var is_open := false

var _sash: Node3D
var _handle: Interactable
var _wind: AudioStreamPlayer3D
var _snow: CPUParticles3D
var _tween: Tween


func _ready() -> void:
	remember()
	part(HotelParts.shared("moby_cabin_sash_upper", func() -> Array: return _leaf(false)), Vector3(0, SILL + HIGH / 2.0, 0.0))
	_sash = pivot(Vector3(0, SILL, 0.034))
	part(HotelParts.shared("moby_cabin_sash_lower", func() -> Array: return _leaf(true)), Vector3.ZERO, _sash)
	_handle = handle("", Vector3(WIDE, HIGH / 2.0 + 0.02, 0.06), Vector3(0, HIGH / 4.0, 0.02), func(_player: Player) -> void: _slide(not is_open), _sash)
	_wind = loop("loop_moby_cabin_window", Vector3(0, SILL + 0.3, 0), -9.0, 11.0)
	_snow = CPUParticles3D.new()
	_snow.position = Vector3(0, SILL + 0.4, 0.05)
	_snow.amount = 26
	_snow.lifetime = 3.2
	_snow.emitting = false
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(0.6, 0.12, 0.01)
	_snow.direction = Vector3(0, -0.1, 1)
	_snow.spread = 25.0
	_snow.gravity = Vector3(0, -0.35, 0)
	_snow.initial_velocity_min = 0.25
	_snow.initial_velocity_max = 0.75
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE * 0.008
	flake.material = _white()
	_snow.mesh = flake
	_snow.visibility_range_end = 9.0
	add_child(_snow)
	_show(true)


static func _white() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("c8d2dc")
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	return material


static func _leaf(lower: bool) -> Array:
	const PAINT := "#b9b3a2 r0.7"
	var high := HIGH / 2.0 + (0.02 if lower else 0.0)
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.box(0.05, high, 0.03, side * (WIDE / 2.0 - 0.025), 0, 0, PAINT, 0.004))
	parts.append(HotelParts.box(WIDE - 0.08, 0.055 if lower else 0.04, 0.03, 0, 0, 0, PAINT, 0.004))
	parts.append(HotelParts.box(WIDE - 0.08, 0.04, 0.03, 0, high - 0.04, 0, PAINT, 0.004))
	for i: int in 3:
		parts.append(HotelParts.box(0.02, high - 0.06, 0.02, (i - 1) * WIDE / 4.0, 0.03, 0, PAINT))
	parts.append(HotelParts.box(WIDE - 0.08, 0.02, 0.02, 0, high / 2.0, 0, PAINT))
	for i: int in 4: # Frost in the corners of some panes
		for row: int in 2:
			if (i * 3 + row * 5 + int(lower)) % 4 < 2:
				var side := -1.0 if i % 2 == 0 else 1.0
				var x := (i - 1.5) * WIDE / 4.0 + side * (WIDE / 8.0 - 0.01)
				var y := 0.05 + row * high / 2.0
				parts.append([Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(-side * 0.13, 0), Vector2(-side * 0.07, 0.02), Vector2(-side * 0.025, 0.05), Vector2(0, 0.12)]), 0.004, Blocks.material("#c9d3da r0.95 a0.75")), Transform3D(Basis.IDENTITY, Vector3(x, y, -0.008))])
	if lower:
		for side: float in [-1.0, 1.0]:
			parts.append(HotelParts.box(0.07, 0.014, 0.024, side * 0.36, 0.02, 0.022, "#9a7a3e r0.4 m0.85", 0.005))
	return parts


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show(true)


func _slide(now: bool) -> void:
	is_open = now
	sound("moby_cabin_window_up" if now else "moby_cabin_window_down", Vector3(0, SILL + 0.3, 0), -5.0)
	_show(false)


func _show(instant: bool) -> void:
	_handle.prompt = "Close the stern window" if is_open else "Open the stern window"
	_snow.emitting = is_open
	if is_open and not _wind.playing:
		_wind.play()
	elif not is_open:
		_wind.stop()
	if _tween != null:
		_tween.kill()
	var goal := SILL + (HIGH / 2.0 - 0.06 if is_open else 0.0)
	if instant:
		_sash.position.y = goal
		return
	_tween = create_tween()
	_tween.tween_property(_sash, "position:y", goal, 0.9 if is_open else 0.55).set_trans(Tween.TRANS_SINE)
