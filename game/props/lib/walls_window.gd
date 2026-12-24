class_name LibWallsWindow
extends Prop
## A window in the middle of the building. The view is a lantern slide of the city
## in 1911, a real photograph, with a bulb behind it. It opens, and then one sees.

const PICTURE := "res://art/grand_library/walls/city_1911.webp"
const WIDE := 0.54
const TALL := 0.98
const SILL := 0.93

var is_open := false

var _leaves: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		var leaf := pivot(Vector3(way * WIDE, SILL + TALL / 2.0, 0.115))
		var glass := QuadMesh.new()
		glass.size = Vector2(WIDE - 0.02, TALL - 0.02)
		var paint := LibWallsKit.picture(PICTURE, 0.85)
		var share := (WIDE * 2.0 / TALL) / (1024.0 / 715.0)
		paint.uv1_scale = Vector3(share / 2.0, 1, 1)
		paint.uv1_offset = Vector3((1.0 - share) / 2.0 + side * share / 2.0, 0, 0)
		paint.albedo_color = Color(0.35, 0.35, 0.35)
		glass.material = paint
		part(glass, Vector3(-way * WIDE / 2.0, 0, 0), leaf).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wood: Array[Array] = []
		for x: float in [0.018, WIDE - 0.018]:
			wood.append([Ironwork.box(Vector3(0.036, TALL, 0.03), 0.006, "lib_oak_loose"), Vector3(-way * x, 0, 0)])
		for y: float in [-TALL / 2.0 + 0.018, TALL / 2.0 - 0.018]:
			wood.append([Ironwork.box(Vector3(WIDE, 0.036, 0.03), 0.006, "lib_oak_loose"), Vector3(-way * WIDE / 2.0, y, 0)])
		for y: float in [-0.16, 0.16]:
			wood.append([Ironwork.box(Vector3(WIDE, 0.016, 0.02), 0.0, "lib_oak_loose"), Vector3(-way * WIDE / 2.0, y, 0.002)])
		wood.append([Ironwork.box(Vector3(0.012, 0.06, 0.03), 0.004, "lib_brass_loose"), Vector3(-way * (WIDE - 0.02), -0.05, 0.026)])
		part(Ironwork.join(wood), Vector3.ZERO, leaf)
		_leaves.append(leaf)
	# What is behind it.
	ball(0.035, Vector3(0, 1.62, 0.06), "#fff0cc g4").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cylinder(0.014, 0.05, Vector3(0, 1.675, 0.06), "lib_brass_loose")
	tube([Vector3(0, 1.7, 0.06), Vector3(0, 1.8, 0.05), Vector3(0.1, 1.9, 0.03)], 0.004, "#1b1a19 r0.6")
	rounded(Vector3(0.3, 0.19, 0.004), 0.001, Vector3(0, 1.24, 0.024), "#e4d9bd r0.95")
	words("NEW YORK FROM THE RIVER, 1911\n\nNew bulb 1926, 1948, 1969, 1993.\nIf it goes out she will think\nthe city has.   - Night desk", 0.0165, Vector3(0, 1.24, 0.0265), Color("2a2622"), "typed").visibility_range_end = 5.0
	_handle = handle("Open the window", Vector3(1.1, 1.0, 0.1), Vector3(0, SILL + TALL / 2.0, 0.13), func(_player: Player) -> void: turn(not is_open))
	remember()


func turn(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Shut the window" if now else "Open the window"
	if not instant:
		sound("lib_walls_creak", Vector3(0, 1.4, 0.1), -16.0, 1.5)
	for side: int in 2:
		var goal := (-1.75 if side == 0 else 1.75) if now else 0.0
		if instant:
			_leaves[side].rotation.y = goal
		else:
			create_tween().tween_property(_leaves[side], ^"rotation:y", goal, 1.1).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	turn(bool(state), true)
