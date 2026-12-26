class_name GarageCourse
extends Prop
## A timed lap of the lower deck: over the hose, round into the car wash, out at its
## far end and back between the cones. Each cone that is knocked over adds a second.
## The clock over the lane runs while a lap does, and its red hand stays at the best.
##
## The origin is under the middle of the hose, which lies along Z. The lane is to +X.

signal lapped(seconds: float)

const BEST := "garage:best_course"
const PENALTY := 1.0
const WIDE := 5.2
const TIMES := {"Sal": 17.4, "Moe": 19.9, "Ivy": 21.2, "Big Dennis": 33.0}
const CHALK := Color("e8e4d4")
const YELLOW := Color("e8d9a0")
## Seen from the hose, as x, z, x, z: the inside of the wash and of the lane.
const WASH := [3.0, -11.6, 25.0, -5.6]
const LANE := [3.0, -3.2, 21.0, 3.2]

@export var cones := "Cones"
@export var clock_at := [-4.2, 2.66, -0.7]
@export var board_at := [5.6, 1.5, -4.06]

var going := false
var time := 0.0

var _washed := false
var _ends := {} # Which ends of the lane were seen.
var _last := {}
var _hand: Node3D
var _red: Node3D
var _face: MeshInstance3D
var _yours: Label3D


func _ready() -> void:
	tube([Vector3(0, 0.018, -WIDE / 2.0), Vector3(0, 0.018, WIDE / 2.0)], 0.017, "#131313 r0.8")
	for z: float in [-WIDE / 2.0 + 0.3, 0.0, WIDE / 2.0 - 0.3]:
		box(Vector3(0.12, 0.012, 0.05), Vector3(0, 0.03, z), "steel")
	_build_clock()
	_build_board()
	Blocks.light_from_probes(self)
	var basement := Basement.of(self)
	basement.power_changed.connect(_power)
	_power(basement.power())
	Facts.fact_changed.connect(func(id: String, _value: Variant) -> void:
		if id == BEST:
			_show())
	_show()


# Building ------------------------------------------------------------------------------------


## A big dial of sixty seconds, hung so that drivers coming down the lane face it.
func _build_clock() -> void:
	var at := pivot(Vector3(clock_at[0], clock_at[1], clock_at[2]))
	at.rotation.y = PI / 2.0
	for x: float in [-0.26, 0.26]:
		cylinder(0.012, 1.02 - 0.32, Vector3(x, 0.74, 0), "steel", at)
	var rim := lathe([Vector2(0.0, -0.07), Vector2(0.4, -0.07), Vector2(0.45, -0.04), Vector2(0.455, 0.05), Vector2(0.43, 0.075), Vector2(0.415, 0.05)] as Array[Vector2], Vector3.ZERO, "#b3482a r0.45", at)
	rim.rotation.x = PI / 2.0
	_face = cylinder(0.42, 0.006, Vector3(0, 0, 0.045), "#efe7cf r0.6", at)
	_face.rotation.x = PI / 2.0
	for i: int in 60:
		var angle := i * TAU / 60.0
		var long := 0.052 if i % 5 == 0 else 0.024
		var mark := box(Vector3(0.013 if i % 5 == 0 else 0.005, long, 0.002), Vector3(sin(angle), cos(angle), 0) * (0.408 - long / 2.0) + Vector3(0, 0, 0.0495), "#1f1b18 r0.7", at)
		mark.rotation.z = -angle
		mark.visibility_range_end = 30.0
	for i: int in 12:
		var angle := i * TAU / 12.0
		words(str(i * 5 if i else 60), 0.082, Vector3(sin(angle), cos(angle), 0) * 0.305 + Vector3(0, 0, 0.05), Color("1f1b18"), "sign", at)
	words("LAP", 0.05, Vector3(0, 0.13, 0.05), Color("1f1b18"), "bold", at)
	_red = pivot(Vector3(0, 0, 0.054), at)
	box(Vector3(0.016, 0.37, 0.002), Vector3(0, 0.185, 0), "#c02a18 r0.5", _red).visibility_range_end = 40.0
	_hand = pivot(Vector3(0, 0, 0.058), at)
	box(Vector3(0.012, 0.47, 0.002), Vector3(0, 0.155, 0), "#141210 r0.5", _hand).visibility_range_end = 40.0
	cylinder(0.026, 0.02, Vector3.ZERO, "#141210 r0.4", _hand).rotation.x = PI / 2.0


func _build_board() -> void:
	var board := pivot(Vector3(board_at[0], board_at[1], board_at[2]))
	var size := Vector2(1.04, 1.12)
	box(Vector3(size.x + 0.09, size.y + 0.09, 0.03), Vector3(0, 0, 0.015), "#6b4322 r0.6", board)
	box(Vector3(size.x, size.y, 0.01), Vector3(0, 0, 0.03), "#1f2a26 r0.9", board)
	box(Vector3(size.x, 0.02, 0.06), Vector3(0, -size.y / 2.0 - 0.03, 0.06), "#6b4322 r0.6", board)
	for i: int in 3:
		cylinder(0.006, 0.07, Vector3(-0.2 + i * 0.11, -size.y / 2.0 - 0.014, 0.06), "#e8e4d6 r1", board).rotation.z = PI / 2.0
	words("WASH AND CONES", 0.105, Vector3(0, 0.45, 0.037), YELLOW, "hand", board)
	words("Start and stop at the hose.", 0.074, Vector3(0, 0.335, 0.037), CHALK, "hand", board)
	words("Each cone down adds a second.", 0.074, Vector3(0, 0.255, 0.037), CHALK, "hand", board)
	var row := 0
	for who: String in TIMES:
		var y := 0.12 - row * 0.1
		words(who, 0.085, Vector3(-0.4, y, 0.037), CHALK, "hand", board).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words(GarageLap.clock(TIMES[who]), 0.085, Vector3(0.4, y, 0.037), CHALK, "hand", board).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row += 1
	box(Vector3(0.84, 0.004, 0.001), Vector3(0, -0.265, 0.036), "#9fb0a0 r1", board)
	words("You", 0.1, Vector3(-0.4, -0.375, 0.037), YELLOW, "hand", board).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_yours = words("", 0.1, Vector3(0.4, -0.375, 0.037), YELLOW, "hand", board)
	_yours.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _power(on: bool) -> void:
	_face.material_override = Blocks.material("#efe7cf r0.6 g0.45") if on else null


func _show() -> void:
	var best: float = Facts.value(BEST, 0.0)
	_yours.text = GarageLap.clock(best) if best > 0.0 else "- : - -"
	_red.visible = best > 0.0
	_red.rotation.z = -best * TAU / 60.0


# The lap ---------------------------------------------------------------------------------------


func _physics_process(delta: float) -> void:
	var car := GarageLap.driven_by_player(self)
	if car == null:
		if going:
			going = false
			_point(0.0)
		_last.clear()
		return
	if going:
		time += delta
		_point(time)
		var at := to_local(car.global_position)
		if absf(at.y) < 1.0:
			if _inside(at, WASH):
				_washed = true
			elif _inside(at, LANE):
				_ends[at.x > 12.0] = true
	for i: int in 2:
		var axle := to_local(car.global_transform * Vector3(0, 0, car.spec.wheels[i][1]))
		if absf(axle.z) < WIDE / 2.0 and absf(axle.y) < 1.0 and _last.has(i) and signf(axle.x) != signf(_last[i]) and absf(axle.x) < 2.0:
			sound("garage_bell", Vector3(0, 0.6, 0), 0.0, 1.0 if i == 1 else 0.97)
			if i == 1:
				_crossed()
		_last[i] = axle.x


static func _inside(at: Vector3, area: Array) -> bool:
	return at.x > area[0] and at.x < area[2] and at.z > area[1] and at.z < area[3]


func _crossed() -> void:
	var course := get_parent().get_node_or_null(NodePath(cones)) as GarageCones
	if going and _washed and _ends.size() == 2:
		var down := course.fallen() if course != null else 0
		var total := time + down * PENALTY
		var best: float = Facts.value(BEST, 0.0)
		if best <= 0.0 or total < best:
			Facts.put(BEST, total, ["garage"])
		Captions.say(self, "Lap time: %s" % GarageLap.clock(total) if down == 0
				else "Lap time: %s, with %d cone%s down" % [GarageLap.clock(total), down, "" if down == 1 else "s"])
		lapped.emit(total)
	# They stand again for the next lap. The driver has passed them.
	if course != null and course.fallen() > 0:
		course.set_up()
	going = true
	time = 0.0
	_washed = false
	_ends = {}


func _point(seconds: float) -> void:
	_hand.rotation.z = -seconds * TAU / 60.0
