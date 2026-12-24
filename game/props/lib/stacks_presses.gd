class_name LibStacksPresses
extends Prop
## Four cases on rails with room for one aisle between them. The spoked wheel on
## a case rolls it, and whatever is in its way, across the open aisle, which
## comes out on its other side. They stand still while anybody is among them.
##
## In one aisle somebody has been sitting, though there was no room to.

const CASE := "res://game/props/generated/lib_stacks_press_case.tscn"
const COUNT := 4
const PITCH := 0.6
const GAP := 1.1
const REAL := 2 ## Which case has the real books.
const SEAT := 3 ## Which aisle somebody sits in.
const SPEED := 0.42 ## Meters a second.
const REACH := Vector2(2.1, 1.95) ## Half the space that must be empty to move them.
const SAYS: Array[String] = ["Minutes of the trustees", "", "Letters to the editor", "Weather, daily"]

var open := 0 ## The aisle that is open lies south of this case.
var sittings := 0

var _cases: Array[LibStacksCase] = []
var _wheels: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _rumble: AudioStreamPlayer3D
var _moving := false
var _waiting := false
var _place: Node3D
var _things: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var case := (load(CASE) as PackedScene).instantiate() as LibStacksCase
		case.name = "Press%d" % (i + 1)
		case.bays = 3
		case.shelves = 7
		case.depth = 0.28
		case.sides = 2
		case.number = 80 + i
		case.says = SAYS[i]
		if i == REAL:
			case.case_id = "stacks_low_4"
			case.name = "StacksLow4"
		add_child(case)
		_cases.append(case)
		var wheel := pivot(Vector3(1.92, 1.05, 0), case)
		part(_wheel(), Vector3.ZERO, wheel).name = "Wheel"
		box(Vector3(0.09, 0.05, 0.05), Vector3(1.86, 1.05, 0), "lib_iron_loose", case)
		_wheels.append(wheel)
		_handles.append(handle("Turn the wheel", Vector3(0.14, 0.46, 0.46), Vector3(1.92, 1.05, 0), turn.bind(i), case))
	_rumble = loop("loop_lib_stacks_press", Vector3(0, 0.3, 0), -5.0, 18.0)
	_set_place()
	_show()
	set_physics_process(false)


func _wheel() -> Mesh:
	var iron := "lib_iron_loose"
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(0, sin(TAU * i / 24.0), cos(TAU * i / 24.0)) * 0.19)
	var pieces: Array[Array] = [
		[Shapes.tube(PackedVector3Array(ring), 0.013, Blocks.material(iron), 6), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.036, 0), Vector2(0.036, 0.03), Vector2(0.02, 0.05), Vector2(0, 0.05)], "lib_brass_loose", 14), Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(-0.015, 0, 0))],
	]
	for i: int in 6:
		var way := Vector3(0, sin(TAU * i / 6.0), cos(TAU * i / 6.0))
		pieces.append([Ironwork.rod(way * 0.03, way * 0.19, 0.008, iron, 5), Vector3.ZERO])
		pieces.append([Ironwork.rod(way * 0.19, way * 0.235, 0.01, "lib_brass_loose", 6), Vector3.ZERO])
	return Ironwork.join(pieces, "lib_stacks_wheel")


func capture() -> Variant:
	return {"open": open, "sittings": sittings}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	open = clampi(int(saved.get("open", 0)), 0, COUNT)
	sittings = int(saved.get("sittings", 0))
	_show()


## Where a case stands, north being less.
func _goal(i: int) -> float:
	return (COUNT * PITCH + GAP) / 2.0 - PITCH / 2.0 - i * PITCH - (GAP if i >= open else 0.0)


## The middle of the open aisle, from the prop's origin.
func aisle() -> Vector3:
	return Vector3(0, 0, (COUNT * PITCH + GAP) / 2.0 - open * PITCH - GAP / 2.0)


func is_moving() -> bool:
	return _moving


func wheel_of(i: int) -> Interactable:
	return _handles[i]


func turn(_player: Player, i: int) -> void:
	if _moving:
		return
	if _is_occupied():
		sound("lib_stacks_clank", Vector3(1.9, 1.0, _cases[i].position.z), -10.0, 1.2)
		Captions.say(self, "It won't turn. There is somebody in there. It is you." if _holds_player() else "It won't turn. Something is lying in there.")
		return
	open = i + 1 if open <= i else i
	_moving = true
	_place.visible = false
	_show_handles()
	_rumble.play()
	set_physics_process(true)
	Lanthorn.stamp(self, "presses")


func _is_occupied() -> bool:
	return _holds_player() or _holds_thing()


func _holds_player() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player != null and _is_among(player.global_position)


func _is_among(at: Vector3) -> bool:
	var here := to_local(at)
	return absf(here.x) < REACH.x and absf(here.z) < REACH.y and here.y > -0.5 and here.y < 3.0


func _holds_thing() -> bool:
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	for child: Node in floors.floor_root.get_children():
		if child is Hands.Dropped and _is_among((child as Node3D).global_position):
			return true
	return false


func _physics_process(delta: float) -> void:
	if _holds_player(): # They wait for as long as it takes.
		if not _waiting:
			_waiting = true
			_rumble.stop()
			sound("lib_stacks_clank", Vector3(0, 0.3, 0), -12.0)
		return
	if _waiting:
		_waiting = false
		_rumble.play()
	var there := true
	for i: int in COUNT:
		var case := _cases[i]
		var before := case.position.z
		case.position.z = move_toward(before, _goal(i), SPEED * delta)
		_wheels[i].rotation.x += (case.position.z - before) * 9.0
		there = there and is_equal_approx(case.position.z, _goal(i))
	if there:
		_moving = false
		_rumble.stop()
		sound("lib_stacks_clank", Vector3(1.0, 0.2, aisle().z), -5.0, 0.85)
		set_physics_process(false)
		if open == SEAT:
			sittings += 1
		_show()


func _show() -> void:
	for i: int in COUNT:
		_cases[i].position = Vector3(0, 0.018, _goal(i))
	_place.position = aisle() + Vector3(-1.1, 0, -0.33)
	_place.visible = open == SEAT and not _moving
	for i: int in _things.size():
		_things[i].visible = i == (maxi(sittings, 1) - 1) % _things.size()
	_show_handles()


func _show_handles() -> void:
	for i: int in COUNT:
		_handles[i].enabled = not _moving
	for hold: Node in _place.find_children("*", "Interactable", true, false):
		(hold as Interactable).collision_layer = Interactable.LAYER if open == SEAT and not _moving else 0


## A milking stool with somebody's tea on it, a bit further along each time.
func _set_place() -> void:
	_place = pivot(Vector3.ZERO)
	var wood := "#8a6238 r0.65"
	var legs: Array[Array] = [[Ironwork.spun([Vector2(0.15, 0), Vector2(0.155, 0.012), Vector2(0.15, 0.03), Vector2(0, 0.03)], wood, 18), Vector3(0, 0.33, 0)]]
	for i: int in 3:
		var way := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0))
		legs.append([Ironwork.rod(way * 0.09 + Vector3(0, 0.335, 0), way * 0.15, 0.013, wood, 6), Vector3.ZERO])
	part(Ironwork.join(legs), Vector3.ZERO, _place)
	for state: int in 3:
		var set_out := pivot(Vector3(0, 0.36, 0), _place)
		lathe([Vector2(0, 0.003), Vector2(0.03, 0.003), Vector2(0.066, 0.013), Vector2(0.068, 0.016), Vector2(0.03, 0.007), Vector2(0, 0.007)], Vector3.ZERO, "#e8e2d0 r0.25", set_out)
		lathe([Vector2(0.018, 0.007), Vector2(0.032, 0.022), Vector2(0.04, 0.06), Vector2(0.0375, 0.06), Vector2(0.029, 0.023), Vector2(0, 0.02)], Vector3.ZERO, "#e8e2d0 r0.25", set_out)
		tube([Vector3(0.037, 0.05, 0), Vector3(0.056, 0.047, 0), Vector3(0.055, 0.03, 0), Vector3(0.034, 0.025, 0)], 0.0035, "#e8e2d0 r0.25", set_out)
		if state < 2:
			cylinder(0.036 - 0.004 * state, 0.002, Vector3(0, 0.053 - 0.02 * state, 0), "#5a2f14 r0.1", set_out)
		if state == 0:
			var steam := Ironwork.puffs(set_out, Vector3(0, 0.07, 0), 7, 2.2, 0.05, Color(1, 1, 1, 0.1))
			steam.emitting = true
			steam.visibility_range_end = 6.0
		var cookie := cylinder(0.024, 0.008, Vector3(0.05, 0.02, 0.04), "#b98a4e r0.9", set_out)
		cookie.visible = state == 0
		for crumb: int in 4 * state:
			ball(0.0022, Vector3(0.05 + 0.012 * sin(crumb * 2.0), 0.016, 0.035 + 0.012 * cos(crumb * 3.1)), "#b98a4e r0.9", set_out)
		_things.append(set_out)
	handle("Feel the cup", Vector3(0.3, 0.5, 0.3), Vector3(0, 0.25, 0), func(_player: Player) -> void:
		Captions.say(self, (["Hot. It was poured a minute ago, in a space two inches wide.", "Half gone, and still warm.", "Empty. A few crumbs. Whoever it was has finished their chapter."] as Array[String])[(maxi(sittings, 1) - 1) % 3]), _place)
