class_name WaitingCorridor
extends Prop
## Numbered doors, for as long as anybody cares to walk. The corridor has seven
## bays of 3.6 m. Whoever walks on past the third is carried back one bay while
## every number moves up by one, so nothing they can see changes. The way out is
## therefore never more than three doors behind.
##
## A door is told by the number of its bay, counted from the way out: `n`. Four of
## them open. Their rooms are made here and stand behind whichever of bays 1 to 3
## has their number.

const BAY := 3.6
const X0 := -19.8
const BAYS := 7
const NORTH := -7.5
const SOUTH := -5.3
const HIGH := 2.6
const LINE := X0 + BAY * 3.0
const ROOMS: Dictionary[int, String] = {3: "chair", 6: "model", 9: "telephone", 13: "stars"}
const REPLIES: Array[String] = ["", "door_occupied", "back", "door_moment", "", "dark", "door_nextdoor", "", "back", "door_yes", "", "door_already"]
const NOISES: Array[String] = ["", "loop_waiting_typing", "", "loop_waiting_murmur", "", "", "loop_waiting_hold", ""]

## How many bays the numbers have moved up.
var shift := 0

var _looks: Array[ShaderMaterial] = []
var _numbers: Array[Label3D] = [] # Two for each bay: south, north.
var _leaves: MultiMesh
var _knocks: Dictionary[int, int] = {}
var _noises: Dictionary[int, AudioStreamPlayer3D] = {}
var _doors: Array[OpenDoor] = [] # Behind bays 1 to 3.
var _rooms: Dictionary[int, WaitingRoom] = {}
var _is_open: Dictionary[int, bool] = {}
var _blind: OccluderInstance3D
var _handles: Array[Interactable] = []
var _bases := 0.0


## The leaf of a door that can really open.
class OpenDoor:
	var hinge: AnimatableBody3D
	var stop: CollisionShape3D
	var tween: Tween


func _ready() -> void:
	_bases = global_position.y
	_build_shell()
	_build_doors()
	_build_cells()
	for n: int in ROOMS:
		var room := WaitingRoom.make(ROOMS[n])
		room.position = Vector3(0, -30, 0) # Out of the way until its door is near.
		add_child(room)
		_rooms[n] = room
		_is_open[n] = false
	_renumber()


func _exit_tree() -> void:
	_noises.clear()


func _look(part_of: int, tint := Color.WHITE) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/waiting/corridor.gdshader") as Shader
	made.set_shader_parameter(&"part", part_of)
	made.set_shader_parameter(&"tint", tint)
	made.set_shader_parameter(&"base_y", _bases)
	made.set_shader_parameter(&"floor_picture", load("res://art/textures/waiting_tile/color.jpg"))
	made.set_shader_parameter(&"ceiling_picture", load("res://art/textures/waiting_ceiling/color.jpg"))
	made.set_shader_parameter(&"wood_picture", load("res://art/textures/waiting_laminate/color.jpg"))
	_looks.append(made)
	return made


## A flat piece from corner `a`, along `u` and `v`.
func _sheet(tool: SurfaceTool, a: Vector3, u: Vector3, v: Vector3) -> void:
	var normal := v.cross(u).normalized()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(normal)
		tool.set_uv(Vector2(corner.x, 1.0 - corner.y))
		tool.add_vertex(a + u * corner.x + v * corner.y)


func _build_shell() -> void:
	var long := BAY * BAYS
	var way := Vector3(long, 0, 0)
	var sheets: Array = [
		[0, [[Vector3(X0, 0.004, NORTH), way, Vector3(0, 0, SOUTH - NORTH)]]],
		[1, [[Vector3(X0, HIGH - 0.004, NORTH), Vector3(0, 0, SOUTH - NORTH), way]]],
		[2, [[Vector3(X0 + long, 0, SOUTH - 0.004), Vector3(-(BAY * BAYS - 2.6), 0, 0), Vector3(0, HIGH, 0)], [Vector3(X0 + 1.0, 0, SOUTH - 0.004), Vector3(-1.0, 0, 0), Vector3(0, HIGH, 0)],
			[Vector3(X0 + 2.6, 2.2, SOUTH - 0.004), Vector3(-1.6, 0, 0), Vector3(0, HIGH - 2.2, 0)], [Vector3(X0 + 0.004, 0, SOUTH), Vector3(0, 0, NORTH - SOUTH), Vector3(0, HIGH, 0)]]],
		[5, [[Vector3(X0 + long, 0, NORTH), Vector3(0, 0, SOUTH - NORTH), Vector3(0, HIGH, 0)]]],
	]
	sheets[2][1].append([Vector3(X0 + long, 0, SOUTH - 0.03), Vector3(-(long - 2.6), 0, 0), Vector3(0, 0.1, 0)])
	sheets.append([3, [[Vector3(X0 + long, 0.1, SOUTH - 0.03), Vector3(-(long - 2.6), 0, 0), Vector3(0, 0, 0.03)]]])
	for bay: int in BAYS: # Between the doorways of the north side.
		var x := X0 + bay * BAY
		sheets[2][1].append([Vector3(x, 0, NORTH + 0.004), Vector3(BAY / 2.0 - 0.48, 0, 0), Vector3(0, HIGH, 0)])
		sheets[2][1].append([Vector3(x + BAY / 2.0 + 0.48, 0, NORTH + 0.004), Vector3(BAY / 2.0 - 0.48, 0, 0), Vector3(0, HIGH, 0)])
		sheets[2][1].append([Vector3(x + BAY / 2.0 - 0.48, 2.1, NORTH + 0.004), Vector3(0.96, 0, 0), Vector3(0, HIGH - 2.1, 0)])
	for entry: Array in sheets:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for one: Array in entry[1]:
			_sheet(tool, one[0], one[1], one[2])
		tool.set_material(_look(entry[0], Color("2a2018")))
		var node := part(tool.commit(), Vector3.ZERO)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Blocks.add_shape(self, "End", Vector3(0.2, HIGH, 2.4), Vector3(X0 + long + 0.05, HIGH / 2.0, (NORTH + SOUTH) / 2.0))
	rounded(Vector3(1.0, 0.2, 0.02), 0.006, Vector3(X0 + 1.8, 2.36, SOUTH - 0.016), "#2f5250 r0.45")
	var out := words("WAY OUT", 0.13, Vector3(X0 + 1.8, 2.36, SOUTH - 0.028), Color("efe7d0"), "sign")
	out.rotation.y = PI


## One leaf, standing at x = 0 and facing +z, with its hinge at the left.
func _leaf_mesh() -> ArrayMesh:
	var wood := _look(3, Color("6e5135"))
	var brass := _look(3, Color("b9a67c"))
	var tool := SurfaceTool.new()
	var parts: Array = []
	for box_of: Array in [[Vector3(0.95, 1.06, 0.04), Vector3(0, 0.55, 0)], [Vector3(0.95, 0.12, 0.04), Vector3(0, 2.03, 0)], [Vector3(0.145, 0.9, 0.04), Vector3(-0.4025, 1.52, 0)], [Vector3(0.145, 0.9, 0.04), Vector3(0.4025, 1.52, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = box_of[0]
		mesh.material = wood
		parts.append([mesh, Transform3D(Basis.IDENTITY, box_of[1])])
	for side: float in [-1.0, 1.0]:
		var knob := SphereMesh.new()
		knob.radius = 0.03
		knob.height = 0.05
		knob.radial_segments = 12
		knob.rings = 6
		knob.material = brass
		parts.append([knob, Transform3D(Basis.IDENTITY, Vector3(0.38, 1.0, side * 0.06))])
	tool.clear()
	return WaitingKit.join(parts)


func _build_doors() -> void:
	var leaf := _leaf_mesh()
	var pane := SurfaceTool.new()
	pane.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sheet(pane, Vector3(-0.33, 1.07, 0.004), Vector3(0.66, 0, 0), Vector3(0, 0.9, 0))
	pane.set_material(_look(4))
	var glass := pane.commit()
	var both := ArrayMesh.new()
	for source: ArrayMesh in [leaf, glass]:
		for surface: int in source.get_surface_count():
			both.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(surface))
			both.surface_set_material(both.get_surface_count() - 1, source.surface_get_material(surface))
	var frame_parts: Array = []
	var steel := _look(3, Color("8d897c"))
	for box_of: Array in [[Vector3(0.07, 2.16, 0.06), Vector3(-0.515, 1.08, 0)], [Vector3(0.07, 2.16, 0.06), Vector3(0.515, 1.08, 0)], [Vector3(1.1, 0.07, 0.06), Vector3(0, 2.135, 0)]]:
		var mesh := BoxMesh.new()
		mesh.size = box_of[0]
		mesh.material = steel
		frame_parts.append([mesh, Transform3D(Basis.IDENTITY, box_of[1])])
	_leaves = _many(both)
	var frames := _many(WaitingKit.join(frame_parts))
	for bay: int in BAYS:
		for north: int in 2:
			var place := _door_place(bay, north)
			var i := bay * 2 + north
			frames.set_instance_transform(i, place if i > 0 else place.scaled_local(Vector3.ONE * 0.001))
			_leaves.set_instance_transform(i, place if i > 0 else place.scaled_local(Vector3.ONE * 0.001))
			var label := words("", 0.15, place * Vector3(0, 1.72, 0.012), Color("1d1813"), "sign")
			label.basis = place.basis
			label.visibility_range_end = 16.0
			label.visible = i > 0
			_numbers.append(label)
			if i > 0 and bay < 6:
				var made := handle("Knock", Vector3(0.95, 2.1, 0.12), place * Vector3(0, 1.05, 0.0), _on_door.bind(bay, north))
				made.basis = place.basis
				_handles.append(made)
	for bay: int in [1, 2, 3]:
		var door := OpenDoor.new()
		door.hinge = AnimatableBody3D.new()
		door.hinge.sync_to_physics = false
		door.hinge.position = Vector3(_middle(bay) - 0.475, 0, NORTH - 0.02)
		add_child(door.hinge)
		var node := part(both, Vector3(0.475, 0, 0), door.hinge)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		door.hinge.hide()
		door.stop = _solid(Vector3(0.96, 2.1, 0.1), Vector3(_middle(bay), 1.05, NORTH - 0.03))
		_doors.append(door)
	_blind = OccluderInstance3D.new()
	var sheet := QuadOccluder3D.new()
	sheet.size = Vector2(BAY * BAYS, HIGH)
	_blind.occluder = sheet
	_blind.position = Vector3(X0 + BAY * BAYS / 2.0, HIGH / 2.0, NORTH - 0.1)
	add_child(_blind)


func _many(mesh: ArrayMesh) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = BAYS * 2
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


static func _middle(bay: int) -> float:
	return X0 + (bay + 0.5) * BAY


static func _door_place(bay: int, north: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY if north == 1 else Basis(Vector3.UP, PI), Vector3(_middle(bay), 0, NORTH - 0.012 if north == 1 else SOUTH - 0.012))


func _solid(size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	add_child(node)
	return node


## Ground and walls for the three places where a room can stand.
func _build_cells() -> void:
	_solid(Vector3(BAY * 4.0 + 0.4, 0.2, 7.4), Vector3(X0 + BAY * 2.0, -0.1, -11.2))
	for bay: int in 5:
		_solid(Vector3(0.1, HIGH, 7.3), Vector3(X0 + bay * BAY, HIGH / 2.0, -11.25))
	_solid(Vector3(BAY, HIGH, 0.2), Vector3(_middle(0), HIGH / 2.0, NORTH - 0.1))
	for bay: int in [1, 2, 3]:
		for side: float in [-1.0, 1.0]:
			_solid(Vector3(BAY / 2.0 - 0.48, HIGH, 0.2), Vector3(_middle(bay) + side * (BAY / 4.0 + 0.24), HIGH / 2.0, NORTH - 0.1))
		_solid(Vector3(0.96, HIGH - 2.1, 0.2), Vector3(_middle(bay), 2.35, NORTH - 0.1))


# --- Walking on


func _physics_process(_delta: float) -> void:
	var player := WaitingKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	if at.z < SOUTH and at.z > NORTH and at.x > X0 and at.x < X0 + BAY * BAYS:
		var ahead := -player.camera.global_basis.z
		if at.x > LINE and ahead.x > -0.15:
			carry_back(player, floori((at.x - LINE) / BAY) + 1)
	elif shift > 0 and at.z > SOUTH + 0.8 and not WaitingKit.is_watched(self, to_global(Vector3(_middle(0), 1.6, NORTH))):
		_close_all()
		shift = 0
		_renumber()


func carry_back(player: Player, bays: int) -> void:
	shift += bays
	var by := Vector3(-BAY * bays, 0, 0)
	for loose: Node in get_tree().root.find_children("Dropped*", "RigidBody3D", true, false): # Things put down here come along.
		var thing := loose as Node3D
		var at := to_local(thing.global_position)
		if at.z < SOUTH and at.z > -15.0 and at.x > X0 and at.x < X0 + BAY * BAYS:
			thing.global_position += by
			if thing.global_position.x < X0 + BAY: # Left too far behind.
				loose.queue_free()
	player.carry(by)
	_renumber()


func _renumber() -> void:
	for look: ShaderMaterial in _looks:
		look.set_shader_parameter(&"shift", shift)
	for i: int in _numbers.size():
		_numbers[i].text = str((i / 2 + shift) * 2 + i % 2)
	for n: int in _rooms:
		var bay := n - shift
		var room := _rooms[n]
		if bay < 1 or bay > 3:
			_is_open[n] = false
		else:
			room.position = Vector3(_middle(bay), 0, NORTH - 0.1)
		room.wake(_is_open[n])
	for bay: int in [1, 2, 3]:
		_show_door(bay, _open_at(bay), true)
	for i: int in _handles.size():
		var bay := (i + 1) / 2
		var n := bay + shift
		_handles[i].prompt = "Knock" if (i + 1) % 2 == 0 or not ROOMS.has(n) or bay > 3 else ("Close door" if _is_open[n] else "Open door")
	_update_noises()


func _open_at(bay: int) -> bool:
	return _is_open.get(bay + shift, false)


func _show_door(bay: int, open: bool, at_once: bool) -> void:
	var door := _doors[bay - 1]
	var i := bay * 2 + 1
	if door.tween != null:
		door.tween.kill()
	var place := _door_place(bay, 1)
	door.stop.disabled = open
	var angle := 1.62 if open else 0.0
	if at_once:
		door.hinge.rotation.y = angle
		door.hinge.visible = open
		_numbers[i].visible = not open
		_leaves.set_instance_transform(i, place.scaled_local(Vector3.ONE * 0.001) if open else place)
	else:
		door.hinge.show()
		_numbers[i].hide()
		_leaves.set_instance_transform(i, place.scaled_local(Vector3.ONE * 0.001))
		door.tween = create_tween()
		door.tween.tween_property(door.hinge, "rotation:y", angle, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if not open:
			door.tween.tween_callback(func() -> void:
				_show_door(bay, false, true)
				if ROOMS.has(bay + shift):
					_rooms[bay + shift].wake(false)
				_update_blind())
	_update_blind()


func _update_blind() -> void:
	_blind.visible = not _doors.any(func(door: OpenDoor) -> bool: return door.hinge.visible)


func _close_all() -> void:
	for n: int in _is_open:
		_is_open[n] = false


# --- Doors


func _on_door(player: Player, bay: int, north: int) -> void:
	var n := bay + shift
	if north == 1 and ROOMS.has(n) and bay in [1, 2, 3]:
		_toggle(player, bay)
		return
	var door := n * 2 + north
	var times: int = _knocks.get(door, 0)
	_knocks[door] = times + 1
	var spot := _door_place(bay, north) * Vector3(0, 1.4, 0.05)
	if times % 2 == 1:
		sound("waiting_rattle", spot, -8.0)
		Captions.say(self, "(Locked.)")
		return
	sound("waiting_knock", spot, -5.0, randf_range(0.95, 1.05))
	var reply := reply_of(door)
	if reply.is_empty() or times > 0:
		return
	await get_tree().create_timer(1.7, false).timeout
	if not is_inside_tree():
		return
	var there := (n - shift) # The numbers may have moved on.
	spot = _door_place(there, north) * Vector3(0, 1.4, -0.4)
	if reply == "back":
		sound("waiting_knock", spot, -13.0, 0.82)
	elif reply == "dark":
		sound("switch", spot, -14.0)
		for look: ShaderMaterial in _looks:
			look.set_shader_parameter(&"dark_door", door)
	else:
		var voice := Voice.add_to(self, spot, -8.0)
		voice.said.connect(func(_id: String) -> void: voice.queue_free())
		voice.speak("waiting/" + reply)


static func reply_of(door: int) -> String:
	return REPLIES[(door * 5 + door / 12) % REPLIES.size()]


func _toggle(player: Player, bay: int) -> void:
	var n := bay + shift
	var inside := to_local(player.global_position)
	if _is_open[n] and absf(inside.x - _middle(bay)) < 0.8 and absf(inside.z - NORTH) < 0.45:
		return # Not on somebody in the doorway.
	_is_open[n] = not _is_open[n]
	if _is_open[n]:
		_rooms[n].wake(true)
		sound("door_open", Vector3(_middle(bay), 1, NORTH), -9.0)
	else:
		sound("door_close", Vector3(_middle(bay), 1, NORTH), -8.0)
	_show_door(bay, _is_open[n], false)
	_handles[bay * 2].prompt = "Close door" if _is_open[n] else "Open door"
	_update_noises()


## Opens the door of bay `n`, if it stands where the player can reach it.
func open_number(n: int, player: Player) -> bool:
	if n - shift not in [1, 2, 3] or not ROOMS.has(n):
		return false
	if not _is_open[n]:
		_toggle(player, n - shift)
	return true


func room_of(n: int) -> WaitingRoom:
	return _rooms[n]


## Something is going on behind a few of the doors. It stays with its door.
func _update_noises() -> void:
	var wanted: Dictionary[int, String] = {}
	for bay: int in BAYS - 1:
		for north: int in 2:
			var n := bay + shift
			var id := NOISES[(n * 3 + north * 5) % NOISES.size()] if n > 0 else ""
			if not ROOMS.has(n) and not id.is_empty():
				wanted[n * 2 + north] = id
	for door: int in _noises.keys():
		if not wanted.has(door):
			_noises[door].queue_free()
			_noises.erase(door)
	for door: int in wanted:
		var spot := _door_place(door / 2 - shift, door % 2) * Vector3(0, 1.3, -0.5)
		if not _noises.has(door):
			_noises[door] = loop(wanted[door], spot, -24.0, 6.0)
			_noises[door].unit_size = 1.6
			_noises[door].autoplay = true
			_noises[door].play(randf() * 3.0)
		_noises[door].position = spot
