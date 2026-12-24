class_name LibWallsSpy
extends Prop
## A spy hole with a sliding cover. The eye goes to the far side of the wall, or of
## whatever stands against it. Through some of them there is, once, something that
## nobody inside the room can see.
##
## Its origin is on the floor at the wall, and +Z is the side the player stands on.

const HOLE := Vector3(0, 1.62, 0.0)
const TURN := 34.0
const NOD := 20.0
const SEEN := "walls_spied"

@export var room := "the hall"
## What is there once: "lamp", "umbrella", "chair", "dart" or "light". May be empty.
@export var trick := ""
@export var trick_at := Vector3(0, 0, -4)

var _station: PropStation
var _cover: Node3D
var _mask: CanvasLayer
var _dark: ShaderMaterial
var _look := Vector2.ZERO
var _out := 0.3
var _there: Node3D
var _spent := 0.0


func _ready() -> void:
	_cover = pivot(HOLE + Vector3(0, 0, 0.016))
	cylinder(0.034, 0.007, Vector3.ZERO, "lib_brass_loose", _cover).rotation.x = PI / 2.0
	cylinder(0.006, 0.02, Vector3(0.0, -0.018, 0.008), "lib_brass_loose", _cover).rotation.x = PI / 2.0
	cylinder(0.024, 0.004, HOLE + Vector3(0, 0, 0.0135), "#050506 r1").rotation.x = PI / 2.0
	var label := words(room.trim_prefix("the ").to_upper(), 0.0135, HOLE + Vector3(0, -0.17, 0.0168), Color("1c1a18"), "serif_bold")
	label.pixel_size = minf(label.pixel_size, 0.21 / label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	label.visibility_range_end = 6.0
	_station = station("Look into " + room, "[Move]  Look about      [Esc]  Step back", Vector3(0.26, 0.34, 0.12), HOLE + Vector3(0, -0.04, 0.06), HOLE + Vector3(0, 0, -0.35), HOLE + Vector3(0, 0, -2))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _begin() -> void:
	_look = Vector2.ZERO
	_spent = 0.0
	_out = _reach()
	_aim()
	sound("lib_walls_cover", HOLE, -8.0)
	create_tween().tween_property(_cover, ^"position:x", 0.052, 0.25).set_trans(Tween.TRANS_SINE)
	_mask = CanvasLayer.new()
	_mask.layer = 0
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark = ShaderMaterial.new()
	_dark.shader = load("res://game/props/lib/walls_mask.gdshader") as Shader
	_dark.set_shader_parameter(&"open", 0.0)
	sheet.material = _dark
	_mask.add_child(sheet)
	add_child(_mask)
	var opening := create_tween()
	opening.tween_interval(Player.STATION_SECONDS)
	opening.tween_method(func(now: float) -> void: _dark.set_shader_parameter(&"open", now), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	fact("lib_walls_spy")
	if not trick.is_empty() and trick not in _seen():
		_there = _set_out()
	set_process(true)


func _end() -> void:
	set_process(false)
	_mask.queue_free()
	_mask = null
	if not is_inside_tree():
		return
	create_tween().tween_property(_cover, ^"position:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	sound("lib_walls_cover", HOLE, -12.0, 0.9)
	if _there != null:
		if _spent > 2.0:
			_seen().append(trick)
		_there.queue_free()
		_there = null


func _seen() -> Array:
	return LibWallsKit.memory(self).get_or_add(SEEN, [])


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look += (event as InputEventMouseMotion).screen_relative * Vector2(-1, -1) * 0.06
	elif event.is_action_pressed(&"interact") and _spent > 0.4:
		_station.leave()


func _process(delta: float) -> void:
	_spent += delta
	var stick := _station.stick()
	_look += Vector2(-stick.x, -stick.y) * 40.0 * delta
	_look = _look.clamp(Vector2(-TURN, -NOD), Vector2(TURN, NOD))
	_aim()
	var room_size := get_viewport().get_visible_rect().size
	_dark.set_shader_parameter(&"aspect", room_size.x / room_size.y)
	if _there != null:
		_move_trick(delta)


func _aim() -> void:
	# The eye leans across the hole a little as it looks to one side.
	var lean := Vector3(-sin(deg_to_rad(_look.x)) * 0.05, 0, 0)
	var turn := Basis.from_euler(Vector3(deg_to_rad(_look.y), deg_to_rad(_look.x), 0))
	_station.aim(global_transform * Transform3D(turn, HOLE + lean + Vector3(0, 0, -_out)))


## How far the hole goes: through the wall, and the back of any case standing against it.
func _reach() -> float:
	var space := get_world_3d().direct_space_state
	for far: float in [1.1, 0.75, 0.5]:
		var from := to_global(HOLE + Vector3(0, 0, -far))
		var query := PhysicsRayQueryParameters3D.create(from, to_global(HOLE), 1)
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return 0.3
		var gone := from.distance_to(hit.position)
		if gone > 0.02:
			return far - gone + 0.04
	return 0.3


## Puts the thing where there is room for it, or as near as it gets.
func _set_out() -> Node3D:
	var thing := Node3D.new()
	thing.top_level = true
	add_child(thing)
	var at := trick_at
	if trick in ["chair", "umbrella", "lamp"]:
		at = _clear(trick_at)
	thing.global_transform = Transform3D(global_basis, to_global(at))
	match trick:
		"chair": # It faces the wall, as if somebody had been watching the hole.
			var chair := (load("res://game/props/generated/lib_walls_chair.tscn") as PackedScene).instantiate() as Node3D
			for shape: Node in chair.find_children("*", "CollisionShape3D", true, false):
				(shape as CollisionShape3D).disabled = true
			thing.add_child(chair)
		"umbrella":
			_umbrella(thing)
		"lamp":
			lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.03, 0.03), Vector2(0.014, 0.3), Vector2(0, 0.3)], Vector3.ZERO, "lib_brass_loose", thing)
			var shade := lathe([Vector2(0.14, 0), Vector2(0.145, 0.01), Vector2(0.1, 0.09), Vector2(0.04, 0.12), Vector2(0, 0.12)], Vector3(0, 0.28, 0), "#4f7ae0 r0.2 g1.6", thing)
			shade.name = "Shade"
			var glow := lamp(Vector3(0, 0.4, 0.25), Color("ffcf94"), 1.3, 5.0, thing)
			glow.name = "Glow"
		"dart":
			var fold := part(Shapes.prism(PackedVector2Array([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.0, 0.26)]), 0.002, Blocks.material("#efe6cc r0.9 g0.25")), Vector3.ZERO, thing)
			fold.rotation.x = -PI / 2.0
		"light":
			var glow := lamp(Vector3.ZERO, Color("ffb56a"), 2.4, 4.6, thing)
			glow.name = "Glow"
			ball(0.075, Vector3.ZERO, "#ff9e40 g1.6", thing).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.light_from_probes(thing)
	return thing


## Open, and left to dry on its side, resting on its rim and its handle.
func _umbrella(thing: Node3D) -> void:
	var canopy := pivot(Vector3(0, 0.385, 0), thing)
	canopy.rotation = Vector3(0, 0.5, 0.87)
	var dome: Array[Vector2] = [Vector2(0.5, 0), Vector2(0.505, 0.006), Vector2(0.42, 0.13), Vector2(0.26, 0.21), Vector2(0.08, 0.25), Vector2(0, 0.25)]
	lathe(dome, Vector3.ZERO, "#2c4270 r0.55", canopy)
	lathe([Vector2(0, 0.24), Vector2(0.25, 0.2), Vector2(0.41, 0.12), Vector2(0.5, -0.004)], Vector3.ZERO, "#1a2440 r0.8", canopy)
	var ribs: Array[Array] = []
	for i: int in 8:
		var way := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
		for k: int in range(1, dome.size() - 1):
			ribs.append([Ironwork.rod(way * dome[k].x + Vector3.UP * (dome[k].y + 0.002), way * dome[k + 1].x + Vector3.UP * (dome[k + 1].y + 0.002), 0.005, "#6d86bc r0.6", 5), Vector3.ZERO])
	ribs.append([Ironwork.rod(Vector3(0, -0.5, 0), Vector3(0, 0.3, 0), 0.008, "#c9b98a r0.5", 8), Vector3.ZERO])
	ribs.append([Ironwork.rod(Vector3(0, -0.58, 0), Vector3(0, -0.44, 0), 0.014, "#8a4a22 r0.5", 8), Vector3.ZERO])
	part(Ironwork.join(ribs), Vector3.ZERO, canopy)
	cylinder(0.3, 0.002, Vector3(0.1, 0.003, 0.1), "#3a4048 r0.05 a0.45", thing) # It has been raining in here, a little.


func _move_trick(delta: float) -> void:
	match trick:
		"lamp":
			if _spent > 4.2:
				var glow := _there.get_node_or_null(^"Glow") as OmniLight3D
				if glow != null: # Somebody has finished for the night.
					glow.free()
					(_there.get_node(^"Shade") as MeshInstance3D).mesh.surface_set_material(0, Blocks.material("#22355c r0.3"))
					sound("switch", _there.position, -4.0, 0.8)
		"dart":
			_there.global_position += global_basis * Vector3(1.05, -0.17 + 0.1 * sin(_spent * 1.7), -0.35) * delta
			_there.global_basis = global_basis * Basis.from_euler(Vector3(0, -1.2, 0.25 * sin(_spent * 1.7)))
		"light": # Going away between the shelves.
			_there.global_position += global_basis * Vector3(0.12 * sin(_spent * 2.0), 0.03 * sin(_spent * 5.0), -0.42) * delta


## The nearest place to `wanted` where the floor is bare.
func _clear(wanted: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	for step: Vector2 in [Vector2.ZERO, Vector2(0.8, 0), Vector2(-0.8, 0), Vector2(0, 0.8), Vector2(0, -0.9), Vector2(1.4, -0.7), Vector2(-1.4, -0.7)]:
		var at := wanted + Vector3(step.x, 0, step.y)
		var query := PhysicsRayQueryParameters3D.create(to_global(at + Vector3.UP * 1.5), to_global(at + Vector3.DOWN * 0.3), 1)
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and (trick == "lamp" and hit.position.y - global_position.y > 0.6 or absf(hit.position.y - global_position.y) < 0.06):
			return to_local(hit.position)
	return wanted
