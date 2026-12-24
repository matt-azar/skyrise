class_name CathedralRoofVane
extends Prop
## The weathercock, which is a gull in gilt, with a crank to oil its bearing. The wind on this roof goes where
## it points, and not the other way about: the kite and the live gulls ask `wind()`.

const TOP := 4.35
const GROUP := &"cathedral_vane"

var heading := 0.7 ## Radians about +Y. It points into the wind.

var _cock: Node3D
var _crank: Node3D
var _station: PropStation
var _speed := 0.0
var _squeal: AudioStreamPlayer3D
var _turned := 0.0
var _told := false


## Which way the wind blows, along the ground.
static func wind(from: Node) -> Vector3:
	var vane := from.get_tree().get_first_node_in_group(GROUP) as CathedralRoofVane if from.is_inside_tree() else null
	return Vector3(1, 0, 0) if vane == null else -(vane.global_basis * Basis(Vector3.UP, vane.heading) * Vector3(0, 0, 1))


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_cock = pivot(Vector3(0, TOP, 0))
	var gilt := "#c79a45 r0.3 m0.9"
	var bird := BowlingAssembly.new()
	bird.tube([Vector3(0, 0, -0.62), Vector3(0, 0, 0.62)], 0.012, CathedralRoof.IRON, 6)
	bird.prism(PackedVector2Array([Vector2(0, -0.05), Vector2(0.12, 0), Vector2(0, 0.05)]), 0.012, Vector3(0, 0, 0.6), gilt, Vector3(0, -90, 0))
	# Seen from the side: X here is toward the wind.
	bird.prism(PackedVector2Array([Vector2(-0.55, 0.3), Vector2(-0.34, 0.2), Vector2(-0.12, 0.12), Vector2(0.06, 0.12), Vector2(0.2, 0.2), Vector2(0.27, 0.36), Vector2(0.36, 0.4), Vector2(0.48, 0.39), Vector2(0.37, 0.45),
			Vector2(0.3, 0.5), Vector2(0.21, 0.5), Vector2(0.14, 0.42), Vector2(0.06, 0.33), Vector2(-0.12, 0.31), Vector2(-0.3, 0.3)]), 0.03, Vector3.ZERO, gilt, Vector3(0, -90, 0))
	bird.prism(PackedVector2Array([Vector2(0.08, 0.27), Vector2(-0.14, 0.6), Vector2(-0.42, 0.78), Vector2(-0.3, 0.52), Vector2(-0.2, 0.24)]), 0.05, Vector3.ZERO, gilt, Vector3(0, -90, 0))
	bird.cylinder(0.012, 0.14, Vector3(0, 0.07, 0), CathedralRoof.IRON)
	bird.ball(Vector3.ONE * 0.09, Vector3(0, -0.04, 0), gilt)
	part(bird.build(), Vector3.ZERO, _cock)
	_crank = pivot(Vector3(0, 0.98, 0.2))
	var handle_ := BowlingAssembly.new()
	handle_.cylinder(0.03, 0.05, Vector3.ZERO, CathedralRoof.BRASS, Vector3(90, 0, 0))
	handle_.box(Vector3(0.03, 0.22, 0.014), Vector3(0, 0.1, 0.03), CathedralRoof.IRON)
	handle_.cylinder(0.014, 0.11, Vector3(0, 0.2, 0.09), CathedralRoof.ASH, Vector3(90, 0, 0), 10)
	part(handle_.build(), Vector3.ZERO, _crank)
	_squeal = loop("loop_cathedral_roof_vane", Vector3(0, 1.0, 0), -8.0, 14.0)
	_station = station("Turn the weathercock", "[A] [D]  Turn the crank      [Esc]  Let go", Vector3(0.42, 0.55, 0.5), Vector3(0, 0.95, 0.1), Vector3(0.55, 1.62, 1.75), Vector3(0, 2.75, 0))
	_station.field_of_view = 82.0
	_station.finished.connect(func() -> void: _squeal.stop())
	_station.began.connect(func() -> void: set_process(true))
	set_process(false)
	_show()


func capture() -> Variant:
	return heading


func restore(state: Variant) -> void:
	heading = float(state)
	_show()


func _show() -> void:
	_cock.rotation.y = heading
	_crank.rotation.z = -heading * 7.0


func _process(delta: float) -> void:
	_speed = move_toward(_speed, -_station.stick().x * 0.9, delta * 2.4)
	heading = wrapf(heading + _speed * delta, -PI, PI)
	_turned += absf(_speed) * delta
	_show()
	var moving := absf(_speed) > 0.05
	if moving != _squeal.playing:
		_squeal.playing = moving
	_squeal.pitch_scale = 0.75 + 0.3 * absf(_speed)
	if _turned > 1.2 and not _told:
		_told = true
		sound("cathedral_roof_gust", Vector3(0, 2, 0), -3.0)
		Captions.say(self, "You turn the bird. A moment later, the wind comes round to match.", 4.0)
	if not _station.in_use() and not moving:
		set_process(false)
