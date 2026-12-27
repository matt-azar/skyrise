class_name BasementStair
extends Prop
## Stairs between two sections of the basement, 4 m apart. The next section loads
## while the player is on them, so nobody sees it happen.
##
## Both sections have this prop at the same place: the origin is the threshold of
## the upper door, and the stairs lie behind it, toward -Z. The lower door is right
## under the upper one. The lower section places it with "y": 4.0. The space behind
## it, 2.9 m wide and 6.3 m deep, must be free of rooms, and the wall in front needs
## a gap 1.2 m wide and 2.2 m high.

const DROP := 4.0
const HALF := 1.35
const LANDING := 1.4
const RUN := 3.2
const DEEP := LANDING * 2.0 + RUN
const THICK := 0.12
const TALL := 2.6
const NEAR := 10.0
const ONLY_STAIRS := 13 ## The render layer of what is behind the doors. The section's lights leave it out.

## A level of the section at the other end.
@export var leads_to := 0
@export var wall := "basement_paint"
@export var step := "basement_floor"
@export var trim := "#8f2f22 r0.6"
@export var door := "#7c8078 r0.45 m0.3"

var upper := true

var _door: Door
var _armed := false
var _basement: Basement


func _ready() -> void:
	var floors := FloorManager.containing(self)
	_basement = Basement.of(self)
	upper = leads_to < floors.base
	_build()
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var shape := node as MeshInstance3D
		shape.gi_mode = GeometryInstance3D.GI_MODE_DISABLED # The same in both sections.
		if to_local(shape.global_position).z < -0.2:
			shape.layers = 1 << (ONLY_STAIRS - 1)


## True while the player is somewhere on the stairs.
func holds(player: Player) -> bool:
	var at := to_local(player.global_position)
	return absf(at.x) < HALF and at.z < -0.25 and at.z > -DEEP and at.y > -DROP - 0.3 and at.y < 1.0


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or global_position.distance_squared_to(player.global_position) > NEAR * NEAR:
		_armed = false
		return
	# Without a window, Godot can't make meshes in two threads at once, and the
	# floor around the stairs may still be building its own.
	if DisplayServer.get_name() != "headless":
		_basement.prepare(leads_to)
	if not holds(player):
		_armed = false
		return
	var below := -to_local(player.global_position).y # 0 at the top door, 4 at the lower one.
	var gone := below if upper else DROP - below
	if gone < 0.2:
		_armed = true
	if gone > DROP - 0.2 or (_armed and gone > 0.9):
		if _door.is_open:
			_door.close()
		_basement.cross(leads_to)


func _build() -> void:
	var middle := -DEEP / 2.0
	var high := TALL + DROP
	for side: float in [-1.0, 1.0]:
		_solid_box("Side", Vector3(THICK, high, DEEP), Vector3(side * (HALF + THICK / 2.0), TALL - high / 2.0, middle), wall)
		_solid_box("Skirt", Vector3(0.02, 0.12, LANDING), Vector3(side * (HALF - 0.01), 0.06, -LANDING / 2.0), trim)
		_solid_box("Skirt", Vector3(0.02, 0.12, LANDING), Vector3(side * (HALF - 0.01), 0.06 - DROP, -LANDING / 2.0), trim)
	_solid_box("Back", Vector3(HALF * 2.0 + THICK * 2.0, high, THICK), Vector3(0, TALL - high / 2.0, -DEEP - THICK / 2.0), wall)
	_solid_box("Ceiling", Vector3(HALF * 2.0 + THICK * 2.0, THICK, DEEP), Vector3(0, TALL + THICK / 2.0, middle), wall)
	_solid_box("Middle", Vector3(0.1, high, RUN), Vector3(0, TALL - high / 2.0, -LANDING - RUN / 2.0), wall)
	_solid_box("Top", Vector3(HALF * 2.0, 0.2, LANDING), Vector3(0, -0.1, -LANDING / 2.0), step)
	_solid_box("Turn", Vector3(HALF * 2.0, 0.2, LANDING), Vector3(0, -DROP / 2.0 - 0.1, -DEEP + LANDING / 2.0), step)
	_solid_box("Bottom", Vector3(HALF * 2.0 + THICK * 2.0, 0.2, DEEP), Vector3(0, -DROP - 0.1, middle), step)
	_front(0.0)
	_front(-DROP)
	_flight(Vector3(-HALF / 2.0 - 0.025, 0.0, -LANDING), -1.0)
	_flight(Vector3(HALF / 2.0 + 0.025, -DROP, -LANDING), 1.0)
	_door = _door_at(0.0 if upper else -DROP)
	_door.remove_from_group(FloorManager.PERSIST) # It falls shut behind everybody.
	_shut_leaf(-DROP if upper else 0.0)
	for at: Vector3 in [Vector3(0, TALL - 0.25, -0.35), Vector3(0, -DROP / 2.0 + 2.2, -DEEP + 0.1), Vector3(0, -DROP + 2.75, -0.35)]:
		rounded(Vector3(0.24, 0.13, 0.1), 0.03, at, "#fff0cf r0.4 g2.4")
		var light := lamp(at + Vector3(0, -0.12, -0.3 if at.z > -1.0 else 0.3), Color("ffe3b8"), 1.5, 5.0)
		light.distance_fade_enabled = false
	var here := Building.stop_at(FloorManager.containing(self).base)
	var there := Building.stop_at(leads_to)
	var top := here if upper else there
	var low := there if upper else here
	if upper:
		top = Building.stop_at(leads_to + 1)
	else:
		low = Building.stop_at(leads_to - 1)
	# On the wall that faces whoever turns the corner.
	_sign(top, "▲", Vector3(HALF / 2.0 + 0.03, -DROP / 2.0 + 1.55, -DEEP + 0.006), 0.0)
	_sign(low, "▼", Vector3(-HALF / 2.0 - 0.03, -DROP / 2.0 + 1.55, -DEEP + 0.006), 0.0)


func _sign(stop: Dictionary, arrow: String, at: Vector3, turn: float) -> void:
	var plate := pivot(at)
	plate.rotation.y = turn
	words("%s %s" % [arrow, stop.get("label", "")], 0.3, Vector3(0, 0.16, 0), Color("a23a2a"), "sign", plate)
	var title := words("", 0.075, Vector3(0, -0.08, 0), Color("3a3d3c"), "sign", plate)
	Visited.whenever(plate, func() -> void: title.text = Visited.name_of(stop).to_upper() if not stop.is_empty() else "")


func _front(y: float) -> void:
	var wide := HALF + THICK - 0.5
	for side: float in [-1.0, 1.0]:
		_solid_box("Front", Vector3(wide, TALL, THICK), Vector3(side * (0.5 + wide / 2.0), y + TALL / 2.0, -THICK / 2.0), wall)
	_solid_box("Lintel", Vector3(1.0, TALL - 2.1, THICK), Vector3(0, y + 2.1 + (TALL - 2.1) / 2.0, -THICK / 2.0), wall)
	if y < 0.0: # Between the lower door's wall and the upper landing, a little under its floor.
		_solid_box("Over", Vector3((HALF + THICK) * 2.0, DROP - TALL - 0.004, THICK - 0.002), Vector3(0, y + (DROP + TALL) / 2.0 - 0.002, -THICK / 2.0 - 0.001), wall)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.06, 2.16, THICK + 0.05), Vector3(side * 0.52, y + 1.08, -THICK / 2.0), trim)
	box(Vector3(1.1, 0.06, THICK + 0.05), Vector3(0, y + 2.127, -THICK / 2.0), trim)


## A flight down or up from `at`, the edge of a landing, going toward -Z.
func _flight(at: Vector3, way: float) -> void:
	var wide := HALF - 0.05
	var rise := DROP / 2.0
	var count := 11
	var high := rise / count
	var deep := RUN / (count - 1)
	for i: int in count - 1:
		# Rising ones start one step up, falling ones one step down.
		var top := at.y + way * (i + 1) * high
		box(Vector3(wide, 0.22, deep + 0.02), Vector3(at.x, top - 0.11, at.z - (i + 0.5) * deep), step)
		box(Vector3(wide, 0.012, 0.05), Vector3(at.x, top + 0.002, at.z - (i + (0.04 if way > 0 else 0.96)) * deep), trim)
	var from := Vector3(at.x, at.y, at.z + (deep if way > 0 else 0.0))
	var to := Vector3(at.x, at.y + way * rise, at.z - RUN - (0.0 if way > 0 else deep))
	var ramp := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, 0.2, from.distance_to(to))
	ramp.shape = shape
	add_child(ramp)
	var tilt := Basis(Vector3.RIGHT, way * atan2(rise, RUN + deep))
	ramp.transform = Transform3D(tilt, (from + to) / 2.0 - tilt.y * 0.1)
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * (wide / 2.0 - 0.07)
		var up := Vector3.UP * 0.92
		tube([Vector3(x, from.y, from.z) + up, Vector3(x, to.y, to.z) + up], 0.02, trim)


func _door_at(y: float) -> Door:
	var made := Door.new()
	made.name = "Door"
	made.width = 0.98
	made.height = 2.1
	made.material = door
	made.position = Vector3(0, y, -THICK / 2.0)
	add_child(made)
	return made


## The door that belongs to the other section. It opens once that is loaded.
func _shut_leaf(y: float) -> Node3D:
	var leaf := pivot(Vector3(0, y, -THICK / 2.0))
	_solid_box("Leaf", Vector3(0.97, 2.085, Door.THICKNESS), Vector3(0, y + 1.0425, -THICK / 2.0), door)
	box(Vector3(0.13, 0.02, 0.03), Vector3(0.369, 1.02, -0.05), "metal", leaf)
	handle("Open door", Vector3(0.97, 2.085, 0.08), Vector3(0, 1.0425, -0.02), func(_player: Player) -> void:
		Sounds.play(self, "doors_rattle", Vector3(0, y + 1.0, 0), -16.0)
		Captions.say(self, "The door is stuck. Push again."), leaf)
	return leaf


func _solid_box(id: String, size: Vector3, at: Vector3, material: String) -> void:
	Blocks.add_box(self, id, size, at, material)
