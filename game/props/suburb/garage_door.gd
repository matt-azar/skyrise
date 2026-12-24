class_name SuburbGarageDoor
extends Prop
## The garage door, on a button inside and a pad outside. The origin is the
## middle of the opening, facing out.

const WIDE := 2.68
const HIGH := 2.2
const ROWS := 4
const SECONDS := 4.0

@export var button_at := Vector3(-1.75, 1.25, -0.25)

var is_open := true

var _rows: Array[Node3D] = []
var _part := 1.0
var _wall: AnimatableBody3D
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var tall := HIGH / ROWS
	for i: int in ROWS:
		var row := pivot(Vector3.ZERO)
		rounded(Vector3(WIDE, tall - 0.008, 0.035), 0.006, Vector3(0, 0, 0), "#f3f0e7 r0.45", row)
		for k: int in 4:
			rounded(Vector3(WIDE / 4.0 - 0.12, tall - 0.16, 0.012), 0.005, Vector3((k - 1.5) * WIDE / 4.0, 0, 0.018), "#e6e2d6 r0.45" if i < 3 else "#39424e r0.1", row)
		_rows.append(row)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * (WIDE / 2 - 0.02), 0, -0.09), Vector3(side * (WIDE / 2 - 0.02), HIGH - 0.05, -0.09), Vector3(side * (WIDE / 2 - 0.02), HIGH + 0.14, -0.3), Vector3(side * (WIDE / 2 - 0.02), HIGH + 0.16, -2.5)], 0.014, "#9a9ea2 r0.4 m0.7")
	_wall = AnimatableBody3D.new()
	_wall.sync_to_physics = false
	Blocks.add_shape(_wall, "Shape", Vector3(WIDE, HIGH, 0.08), Vector3(0, HIGH / 2, -0.05))
	add_child(_wall)
	for outside: bool in [false, true]:
		var at := Vector3(1.62, 1.2, 0.1) if outside else button_at
		var plate := pivot(at)
		plate.rotation.y = 0.0 if outside else PI
		rounded(Vector3(0.08, 0.12, 0.02), 0.006, Vector3.ZERO, "#e8e4d6 r0.4", plate)
		cylinder(0.018, 0.014, Vector3(0, 0, 0.012), "#6b8f5a r0.4", plate).rotation.x = PI / 2.0
		_handles.append(handle("", Vector3(0.18, 0.22, 0.1), Vector3.ZERO, func(_player: Player) -> void: run(not is_open), plate))
	_place()
	_say()
	_wall.collision_layer = 0
	set_process(false)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_part = 1.0 if is_open else 0.0
	_place()
	_say()
	_settle()


func run(open: bool) -> void:
	if is_processing():
		return
	is_open = open
	sound("switch", button_at, -12.0)
	sound("suburb_garage_door", Vector3(0, HIGH, -0.5), -7.0)
	_wall.collision_layer = 0
	_say()
	set_process(true)


func _process(delta: float) -> void:
	_part = move_toward(_part, 1.0 if is_open else 0.0, delta / SECONDS)
	_place()
	if _part == (1.0 if is_open else 0.0):
		set_process(false)
		_settle()


func _settle() -> void:
	while is_inside_tree() and not is_open and _blocked():
		await get_tree().create_timer(0.3, false).timeout
	_wall.collision_layer = 0 if is_open else 1


func _blocked() -> bool:
	var who := SuburbTown.of(self).player()
	if who == null:
		return false
	var at := to_local(who.global_position)
	return absf(at.x) < WIDE / 2 + 0.35 and absf(at.z + 0.05) < 0.4 and absf(at.y) < 2.0


## Slides each row up the track and round the bend.
func _place() -> void:
	var tall := HIGH / ROWS
	for i: int in ROWS:
		var along := tall * (i + 0.5) + _part * (HIGH + 0.12)
		var bend := HIGH + 0.02
		if along < bend:
			_rows[i].position = Vector3(0, along, -0.05)
			_rows[i].rotation.x = 0.0
		else:
			_rows[i].position = Vector3(0, HIGH + 0.18, -0.12 - (along - bend))
			_rows[i].rotation.x = -PI / 2.0


func _say() -> void:
	for made: Interactable in _handles:
		made.prompt = "Close the garage" if is_open else "Open the garage"
