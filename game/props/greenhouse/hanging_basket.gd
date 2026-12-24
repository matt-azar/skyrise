extends Prop
## A wire basket on a chain. The origin is the hook in the ceiling, so place it
## with `y` at the ceiling. A push sets it swinging.

const IRON := "#22382f r0.5 m0.4"
const HOLDER := 0.34 # From the rim up to the ring that the rods meet in.

static var _baskets: Dictionary[String, Array] = {}

@export_enum("pothos", "spider_plant", "boston_fern", "ghost_fern", "begonia", "air_plant") var kind := "pothos"
## 0 picks one by where it hangs.
@export var seed := 0
## From the hook down to the basket's rim.
@export var drop := 1.3
@export var size := 1.0

var _swing: Node3D
var _lean := Vector2.ZERO
var _speed := Vector2.ZERO
var _pull := 9.0


func _ready() -> void:
	set_process(false)
	var number := seed if seed != 0 else absi(hash(global_position.snappedf(0.1))) % 9973 + 1
	drop = maxf(drop, HOLDER + 0.05)
	_pull = 9.8 / drop
	_swing = pivot(Vector3.ZERO)
	_swing.rotation.y = fmod(number * 2.4, TAU)
	var parts := _basket(snappedf(drop, 0.01))
	part(parts[0] as Mesh, Vector3.ZERO, _swing)
	part(parts[1] as Mesh, Vector3.ZERO, _swing)
	var plant := part(GreenhousePlants.grow(kind, number, size), Vector3(0, -drop - 0.01, 0), _swing)
	var touch := GreenhouseThirst.new(GreenhousePlantLabels.short(kind), "Push the basket", _push)
	touch.position = Vector3(0, -drop, 0)
	touch.watered.connect(func() -> void: _shove(Vector2(randf_range(-0.2, 0.2), 0.12)))
	_swing.add_child(touch)
	Blocks.add_shape(touch, "Shape", Vector3(0.42, 0.42, 0.42), Vector3(0, -0.02, 0))
	plant.name = "Plant"


func _push(player: Player) -> void:
	var way := Vector3(0, 0, -1)
	if player != null:
		way = global_position - player.global_position
	way = _swing.global_basis.inverse() * Vector3(way.x, 0, way.z).normalized()
	_shove(Vector2(way.x, way.z) * 0.55)
	sound("greenhouse_plant_creak", Vector3.ZERO, -12.0, randf_range(0.92, 1.08))


func _shove(speed: Vector2) -> void:
	_speed += speed
	set_process(true)


## Swings on its hook until it hangs still again.
func _process(delta: float) -> void:
	_speed -= (_lean * _pull + _speed * 0.35) * delta
	_lean += _speed * delta
	if _lean.length() < 0.001 and _speed.length() < 0.004:
		_lean = Vector2.ZERO
		_speed = Vector2.ZERO
		set_process(false)
	_swing.rotation.x = -_lean.y
	_swing.rotation.z = _lean.x


## The moss lining and the ironwork.
static func _basket(long: float) -> Array:
	var key := "%.2f" % long
	if _baskets.has(key):
		return _baskets[key]
	var b := GreenhouseFoliage.new(4)
	b.pattern(GreenhouseFoliage.ROUGH, 190)
	var bowl := PackedVector2Array()
	for i: int in 7:
		var angle := PI / 2.0 * i / 6.0
		bowl.append(Vector2(sin(angle) * 0.15, -long - cos(angle) * 0.13))
	bowl.append_array([Vector2(0.145, -long + 0.012), Vector2(0.128, -long + 0.004), Vector2(0.12, -long - 0.015), Vector2(0, -long - 0.008)])
	b.take(Shapes.lathe(bowl, null, 18), Transform3D.IDENTITY, Color("6d6a3a"))
	b.pattern()
	for i: int in 130: # Moss that hangs out between the wires.
		var angle := b.random.randf_range(0.5, 1.6)
		var way := Vector3(sin(angle), -cos(angle), 0).rotated(Vector3.UP, i * 2.4)
		var foot := Vector3(0, -long, 0) + way * Vector3(0.149, 0.129, 0.149)
		b.spine(foot, foot + way * 0.016 + Vector3(b.vary(0, 0.012), -0.016, b.vary(0, 0.012)), 0.012, Color("5c5c30"), b.shade(Color("8a8c4a"), 0.2))
	var iron := GreenhouseFoliage.new(5)
	for ring: Vector2 in [Vector2(0.153, 0.004), Vector2(0.139, -0.06), Vector2(0.09, -0.106)]:
		var path: Array[Vector3] = []
		for i: int in 19:
			path.append(Vector3(ring.x, ring.y - long, 0).rotated(Vector3.UP, TAU * i / 18.0))
		iron.stem(path, 0.0035 if ring.y > 0.0 else 0.0018, 0.0035 if ring.y > 0.0 else 0.0018, Color.WHITE, 4)
	for rib: int in 10:
		var path: Array[Vector3] = []
		for i: int in 6:
			var angle := PI / 2.0 * i / 5.0
			path.append(Vector3(sin(angle) * 0.153, -long - cos(angle) * 0.134, 0).rotated(Vector3.UP, TAU * rib / 10.0))
		iron.stem(path, 0.0018, 0.0018, Color.WHITE, 3)
	var meet := Vector3(0, -long + HOLDER, 0)
	for rod: int in 3:
		var foot := Vector3(0.153, -long + 0.004, 0).rotated(Vector3.UP, TAU * rod / 3.0)
		iron.stem([foot + Vector3.DOWN * 0.012, foot, foot.lerp(meet, 0.5) + Vector3(foot.x, 0, foot.z) * 0.16, meet], 0.0024, 0.0024, Color.WHITE, 4)
	iron.blob(Vector3(0, -long - 0.142, 0), Vector3(0.012, 0.016, 0.012), Color.WHITE, 4, 8)
	iron.blob(meet, Vector3(0.012, 0.014, 0.012), Color.WHITE, 4, 8)
	var links := maxi(roundi((long - HOLDER) / 0.034), 1)
	for link: int in links:
		var middle := meet.lerp(Vector3.ZERO, (link + 0.5) / links)
		var tall := (long - HOLDER) / links * 0.62
		var path: Array[Vector3] = []
		for i: int in 7:
			var angle := TAU * i / 6.0
			path.append(middle + Vector3(cos(angle) * 0.0085, sin(angle) * tall, 0).rotated(Vector3.UP, PI / 2.0 * (link % 2)))
		iron.stem(path, 0.0022, 0.0022, Color.WHITE, 3)
	iron.blob(Vector3(0, -0.006, 0), Vector3(0.04, 0.012, 0.04), Color.WHITE, 3, 12)
	var frame := iron.finish()
	frame.surface_set_material(0, Blocks.material(IRON))
	_baskets[key] = [b.finish(0.1), frame]
	return _baskets[key]
