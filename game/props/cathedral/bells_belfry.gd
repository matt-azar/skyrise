class_name CathedralBellsBelfry
extends Prop
## The eight bells in their frame, swinging as their ropes are rung in the room below.
## The origin is on the floor in the middle of the frame, which floor data draws.

const GROUP := &"cathedral_bells_belfry"
const MODEL := "res://art/models/cathedral_bells/bell.glb"
## Mouths, treble to tenor, and where each hangs. tools/cathedral/bells_models.py has the same.
const MOUTHS: Array[float] = [0.70, 0.73, 0.78, 0.85, 0.93, 0.98, 1.08, 1.20]
const AXLE := 1.42
const LETTERS := "res://art/models/cathedral_bells/letters.glb"
const ABOUT := "res://data/cathedral/bells_ring.json"

@export var places: Array = [] ## [x, z] of each bell, treble to tenor

var _bells: Array[Node3D] = []
var _clappers: Array[Node3D] = []
var _still := false
var _about: Array = []
var _wind: AudioStreamPlayer3D


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var scene := (load(MODEL) as PackedScene).instantiate()
	var swing := (scene.get_node(^"swing") as MeshInstance3D).mesh
	var clapper := (scene.get_node(^"clapper") as MeshInstance3D).mesh
	scene.free()
	var letters := (load(LETTERS) as PackedScene).instantiate()
	_about = (Building.read_json(ABOUT) as Dictionary).bells
	for i: int in 8:
		var hung := pivot(_place(i))
		part(swing, Vector3.ZERO, hung).scale = Vector3.ONE * MOUTHS[i]
		var tongue := part(clapper, Vector3.ZERO, hung)
		tongue.scale = Vector3.ONE * MOUTHS[i]
		var cast := part((letters.get_node(NodePath("letters_%d" % (i + 1))) as MeshInstance3D).mesh, Vector3.ZERO, hung)
		cast.scale = Vector3.ONE * MOUTHS[i]
		cast.visibility_range_end = 9.0
		cast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bells.append(hung)
		_clappers.append(tongue)
		# Ropes run from the wheels down through the floor.
		var rope: Array[Vector3] = [_place(i) + Vector3(MOUTHS[i] * 0.8, 0, -0.53 * MOUTHS[i]), Vector3(_place(i).x + MOUTHS[i] * 0.8, -0.02, _place(i).z - 0.53 * MOUTHS[i])]
		tube(rope, 0.011, "#8f7a55 r0.95")
		_name(i)
	letters.free()
	for piece: Node in find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).visibility_range_end = (piece as MeshInstance3D).visibility_range_end if (piece as MeshInstance3D).visibility_range_end > 0.0 else 20.0
	_wind = loop("loop_cathedral_bells_wind", Vector3(0, 2.6, 1.0), -13.0, 24.0)
	_wind.unit_size = 9.0
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_hear_wind)
	add_child(timer)


## The wind through the louvers, only while somebody is up here.
func _hear_wind() -> void:
	var camera := get_viewport().get_camera_3d()
	var here := camera != null and to_local(camera.global_position).y > 0.0 and camera.global_position.distance_to(global_position) < 18.0
	if here and not _wind.playing:
		_wind.play()
	elif not here and _wind.playing:
		_wind.stop()


## A brass plate for each bell, on the side of the frame nearest it.
func _name(i: int) -> void:
	var west := _place(i).x < 0.0
	var plate := pivot(Vector3(-2.556 if west else 2.306, 1.42, _place(i).z))
	plate.rotation.y = -PI / 2.0 if west else PI / 2.0
	box(Vector3(0.36, 0.13, 0.008), Vector3(0, 0, 0.0), "cathedral_bells_brass", plate)
	words("%d   %s" % [i + 1, String(_about[i].name).to_upper()], 0.05, Vector3(0, 0, 0.006), Color("1d1a18"), "serif_bold", plate).visibility_range_end = 9.0
	handle("Read the bell", Vector3(0.42, 0.24, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		Captions.say(self, "%s, %s. The bell reads: \"%s\"%s" % [_about[i].name, _about[i].weight, _about[i].line, " " + _about[i].from + "." if i < 7 else ""], 6.0), plate)


func place_of(bell: int) -> Vector3:
	return to_global(_place(bell - 1))


func _place(i: int) -> Vector3:
	return Vector3(float(places[i][0]), AXLE, float(places[i][1])) if i < places.size() else Vector3(i - 3.5, AXLE, 0)


func _process(_delta: float) -> void:
	var ring := CathedralBellsRing.of(self)
	if ring == null or not ring.is_moving():
		if _still:
			return
		_still = true
	else:
		_still = false
		if ring._here() != 1:
			return
	if ring == null:
		return
	for i: int in 8:
		_bells[i].rotation.z = deg_to_rad(ring.angle(i + 1))
		_clappers[i].rotation.z = deg_to_rad(ring.clapper(i + 1))
