extends Prop
## The makers' model of the suite, their own gallery included. A small figure
## stands in it wherever the player does.

const SCALE := 1.0 / 15.0
const WEST := 1.7
const EAST := 20.0
const NORTH := -5.0
const SOUTH := 15.0
const GROUND := 0.9
const WALL := 0.13
const STEP_SECONDS := 0.35
const INDOORS: Array[String] = ["suite", "wardrobe", "bathroom", "gallery"]

var _figure: Node3D
var _slab: Node3D
var _supper: Node3D
var _capsule: Node3D
var _room: WhiteRoom
var _next := 0.0
var _was := Vector3.INF


func _ready() -> void:
	var still := Node3D.new()
	_plate(still, 1.7, 3.2, 17.2, 15.0, "#e4eef2 g0.22")
	_plate(still, 1.7, 1.3, 8.0, 3.2, "#e4eef2 g0.18")
	_plate(still, 8.0, -5.0, 17.2, 3.2, "#e4eef2 g0.18")
	_plate(still, 17.2, -5.0, 20.0, 15.0, "#2a3238 r0.9")
	for wall: Array in [[1.7, 3.2, 4.1, 3.2], [5.1, 3.2, 12.8, 3.2], [13.8, 3.2, 17.2, 3.2], [1.7, 15, 20, 15], [1.7, 1.3, 1.7, 8.5], [1.7, 9.5, 1.7, 15], [1.7, 1.3, 8, 1.3],
			[8, -5, 8, 1.8], [8, 2.7, 8, 3.2], [8, -5, 9, -5], [10, -5, 17.9, -5], [19.3, -5, 20, -5], [17.2, -5, 17.2, 6.3], [17.2, 9.7, 17.2, 15], [20, -5, 20, 15]]:
		var a := _spot(wall[0], wall[1])
		var c := _spot(wall[2], wall[3])
		box(Vector3(absf(c.x - a.x) + 0.012, WALL, absf(c.z - a.z) + 0.012), (a + c) / 2.0 + Vector3.UP * WALL / 2.0, "#c4ccc0 r0.8", still)
	box(Vector3(0.012, 0.046, 3.4 * SCALE), _spot(17.2, 8) + Vector3.UP * 0.023, "#c4ccc0 r0.8", still)
	box(Vector3(0.004, 0.08, 3.4 * SCALE), _spot(17.2, 8) + Vector3.UP * 0.085, "#9fc4d8 r0.1 a0.3", still)
	rounded(Vector3(2.1, 0.55, 2.1) * SCALE, 0.008, _spot(12.6, 13.55) + Vector3.UP * 0.018, "#6f8f78 r0.8", still)
	box(Vector3(2.1, 1.2, 0.1) * SCALE, _spot(12.6, 14.7) + Vector3.UP * 0.04, "#e6e8e0 r0.6", still)
	rounded(Vector3(0.5, 0.75, 3.2) * SCALE, 0.006, _spot(17.7, 8) + Vector3.UP * 0.025, "#56656e r0.5", still)
	rounded(Vector3(1.24, 0.85, 1.36) * SCALE, 0.006, _spot(global_position.x, global_position.z) + Vector3.UP * 0.028, "#56656e r0.5", still)
	add_child(still)
	part(WhiteRoomKit.join(still), Vector3.ZERO)
	_slab = pivot(_spot(12.6, 9.7))
	box(Vector3(1.12, 2.52, 0.28) * SCALE, Vector3.UP * 1.26 * SCALE, "#020203 r0.1", _slab)
	_supper = pivot(_spot(8.4, 6.0))
	cylinder(0.75 * SCALE, 0.03 * SCALE, Vector3.UP * 0.74 * SCALE, "#eef0ec r0.8", _supper)
	cylinder(0.08 * SCALE, 0.74 * SCALE, Vector3.UP * 0.37 * SCALE, "#e6e8e0 r0.6", _supper)
	_capsule = pivot(_spot(5.4, 12.0))
	ball(1.1 * SCALE, Vector3.UP * 1.1 * SCALE, "#e8ebe8 r0.4", _capsule)
	_figure = pivot(_spot(18.6, -4.0))
	lathe([Vector2(0.018, 0), Vector2(0.018, 0.004), Vector2(0.008, 0.012), Vector2(0.013, 0.07), Vector2(0.016, 0.082), Vector2(0.004, 0.092), Vector2(0, 0.092)], Vector3.ZERO, "#e8b45a r0.4 g0.35", _figure)
	ball(0.0125, Vector3(0, 0.104, 0), "#e8b45a r0.4 g0.35", _figure)
	var made := station("Look at the model", "[Esc]  Step back", Vector3(1.2, 0.2, 1.32), Vector3(0, GROUND + 0.1, 0),
			Vector3(-0.72, GROUND + 0.85, 0.62), Vector3(0.05, GROUND + 0.02, -0.02))
	made.began.connect(func() -> void:
		fact("white_room_model")
		Captions.say(self, "There is a small figure in it, looking at a small table.", 5.0))
	_room = WhiteRoom.of(self)


func _spot(x: float, z: float) -> Vector3:
	return Vector3((x - (WEST + EAST) / 2.0) * SCALE, GROUND, (z - (NORTH + SOUTH) / 2.0) * SCALE)


func _plate(on: Node3D, x0: float, z0: float, x1: float, z1: float, paint: String) -> void:
	box(Vector3((x1 - x0) * SCALE, 0.01, (z1 - z0) * SCALE), (_spot(x0, z0) + _spot(x1, z1)) / 2.0, paint, on)


## The figure is moved a little at a time, as if by somebody careful.
func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or _room == null:
		return
	_next = STEP_SECONDS
	_slab.visible = _room.age == WhiteRoom.SLAB
	_supper.visible = _room.age == WhiteRoom.DINNER
	_capsule.visible = _room.age <= WhiteRoom.DINNER
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var place := _room.player_place()
	var to := _spot(18.6, -4.4)
	var facing := 0.0
	if place in INDOORS:
		var at := (_room.get_parent() as Node3D).to_local(player.global_position)
		to = _spot(at.x, at.z)
		facing = player.yaw
	else: # Taken out, and laid on the edge of the table until it is needed.
		to = Vector3(0.655, GROUND - 0.003, 0.3)
	_figure.rotation = Vector3(0, facing, 0) if place in INDOORS else Vector3(PI / 2.0, 0, 0)
	if to.distance_to(_was) > 0.004:
		if _was != Vector3.INF and player.global_position.distance_to(global_position) < 2.5:
			sound("click", to, -34.0, 1.8)
		_was = to
		create_tween().tween_property(_figure, "position", to, 0.16)
