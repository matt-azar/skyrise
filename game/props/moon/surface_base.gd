class_name MoonSurfaceBase
extends Prop
## What the base looks like from outside, and the yard around it: the hull over the plain walls, tanks, stores,
## cables, banks of dust and sandbags. The origin is the middle of the floor.
##
## All of it is sculpted by tools/moon/models/outside_hull.py and outside_yard.py, which say where everything stands.

const LAND := -0.5
const LADDER := Vector3(-18.92, 0, 5.6)
const CHAIR := Vector3(-12, 4.75, 3)
const CELL := 14.0 # Small stones are drawn in squares this wide.
const STONES_REACH := 34.0

var _hull: Dictionary[String, Mesh] = {}
var _yard: Dictionary[String, Mesh] = {}
var _things: Dictionary[String, Mesh] = {}
var _stones: Dictionary[String, Mesh] = {}
var _lying: Dictionary = {}
var _climbing := false


## Runs on the reading thread.
func prepare() -> void:
	_hull = MoonSurfaceKit.meshes("hull")
	_yard = MoonSurfaceKit.meshes("yard")
	_things = MoonSurfaceKit.meshes("things")
	_stones = MoonSurfaceKit.meshes("rocks")
	_lying = Building.read_json("res://data/moon/outside.json")


func _ready() -> void:
	if _hull.is_empty():
		prepare()
	var high := MoonSurfaceKit.paint(false, 1.3, LAND)
	var low := MoonSurfaceKit.paint(false, 0.35, LAND)
	for id: String in ["Skin", "Fittings"]:
		MoonSurfaceKit.show_painted(self, _hull[id], high).name = id
	MoonSurfaceKit.show_painted(self, _yard["Near"], low).name = "Yard"
	MoonSurfaceKit.show_painted(self, _yard["Bank"], MoonSurfaceKit.look("dust")).name = "Bank"
	for from: Dictionary[String, Mesh] in [_hull, _yard]:
		MoonSurfaceKit.solid(self, from["Solid"])
		MoonSurfaceKit.show_painted(self, from["Words"], MoonSurfaceKit.stencil()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MoonSurfaceKit.solid(self, _yard["Bank"])
	_lay_bags(low)
	_lay_stones()
	seat_up_there()
	handle("Climb up", Vector3(0.3, 2.2, 0.6), LADDER + Vector3(-0.25, 0.9, 0), _climb)
	MoonBase.outdoors(self)


func _lay_bags(with: Material) -> void:
	var spots: Array[Transform3D] = []
	for bag: Array in _lying.bags:
		spots.append(Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(bag[3]), deg_to_rad(bag[4]))).scaled(Vector3.ONE * float(bag[5])), Vector3(bag[0], bag[1], bag[2])))
	MoonSurfaceKit.show_many(self, _things["Bag"], with, spots).name = "Sandbags"


## Stones small enough to step on. Every square has one shape of them, turned and sized differently.
func _lay_stones() -> void:
	var squares: Dictionary[Vector2i, Array] = {}
	for stone: Array in _lying.stones:
		squares.get_or_add(Vector2i(floori(stone[0] / CELL), floori(stone[1] / CELL)), []).append(stone)
	for square: Vector2i in squares:
		var middle := Vector3((square.x + 0.5) * CELL, 0, (square.y + 0.5) * CELL)
		var spots: Array[Transform3D] = []
		for stone: Array in squares[square]:
			var size: float = stone[2]
			var at := Vector3(stone[0], 0, stone[1])
			at.y = MoonGround.height(to_global(at)) - global_position.y + size * 0.12
			var turn := deg_to_rad(stone[3])
			spots.append(Transform3D(Basis.from_euler(Vector3(turn * 3.1, turn, turn * 1.7)).scaled(Vector3(size, size * 0.8, size)), at - middle))
		var shown := MoonSurfaceKit.show_many(self, _stones["Stone%d" % (posmod(square.x + square.y * 2, 3) + 1)], MoonSurfaceKit.look("rock"), spots, STONES_REACH)
		shown.position = middle
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Up the ladder at the west end to the galley's roof. The way down is to jump.
func _climb(who: Player) -> void:
	if _climbing:
		return
	_climbing = true
	who.frozen = true
	var from := who.global_position
	var foot := to_global(LADDER + Vector3(-0.6, LAND, 0))
	var top := to_global(Vector3(-17.2, 4.32, 5.4))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(part: float) -> void: _put(who, from.lerp(foot, part)), 0.0, 1.0, 0.4)
	tween.tween_method(func(part: float) -> void: _put(who, Vector3(foot.x, lerpf(foot.y, top.y + 0.1, part), foot.z)), 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part: float) -> void: _put(who, Vector3(foot.x, top.y + 0.1, foot.z).lerp(top, part)), 0.0, 1.0, 0.7)
	tween.finished.connect(func() -> void:
		_climbing = false
		if is_instance_valid(who):
			who.frozen = false)
	for i: int in 5:
		get_tree().create_timer(0.5 + 0.5 * i).timeout.connect(func() -> void: sound("elevator_ding", LADDER, -26.0, 0.35))


func _put(who: Player, at: Vector3) -> void:
	if is_instance_valid(who):
		who.place(at)


func _exit_tree() -> void:
	if _climbing:
		_climbing = false
		var who := get_tree().get_first_node_in_group(&"player") as Player
		if who != null:
			who.frozen = false


## Somebody's favorite place, on the ridge of the galley.
func seat_up_there() -> void:
	MoonSurfaceKit.show_painted(self, _things["ChairOrange"], MoonSurfaceKit.paint(), CHAIR)
	MoonSurfaceKit.seat(self, CHAIR + Vector3(0, 0.455, 0.02))
