extends Prop
## A ladder on a rail. Climb it, ride it, ring the bell at the end, and take
## down the books nobody else can reach.

const Book := preload("res://game/props/mall/east16/book.gd")
const Stock := preload("res://game/props/mall/east16/stock.gd")
const HEIGHT := 2.5
const SPEED := 2.2

## How far it goes either way.
@export var reach := 3.2
@export var start := -1.0

var place := 0.0

var _ladder: AnimatableBody3D
var _station: PropStation
var _rolling: AudioStreamPlayer3D
var _speed := 0.0
var _wandering := 0.0


func _ready() -> void:
	remember()
	add_to_group(&"mall_ladder")
	_ladder = AnimatableBody3D.new()
	_ladder.sync_to_physics = false
	add_child(_ladder)
	Blocks.add_shape(_ladder, "Solid", Vector3(0.48, HEIGHT, 0.2), Vector3(0, HEIGHT / 2, 0.3))
	place = start
	_ladder.position.x = place
	var tools: Dictionary[String, SurfaceTool] = {}
	var lean := Vector3(0, HEIGHT, -0.4)
	for side: float in [-0.22, 0.22]:
		_add(tools, "wood", Shapes.tube(PackedVector3Array([Vector3(side, 0.09, 0.44), Vector3(side, 0.09, 0.44) + lean]), 0.024, null, 8), Vector3.ZERO)
		_add(tools, "brass", Shapes.sphere(Vector3(0.035, 0.1, 0.1), null, 14), Vector3(side, 0.05, 0.44))
		_add(tools, "brass", Shapes.tube(PackedVector3Array([Vector3(side, HEIGHT + 0.06, 0.05), Vector3(side, HEIGHT + 0.13, 0.02), Vector3(side, HEIGHT + 0.06, -0.02)]), 0.011, null, 6), Vector3.ZERO)
	for i: int in 8:
		_add(tools, "wood", Stock.block(Vector3(0.43, 0.026, 0.1)), Vector3(0, 0.09, 0.44) + lean * ((i + 1) / 9.0))
	var whole := ArrayMesh.new()
	for material: String in tools:
		tools[material].commit(whole)
	part(whole, Vector3.ZERO, _ladder)
	_station = PropStation.new()
	_station.name = "Station"
	_station.prompt = "Climb the ladder"
	_station.hint = "[A] [D]  Ride     [E]  Take down the book in front of you     [Esc]  Climb down"
	_station.position = Vector3(0, 1.55, 0.36)
	_ladder.add_child(_station)
	Blocks.add_shape(_station, "Shape", Vector3(0.52, 1.7, 0.36), Vector3.ZERO)
	_station.view = Marker3D.new()
	_station.view.position = Vector3(0, 0.78, 0.42)
	_station.view.rotation_degrees.x = -4.0
	_station.add_child(_station.view)
	_station.pressed.connect(_on_pressed)
	handle("Give it a push", Vector3(0.52, 0.62, 0.34), Vector3(0, 0.36, 0.42), func(player: Player) -> void:
		_speed = SPEED * (1.0 if player.global_position.x < _ladder.global_position.x or place < -reach + 0.4 else -1.0), _ladder)
	_rolling = loop("loop_mall_ladder", Vector3(0, HEIGHT, 0), -8.0, 14.0, _ladder)
	for side: float in [-1.0, 1.0]: # A bell at each end of the rail.
		lathe([Vector2(0.045, 0), Vector2(0.034, 0.02), Vector2(0.026, 0.045), Vector2(0, 0.055)], Vector3(side * (reach + 0.38), HEIGHT + 0.12, 0.06), "brass")


func capture() -> float:
	return place


func restore(state: Variant) -> void:
	place = clampf(float(state), -reach, reach)
	_ladder.position.x = place


## Rolls off by itself, away from `from` unless it's already at that end.
func wander(from: Vector3) -> void:
	if _station.in_use():
		return
	_wandering = 1.0 if to_local(from).x < place + 0.1 else -1.0
	if place * _wandering > reach - 1.0:
		_wandering = -_wandering


## The high book in front of someone up here, or null.
func nearest() -> Book:
	var best: Book = null
	for node: Node in get_parent().find_children("Book_*", "Area3D", true, false):
		var book := node as Book
		if book == null or book.collision_layer != 0:
			continue
		var aside := absf(book.global_position.x - _ladder.global_position.x)
		if aside < 0.55 and (best == null or aside < absf(best.global_position.x - _ladder.global_position.x)):
			best = book
	return best


func _physics_process(delta: float) -> void:
	if _station.in_use():
		_speed = lerpf(_speed, _station.stick().x * SPEED, 1.0 - exp(-2.6 * delta))
	elif _wandering != 0.0:
		_speed = _wandering * 0.55
	elif _speed == 0.0:
		return
	else:
		_speed = move_toward(_speed, 0.0, delta * 0.9)
	var next := place + _speed * delta
	if absf(next) > reach:
		next = clampf(next, -reach, reach)
		if absf(_speed) > 0.9:
			sound("mall_ladder_bell", Vector3(signf(next) * (reach + 0.38), HEIGHT, 0.1), -4.0)
			if absf(_speed) > 2.0:
				Captions.say(self, "A clean run. The bell seems to have been waiting.")
		_speed *= -0.18
		_wandering = 0.0
	place = next
	_ladder.position.x = place
	var fast := absf(_speed)
	if fast > 0.05 and not _rolling.playing:
		_rolling.play()
	elif fast < 0.03 and _rolling.playing:
		_rolling.stop()
	_rolling.pitch_scale = clampf(0.6 + fast * 0.3, 0.5, 1.6)


func _on_pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact") or not _station._armed:
		return
	var book := nearest()
	if book == null or book.away:
		Captions.say(self, "Nothing here has a slip in it. Dust, and the underside of the ceiling.")
		return
	var by := _station.player
	_station.leave()
	book.use(by)


func _add(tools: Dictionary[String, SurfaceTool], material: String, mesh: Mesh, at: Vector3) -> void:
	if not tools.has(material):
		tools[material] = SurfaceTool.new()
		tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[material].set_material(Blocks.material(material))
	tools[material].append_from(mesh, 0, Transform3D(Basis.IDENTITY, at))
