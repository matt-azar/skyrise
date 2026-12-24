class_name WhiteRoomBathMirror
extends WhiteRoomBathGlass
## The mirror over the basins. It shows the bathroom and never who is in it, and
## it is one age ahead: what stands in the glass now is in the room later.
##
## Each thing here is one node. Layers decide whether it is in the room, in the
## glass or in both. The glass and the room change only while nobody sees them.

const GROUP := &"white_room_bath_mirror"
const S := "white_room_bath_"
const UP := 1.8 # The middle of the glass, above the floor.
const LAY_AFTER := 5.0 # Seconds of looking before the table is laid.
const NEW := 4 # Not an age: the glass is ahead of SLAB, and new again.
const STROKES := 6
const EYE := Vector3(0, -0.16, 1.12)
const LOOK_HINT := "[Esc]  Look away"
const SHAVE_HINT := "[Space]  Shave      [Esc]  Leave it"
## By the age in the glass.
const SEEN: Dictionary[int, String] = {
	WhiteRoom.DINNER: "It shows the room, and only the room.",
	WhiteRoom.ABED: "In there, a cane leans on the bath.",
	WhiteRoom.SLAB: "In there, something tall and black stands past the bath. There is nothing past the bath.",
	NEW: "In there, everything is new again.",
}
const SEEN_NEXT: Dictionary[int, String] = {
	WhiteRoom.DINNER: "In there, somebody has already run the bath.",
	WhiteRoom.ABED: "The chair has been pulled up to sit with someone.",
	WhiteRoom.SLAB: "It does not seem to mind being looked at.",
	NEW: "Nobody has used any of it.",
}
const SHAVED: Array[String] = [
	"Done. The razor is as clean as it was.",
	"Done. It took a little longer than last time.",
	"Done. The lather was the heavier part.",
	"Done. It will not need doing again.",
]

## Something that is in the room from one age to another.
class Thing extends RefCounted:
	var node: Node3D
	var from := 0
	var to := 0
	var ghost := false # Only ever in the glass.
	var needs := 1.3 # How far the player must be for it to come or go.
	var places: Array[Interactable] = []
	var solid: StaticBody3D

## The age the room shows, and the age the glass shows.
var shown := WhiteRoom.ARRIVED
var ahead := WhiteRoom.DINNER
var room: WhiteRoom
var shaving := false
var strokes := 0

var _things: Array[Thing] = []
var _floor: Node3D
var _station: PropStation
var _foam: Array[MeshInstance3D] = []
var _razor: Node3D
var _visit := 0


func _ready() -> void:
	super()
	add_to_group(GROUP)
	_station = station("Look in the mirror", LOOK_HINT, Vector3(wide, high, 0.03), Vector3(0, 0, 0.03), EYE, Vector3(0, -0.2, 0))
	_station.began.connect(_look)
	_station.finished.connect(_look_away)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if shaving and event.is_action_pressed(&"fire") and _station.is_held():
			_stroke())
	_floor = pivot(Vector3(0, -UP, 0))
	_make_robe()
	_make_bowl()
	_make_bath()
	_make_chair()
	_make_cane()
	_make_slab()
	_make_lather()
	var clock := Timer.new()
	clock.wait_time = 0.4
	clock.autostart = true
	clock.timeout.connect(_catch_up)
	add_child(clock)
	_show_things()
	room = WhiteRoom.of(self)
	if room != null:
		room.restored.connect(_begin_at_once)
		_begin_at_once()


func _drawing_changed() -> void:
	_show_things()


func _begin_at_once() -> void:
	shown = room.age
	ahead = shown + 1
	_show_things()


## Brings the room and the glass up to date where nobody sees it.
func _catch_up() -> void:
	if room == null:
		return
	if shown != room.age and _room_is_unseen(room.age):
		shown = room.age
		_show_things()
	if shown == room.age and ahead != shown + 1 and not drawing():
		ahead = shown + 1
		_show_things()


func _room_is_unseen(to: int) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	for thing: Thing in _things:
		if thing.ghost or (to >= thing.from and to <= thing.to) == (shown >= thing.from and shown <= thing.to):
			continue
		var at := thing.node.global_position + Vector3.UP * 0.3
		if room.is_watched(at) or player != null and player.global_position.distance_to(thing.node.global_position) < thing.needs:
			return false
	return true


func _show_things() -> void:
	for thing: Thing in _things:
		var here := not thing.ghost and shown >= thing.from and shown <= thing.to
		var in_glass := ahead >= thing.from and ahead <= thing.to
		thing.node.visible = here or (in_glass and drawing())
		var layer := 1 if here and in_glass else (GLASS_LAYER if here else ONLY_MIRRORS)
		for node: Node in thing.node.find_children("*", "GeometryInstance3D", true, false):
			(node as VisualInstance3D).layers = layer
			if node is CPUParticles3D:
				(node as CPUParticles3D).emitting = thing.node.visible
		for place: Interactable in thing.places:
			place.enabled = here
			place.collision_layer = (Seat.SEAT_LAYER if place is Seat else Interactable.LAYER) if here else 0
		if thing.solid != null:
			thing.solid.collision_layer = 1 if here else 0
	if is_inside_tree():
		keep_in_mirrors(get_viewport().get_camera_3d())


# Looking and shaving


func _look() -> void:
	_visit += 1
	var visit := _visit
	if shaving:
		return
	await _wait(1.0)
	if _gone(visit):
		return
	Captions.say(self, SEEN[ahead], 3.0)
	await _wait(3.4)
	if _gone(visit):
		return
	Captions.say(self, SEEN_NEXT[ahead], 3.4)
	if room == null or room.age != WhiteRoom.ARRIVED:
		return
	await _wait(LAY_AFTER - 3.0)
	if _gone(visit):
		return
	# From the suite, behind whoever is looking.
	sound(S + "cutlery", Vector3(-3.0, -0.8, 10.5), 6.0)
	room.grow(WhiteRoom.DINNER)
	await _wait(1.6)
	if not _gone(visit):
		Captions.say(self, "In the next room, somebody is laying a table.", 4.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _gone(visit: int) -> bool:
	return not is_inside_tree() or visit != _visit or not _station.in_use() or shaving


func _look_away() -> void:
	_visit += 1
	shaving = false
	_station.field_of_view = 0.0
	_station.hint = LOOK_HINT
	_show_lather()


func shave(player: Player) -> void:
	if _station.in_use():
		return
	shaving = true
	strokes = 0
	_station.hint = SHAVE_HINT
	_station.field_of_view = 46.0
	_station.use(player)
	sound(S + "lather", EYE, -8.0)
	_show_lather()
	Captions.say(self, "The lather is in the glass. That is the only way to tell where it goes.")


func _stroke() -> void:
	if strokes >= STROKES:
		return
	var patch := _foam[strokes]
	strokes += 1
	sound(S + "razor", EYE, -7.0, randf_range(0.92, 1.08))
	_razor.position = patch.position + Vector3(0, 0.03, -0.035)
	var tween := create_tween()
	tween.tween_property(_razor, "position:y", patch.position.y - 0.035, 0.45)
	tween.parallel().tween_property(patch, "scale", Vector3(1, 0.05, 1), 0.45)
	tween.tween_callback(patch.hide)
	if strokes == STROKES:
		_station.say_hint(LOOK_HINT)
		tween.tween_callback(func() -> void:
			_razor.hide()
			Captions.say(self, SHAVED[room.age if room != null else 0])
			if room != null:
				room.tell(&"shaved"))


func _show_lather() -> void:
	for patch: MeshInstance3D in _foam:
		patch.visible = shaving
		patch.scale = Vector3.ONE
	_razor.visible = shaving
	_razor.position = _foam[0].position + Vector3(-0.05, 0.03, -0.04)


# What is in there


func _thing(at: Vector3, from: int, to: int) -> Thing:
	var thing := Thing.new()
	thing.node = pivot(at, _floor)
	thing.from = from
	thing.to = to
	_things.append(thing)
	return thing


func _make_robe() -> void:
	var thing := _thing(Vector3(0, 1.72, 7.86), WhiteRoom.DINNER, WhiteRoom.SLAB)
	thing.node.rotation.y = PI
	WhiteRoomBathRobe.build(thing.node, 1.3, 1.0, "#7d8f98 r0.95", "#4f6069 r0.9")
	WhiteRoomBathFitting.merge_parts(thing.node)
	thing.places.append(handle("Feel the robe", Vector3(0.44, 1.2, 0.24), Vector3(0, -0.6, 0), func(_player: Player) -> void:
		sound(S + "robe", Vector3(0, 0, 7.8), -6.0)
		Captions.say(self, "It hung in the glass before it hung here."), thing.node))


func _make_bowl() -> void:
	var thing := _thing(Vector3(1.08, 0.9, 0.36), WhiteRoom.DINNER, WhiteRoom.DINNER)
	thing.needs = 0.0
	lathe([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.066, 0.03), Vector2(0.075, 0.06), Vector2(0.07, 0.06), Vector2(0.0, 0.035)], Vector3.ZERO, "#eef1f2 r0.12", thing.node)
	for i: int in 7:
		ball(0.02, Vector3(cos(i * 0.9) * 0.034, 0.05 + 0.005 * (i % 3), sin(i * 0.9) * 0.034), "#fbfcfa r0.9", thing.node)
	tube([Vector3(0, 0.055, 0), Vector3(0.07, 0.1, 0.02)], 0.012, "#ece4d2 r0.6", thing.node)
	WhiteRoomBathFitting.merge_parts(thing.node)
	thing.places.append(handle("Stir the lather", Vector3(0.19, 0.14, 0.17), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		sound(S + "lather", thing.node.position, -12.0)
		Captions.say(self, "Still warm. It was mixed for someone, a minute ago."), thing.node))


## A bath somebody else has run, over the real one.
func _make_bath() -> void:
	var thing := _thing(Vector3(0, 0.5, 4.3), WhiteRoom.DINNER, WhiteRoom.DINNER)
	thing.ghost = true
	var water := WhiteRoomBathFitting.water()
	water.scale = Vector3(0.39, 1, 0.84)
	thing.node.add_child(water)
	WhiteRoomBathFitting.steam(thing.node, Vector3(0, 0.15, 0), Vector3(0.3, 0.04, 0.7), 26, 0.55)


func _make_chair() -> void:
	var white := "#e6e8e0 r0.45"
	var cover := "#9fb0b8 r0.85"
	var thing := _thing(Vector3(-1.32, 0, 4.0), WhiteRoom.ABED, WhiteRoom.SLAB)
	thing.node.rotation.y = PI / 2.0 - 0.25
	for x: float in [-0.21, 0.21]:
		lathe([Vector2(0.012, 0.0), Vector2(0.024, 0.34), Vector2(0.028, 0.37), Vector2(0.024, 0.42)], Vector3(x, 0, 0.2), white, thing.node)
		tube([Vector3(x, 0, -0.24), Vector3(x, 0.42, -0.2), Vector3(x * 0.75, 0.6, -0.22)], 0.017, white, thing.node)
	rounded(Vector3(0.5, 0.06, 0.48), 0.02, Vector3(0, 0.4, 0), white, thing.node)
	rounded(Vector3(0.46, 0.09, 0.44), 0.04, Vector3(0, 0.46, 0.01), cover, thing.node)
	var back := pivot(Vector3(0, 0.8, -0.25), thing.node)
	back.rotation.x = -0.12
	part(Shapes.sphere(Vector3(0.46, 0.54, 0.06), Blocks.material(white), 28), Vector3.ZERO, back)
	part(Shapes.sphere(Vector3(0.38, 0.46, 0.09), Blocks.material(cover), 28), Vector3(0, 0, 0.004), back)
	WhiteRoomBathFitting.merge_parts(thing.node)
	var seat := Seat.new()
	seat.position = Vector3(0, 0.5, 0)
	seat.size = Vector3(0.52, 1.05, 0.54)
	thing.node.add_child(seat)
	seat.used.connect(func(_player: Player) -> void: Captions.say(self, "It was put here to keep someone company."))
	thing.places.append(seat)
	thing.solid = StaticBody3D.new()
	thing.node.add_child(thing.solid)
	Blocks.add_shape(thing.solid, "Shape", Vector3(0.48, 0.48, 0.46), Vector3(0, 0.25, 0))


func _make_cane() -> void:
	var thing := _thing(Vector3(-0.42, 0, 2.86), WhiteRoom.ABED, WhiteRoom.SLAB)
	thing.needs = 0.6
	var cane := pivot(Vector3.ZERO, thing.node)
	cane.rotation = Vector3(0.36, 0.0, 0.0)
	tube([Vector3(0, 0.0, 0), Vector3(0, 0.8, 0), Vector3(0.012, 0.86, 0), Vector3(0.045, 0.89, 0), Vector3(0.08, 0.87, 0), Vector3(0.088, 0.83, 0)], 0.011, "#2c211a r0.25", cane)
	cylinder(0.0135, 0.04, Vector3(0, 0.02, 0), "#c2b48e r0.3 m0.6", cane)
	cylinder(0.0135, 0.02, Vector3(0, 0.76, 0), "#c2b48e r0.3 m0.6", cane)
	WhiteRoomBathFitting.merge_parts(cane)
	thing.places.append(handle("Try the cane", Vector3(0.18, 0.95, 0.14), Vector3(0.03, 0.42, 0), func(_player: Player) -> void:
		sound(S + "knock", thing.node.position, -10.0, 1.5)
		Captions.say(self, "It is the right height, or it will be."), cane))


func _make_slab() -> void:
	var thing := _thing(Vector3(0, 0, 6.6), WhiteRoom.SLAB, WhiteRoom.SLAB)
	thing.ghost = true
	box(Vector3(1.12, 2.52, 0.28), Vector3(0, 1.26, 0), "#020203 r0.12", thing.node)


## Lather and a razor, where a face would be. Only the glass shows them.
func _make_lather() -> void:
	var made: Node3D = pivot(EYE)
	for i: int in STROKES:
		var across := (float(i) / (STROKES - 1) - 0.5) * 2.0
		var at := Vector3(across * 0.072, -0.125 + 0.07 * across * across, -0.08 + 0.05 * across * across)
		_foam.append(part(Shapes.sphere(Vector3(0.042, 0.058, 0.034), Blocks.material("#fbfcfa r0.95 g0.55"), 12), at, made))
	_razor = pivot(Vector3.ZERO, made)
	var tool := pivot(Vector3.ZERO, _razor)
	tool.rotation.z = 0.35
	tube([Vector3(0.01, 0, 0), Vector3(0.1, 0, 0)], 0.0055, "#c2b48e r0.3 m0.6", tool)
	rounded(Vector3(0.012, 0.044, 0.009), 0.003, Vector3.ZERO, "#c2b48e r0.3 m0.6", tool)
	WhiteRoomBathFitting.merge_parts(tool)
	for node: Node in made.find_children("*", "GeometryInstance3D", true, false):
		(node as VisualInstance3D).layers = ONLY_MIRRORS
		(node as GeometryInstance3D).visibility_range_end = 0.0
	_show_lather()
