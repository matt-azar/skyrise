class_name MobyMastheadTelescope
extends Prop
## The brass telescope at the sail loft's north window. It looks over the Park, where
## there is a lake, and now and then something in the lake.

const EYES := Vector3(0, 1.5, 0.52)
const ZOOMS: Array[float] = [26.0, 11.0, 4.5]
const SWING := 64.0

var seen := false

var _station: PropStation
var _head: Node3D
var _ring: CanvasLayer
var _aim := Vector2(3, -6)
var _zoom := 0


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	var oak := "#4a3524 r0.75"
	var brass := "#9a7a3e r0.35 m0.85"
	for i: int in 3:
		var a := TAU * (i + 0.5) / 3.0
		var foot := Vector3(sin(a) * 0.4, 0, cos(a) * 0.4)
		for off: float in [-0.022, 0.022]:
			var side := Vector3(cos(a), 0, -sin(a)) * off
			art.tube([foot + side + Vector3.UP * 0.02, Vector3(sin(a) * 0.05, 1.3, cos(a) * 0.05) + side], 0.013, oak, 6)
		art.tube([foot * 0.55 + Vector3.UP * 0.57, Vector3(0, 0.6, 0)], 0.006, brass, 5)
		art.ball(Vector3(0.05, 0.03, 0.05), foot + Vector3.UP * 0.012, brass)
	art.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.03), Vector2(0.03, 0.05), Vector2(0.022, 0.13), Vector2(0, 0.13)], Vector3(0, 1.28, 0), brass)
	part(art.build(), Vector3.ZERO)
	_head = pivot(Vector3(0, 1.46, 0))
	var tube_ := BowlingAssembly.new()
	tube_.lathe([Vector2(0.0, 0), Vector2(0.036, 0.0), Vector2(0.036, 0.03), Vector2(0.024, 0.045), Vector2(0.024, 0.2), Vector2(0.03, 0.2), Vector2(0.03, 0.215), Vector2(0.03, 0.42), Vector2(0.037, 0.42), Vector2(0.037, 0.44)], Vector3(0, 0, 0.5), brass, Vector3(-90, 0, 0), 20)
	tube_.lathe([Vector2(0.036, 0), Vector2(0.04, 0.02), Vector2(0.041, 0.5), Vector2(0.05, 0.52), Vector2(0.05, 0.6), Vector2(0.044, 0.6), Vector2(0.044, 0.57), Vector2(0.0, 0.57)], Vector3(0, 0, 0.06), "#3a2417 r0.6", Vector3(-90, 0, 0), 20)
	for z: float in [0.04, -0.44]:
		tube_.lathe([Vector2(0.042, 0), Vector2(0.046, 0.004), Vector2(0.046, 0.026), Vector2(0.042, 0.03)], Vector3(0, 0, z), brass, Vector3(-90, 0, 0), 20)
	part(tube_.build(), Vector3.ZERO, _head)
	_show_aim()
	_station = station("Look through the telescope", "[Mouse]  Turn      [Space]  Closer, wider      [Esc]  Step away", Vector3(0.3, 0.3, 1.1), Vector3(0, 1.46, 0.05), EYES, EYES + Vector3.FORWARD)
	_station.field_of_view = ZOOMS[0]
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_zoom = (_zoom + 1) % ZOOMS.size()
			sound("moby_masthead_spyglass", EYES, -10.0)
		elif event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative
			turn(Vector2(-by.x, -by.y) * 0.0022 * _station.field_of_view * Settings.mouse_sensitivity))
	set_process(false)


func capture() -> Variant:
	return seen


func restore(state: Variant) -> void:
	seen = bool(state)


func _begin() -> void:
	_zoom = 0
	_station.field_of_view = ZOOMS[0]
	_show_aim()
	set_process(true)
	sound("moby_masthead_spyglass", EYES, -10.0, 0.9)
	var whales := MobyMastheadWhales.of(self)
	if whales != null:
		whales.watch(self, true)
	await get_tree().create_timer(0.35, false).timeout
	if _station.in_use() and _ring == null:
		_ring = MobyMastheadKit.eyepiece(self)


func _finish() -> void:
	set_process(false)
	var whales := MobyMastheadWhales.of(self)
	if whales != null:
		whales.unwatch(self)
	if _ring != null:
		_ring.queue_free()
		_ring = null


func _process(delta: float) -> void:
	_station.field_of_view = lerpf(_station.field_of_view, ZOOMS[_zoom], 1.0 - exp(-9.0 * delta))
	turn(Vector2(-_station.stick().x, -_station.stick().y) * delta * _station.field_of_view * 1.1)
	if not seen and sees():
		seen = true
		fact("moby_park_whale")
		Captions.say(self, "That is the lake in Central Park.", 4.0)


## True while a whale is in the glass.
func sees() -> bool:
	var whales := MobyMastheadWhales.of(self)
	if whales == null or not whales.is_up() or whales.age < 1.5:
		return false
	var way := (whales.where() - _station.view.global_position).normalized()
	return way.angle_to(-_station.view.global_basis.z) < deg_to_rad(_station.field_of_view) * 0.45


func turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SWING, SWING), clampf(_aim.y + by.y, -48.0, 18.0))
	_show_aim()


## Turns it to look straight at a place in the world.
func point_at(place: Vector3) -> void:
	var way := (global_transform.affine_inverse() * place - Vector3(0, 1.5, -1.6)).normalized()
	_aim = Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(asin(way.y)))
	turn(Vector2.ZERO)


## The camera looks from just outside the window, so its bars never show.
func _show_aim() -> void:
	_head.rotation = Vector3(deg_to_rad(_aim.y) * 0.5, deg_to_rad(_aim.x) * 0.7, 0)
	if _station != null and _station.in_use():
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(_aim.y), deg_to_rad(_aim.x), 0)), Vector3(0, 1.5, -1.6)))
