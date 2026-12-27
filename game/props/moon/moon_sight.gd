class_name MoonSight
extends Node
## Leaves undrawn what the camera can't see. From outside, a room is drawn only when a line of
## sight goes into it through a port that looks large enough, and through its doorways. From inside, the other
## rooms and the land go in the same way. Hidden props still run, sound and keep their state.
##
## MoonBase makes it. The rooms and openings come from data/floors/moon_base.json. Doors that are
## shut can't be seen through. A port whose room isn't drawn has a lit blind in it, and the room
## hides what is behind it, such as the airlock from the north.

const WIDE := 0.135 # Radians an opening has to fill to be looked through from outside: 14 m from the largest port, 7 from the smallest.
const CLEAR := 1.4 # The blind is gone when the port fills this many times as much.
const CLOSE := 0.7 # In an opening, everything on both sides counts as seen.
const SPILL := 0.25 # How much wider than an opening one can look, for leaning and things in it.
const OUT := "outside"
const CAB := ""
const EVERY := 3 # Frames
## The outdoor parts between these sizes aren't drawn from more than REACH times their size.
const SMALL := 0.25
const LARGE := 1.6
const REACH := 65.0
const SHADOWS := 0.5 # Smaller things outside throw no shadow.
const TINY := 0.15 # Knobs and labels are left out sooner than Prop leaves them out.
const BLIND := Color("8f8c82")
const LINING := "Trim" # The props that line a room are named after it.
const SIDEWAYS := 1.35 # Half of how wide the player sees, in radians, with room for a quick turn.
const HIGH := 3.1 # How much of a room hides what is behind it.

var base: MoonBase
var shown: Dictionary[String, bool] = {} ## Which places are drawn now.

var _holes: Array[Dictionary] = [] # {"a", "b", "from", "to"}: the places it joins and its ends on the plan.
var _props: Dictionary[String, Array] = {}
var _walls: Array[Array] = [] # [the wall, the place on one side, the place on the other]
var _blinds: Dictionary[String, Array] = {}
var _boxes: Dictionary[String, OccluderInstance3D] = {}
var _ground: MoonGround
var _count := 0
var _all := false
var _elevator: Elevator


func _ready() -> void:
	set_process(false)
	add_to_group(CctvRecorder.SPARING)
	for room: Dictionary in Building.read_json(MoonBase.FLOOR).rooms:
		_make_box(room)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_inside_tree():
		return
	var plan := Building.read_json(MoonBase.FLOOR)
	var walls := base.get_parent().get_node(^"Generated/Walls")
	for wall: Dictionary in plan.walls:
		var from := Vector2(wall.from[0], wall.from[1])
		var way := (Vector2(wall.to[0], wall.to[1]) - from).normalized()
		var side := way.orthogonal() * 0.4
		for hole: Dictionary in wall.get("openings", []):
			var at := from + way * float(hole.at)
			var half := float(hole.width) / 2.0 + SPILL
			_holes.append({"a": _place(at + side), "b": _place(at - side), "from": at - way * half, "to": at + way * half, "at": at, "side": side.normalized(), "width": float(hole.width),
				"door": walls.get_node_or_null(String(wall.id).to_pascal_case() + "/" + String(hole.id).to_pascal_case()) as Door})
			if hole.kind == "window":
				_hang_blind(_holes[-1], hole)
	for node: Node in base.get_parent().get_node(^"Generated/Props").get_children():
		var prop := node as Node3D
		if prop == null or not prop.visible:
			continue
		_tidy(prop)
		var place := OUT
		if prop.is_in_group(MoonBase.OUT_HERE) or prop is MoonGround:
			_trim(prop)
		else:
			place = base.place_of(prop.global_position + Vector3.UP * 0.1)
			if String(prop.name).begins_with(LINING):
				place = String(prop.name).trim_prefix(LINING).to_snake_case()
			elif place in [OUT, CAB] or not _fits(prop, place):
				continue
		if not _props.has(place):
			_props[place] = []
		_props[place].append(prop)
		if prop is MoonGround:
			_ground = prop as MoonGround
	for wall: Dictionary in plan.walls: # Those of the airlock stay, as one can look through its hatches.
		var middle := Vector2(wall.from[0] + wall.to[0], wall.from[1] + wall.to[1]) / 2.0
		var side := (Vector2(wall.to[0], wall.to[1]) - Vector2(wall.from[0], wall.from[1])).normalized().orthogonal() * 0.4
		var node := walls.get_node_or_null(String(wall.id).to_pascal_case()) as Node3D
		if node != null and not String(wall.id).begins_with("airlock") and wall.id != "suit_south":
			_walls.append([node, _place(middle + side), _place(middle - side)])
	for node: Node in get_tree().root.find_children("*", "Elevator", true, false):
		_elevator = node as Elevator
		break
	set_process(true)


func _exit_tree() -> void:
	set_process(false)


## For the security cameras, which see every room.
func all_drawn(on: bool) -> void:
	_all = on
	look()


func _process(_delta: float) -> void:
	_count += 1
	if _count % EVERY == 0:
		look()


## Works out what can be seen from the camera and shows that.
func look() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := camera.global_position
	var here := base.place_of(at)
	var seen: Dictionary[String, bool] = {}
	var eye := Vector2(at.x - MoonBase.middle.x, at.z - MoonBase.middle.z)
	if _all or here == CAB and (_elevator == null or not _elevator.is_open()):
		for place: String in _props:
			seen[place] = true
	else:
		seen[here] = true
		_through(eye, here, 0.0, PI, seen, -1, 0, here == OUT)
	if is_instance_valid(base.sun):
		base.sun.shadow_enabled = _all or here in [OUT, CAB] or _faces_port(camera, eye, here)
	if is_instance_valid(_ground):
		_ground.draw_far(here == OUT)
	for wall: Array in _walls:
		(wall[0] as Node3D).visible = _all or seen.has(wall[1] if wall[1] != OUT else wall[2]) or (wall[2] != OUT and seen.has(wall[2]))
	for place: String in _boxes:
		_boxes[place].visible = not seen.has(place)
	for place: String in _blinds:
		for one: Array in _blinds[place]:
			var blind: MeshInstance3D = one[0]
			var hiding := 1.0 - smoothstep(WIDE, WIDE * CLEAR, _fills(eye, one[1], OUT)) if here == OUT and not _all else 0.0
			blind.visible = hiding > 0.0
			((blind.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = hiding
	for place: String in _props:
		if shown.get(place, true) != seen.has(place):
			shown[place] = seen.has(place)
			for prop: Variant in _props[place]:
				if is_instance_valid(prop):
					(prop as Node3D).visible = shown[place]


## Whether the camera is turned toward a port. The sun's shadow is drawn anew in every frame, so
## it is left out behind the player's back. The sunshine stays, as the rooms' reflections show it.
func _faces_port(camera: Camera3D, eye: Vector2, here: String) -> bool:
	var ahead := -camera.global_basis.z
	var faced: Dictionary[String, bool] = {}
	var half := PI if absf(ahead.y) > 0.6 else SIDEWAYS # Looking far up or down shows more on both sides.
	_through(eye, here, Vector2(ahead.x, ahead.z).angle(), half, faced, -1, 0, false)
	return faced.has(OUT)


## Everything beyond the openings of a place, within `half` to each side of the direction `mid`.
func _through(eye: Vector2, place: String, mid: float, half: float, seen: Dictionary[String, bool], last: int, deep: int, from_outside: bool) -> void:
	if deep > 6:
		return
	for i: int in _holes.size():
		var hole := _holes[i]
		if i == last or (hole.a != place and hole.b != place):
			continue
		var door: Door = hole.door
		if door != null and not door.is_open and is_zero_approx((door.get_child(0) as Node3D).rotation.y):
			continue
		var from: Vector2 = hole.from
		var to: Vector2 = hole.to
		var next: String = hole.b if hole.a == place else hole.a
		var away := Geometry2D.get_closest_point_to_segment(eye, from, to).distance_to(eye)
		if from_outside and away > CLOSE:
			if _fills(eye, hole, place) < WIDE:
				continue
		var new_mid := mid
		var new_half := half
		if away > CLOSE:
			var one := (from - eye).angle()
			var wide := angle_difference(one, (to - eye).angle()) / 2.0
			var off := angle_difference(mid, one + wide)
			var low := maxf(-half, off - absf(wide))
			var high := minf(half, off + absf(wide))
			if low >= high:
				continue
			new_mid = mid + (low + high) / 2.0
			new_half = (high - low) / 2.0
		seen[next] = true
		if next != OUT:
			_through(eye, next, new_mid, new_half, seen, i, deep + 1, from_outside)


## Pale light, as a room looks through a small window from far off.
func _hang_blind(hole: Dictionary, plan: Dictionary) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(plan.width, plan.height)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = BLIND
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheet.material = look
	var out: Vector2 = hole.side if hole.a == OUT else -(hole.side as Vector2)
	var at: Vector2 = (hole.at as Vector2) - out * 0.16
	var blind := MeshInstance3D.new()
	blind.mesh = sheet
	blind.layers = City.OUTDOORS
	blind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blind.hide()
	add_child(blind)
	blind.global_position = MoonBase.middle + Vector3(at.x, float(plan.sill) + float(plan.height) / 2.0, at.y)
	blind.rotation.y = atan2(out.x, out.y)
	_blinds.get_or_add(hole.b if hole.a == OUT else hole.a, []).append([blind, hole])


func _make_box(room: Dictionary) -> void:
	var from := Vector2(room.rect[0], room.rect[1])
	var to := Vector2(room.rect[2], room.rect[3])
	var form := BoxOccluder3D.new()
	form.size = Vector3(to.x - from.x - 0.7, HIGH, to.y - from.y - 0.7)
	var box := OccluderInstance3D.new()
	box.occluder = form
	box.name = "Occluder" if _boxes.is_empty() else "Occluder%d" % _boxes.size() # FloorManager looks for the first.
	box.hide()
	add_child(box)
	box.global_position = MoonBase.middle + Vector3((from.x + to.x) / 2.0, HIGH / 2.0, (from.y + to.y) / 2.0)
	_boxes[room.id] = box


## How many radians an opening fills, seen from `place`. Less than none is from behind.
func _fills(eye: Vector2, hole: Dictionary, place: String) -> float:
	var off_wall := (eye - (hole.at as Vector2)).dot(hole.side) * (1.0 if hole.a == place else -1.0)
	return float(hole.width) * off_wall / maxf(eye.distance_squared_to(hole.at), 0.01)


func _place(at: Vector2) -> String:
	return base.place_of(MoonBase.middle + Vector3(at.x, 1.0, at.y))


func _tidy(prop: Node3D) -> void:
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh != null and part.visibility_range_end == Prop.SMALL_REACH:
			var long := part.mesh.get_aabb().get_longest_axis_size()
			if long < TINY:
				part.visibility_range_end = maxf(long * REACH * 1.4, 3.0)


## Whether all of a prop is in its room. What reaches through a wall is always drawn.
func _fits(prop: Node3D, place: String) -> bool:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		var middle := part.global_transform * part.get_aabb().get_center()
		if part.is_visible_in_tree() and base.place_of(Vector3(middle.x, MoonBase.middle.y + 1.0, middle.z)) != place:
			return false
	return true


## Small parts of the things outside are left out from far away and throw no shadows.
func _trim(prop: Node3D) -> void:
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		var size := (part.global_transform.basis * part.get_aabb().size).abs()
		var long := size[size.max_axis_index()]
		if long < SHADOWS:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if long > SMALL and long < LARGE and part.visibility_range_end == 0.0:
			part.visibility_range_end = long * REACH
