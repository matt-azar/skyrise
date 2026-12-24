extends Prop
## A ladder on a brass rail. Push it along from the floor, or climb it and roll
## about up there. From the top, the high shelves are in reach.
##
## The rail is `reach` meters long each way from the origin, on the shelves' front.

const LADDER := "res://game/props/generated/library_ladder.tscn" # Loaded late, as it is made from data.
const TOP := 1.34
const EYE := 1.66
## Things that can only be used from up here ask for this.
const HIGH := 2.35

@export var reach := 2.7
@export var start := 0.9

var _car: Node3D
var _station: PropStation
var _pushers: Array[Interactable] = []
var _climbed := 0.0
var _speed := 0.0
var _look := Vector2.ZERO
var _rider: Player
var _clicked := 0.0
var _found: Interactable


func _ready() -> void:
	remember()
	_car = pivot(Vector3(start, 0, 0))
	_car.add_child((load(LADDER) as PackedScene).instantiate())
	await FloorManager.breathe(self)
	_station = station("Climb the ladder", "", Vector3(0.36, 1.5, 0.12), Vector3(0, 0.95, 0.5), Vector3(0, EYE, 0.75), Vector3(0, EYE, 0))
	remove_child(_station)
	_car.add_child(_station)
	for side: float in [-1.0, 1.0]:
		var pusher := handle("Push the ladder", Vector3(0.12, 1.6, 0.3), Vector3(side * 0.27, 0.95, 0.45), func(_player: Player) -> void: _push(-side), _car)
		_pushers.append(pusher)
	_station.began.connect(_mount)
	_station.finished.connect(_step_off, CONNECT_DEFERRED)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func capture() -> Variant:
	return _car.position.x


func restore(state: Variant) -> void:
	_car.position.x = clampf(float(state), -reach, reach)


func _push(way: float) -> void:
	var to := clampf(_car.position.x + way * 1.19, -reach, reach)
	if is_equal_approx(to, _car.position.x):
		sound("click", _car.position + Vector3(0, 2.3, 0.2), -12.0, 0.6)
		return
	Sounds.play(_car, "penthouse_library_roll", Vector3(0, 0.3, 0.5), -9.0)
	create_tween().tween_property(_car, "position:x", to, 1.0).set_trans(Tween.TRANS_SINE)


func _mount() -> void:
	_rider = _station.player
	_climbed = maxf(_climbed, 0.28)
	_look = Vector2.ZERO
	_speed = 0.0
	_found = null
	_place_eye()
	_tell()
	set_process(true)


func _step_off() -> void:
	set_process(false)
	if not is_inside_tree() or _rider == null:
		return
	# Down at the foot of the ladder, wherever it has rolled to.
	var foot := _car.to_global(Vector3(0, 0, 0.98))
	_rider.place(Vector3(foot.x, _rider.global_position.y, foot.z), global_rotation.y, 0.0)
	create_tween().tween_property(self, "_climbed", 0.0, 0.3).set_delay(0.6)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_climbed = clampf(_climbed - stick.y * delta * 0.9, 0.0, TOP)
	_speed = lerpf(_speed, stick.x * 1.1, 1.0 - exp(-5.0 * delta))
	var before := _car.position.x
	_car.position.x = clampf(before + _speed * delta, -reach, reach)
	_clicked += absf(_car.position.x - before)
	if _clicked > 1.0:
		_clicked = 0.0
		Sounds.play(_car, "penthouse_library_roll", Vector3(0, 0.3, 0.5), -12.0)
	var turn := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn_head(turn * delta * 2.0)
	_place_eye()
	_find()


func _turn_head(by: Vector2) -> void:
	_look = Vector2(clampf(_look.x + by.x, -2.4, 2.4), clampf(_look.y + by.y, -1.3, 1.3))


func _place_eye() -> void:
	# The ladder leans, so climbing also brings the eyes nearer the shelves.
	_station.view.transform = Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0)),
			Vector3(0, EYE + _climbed, 0.78 - _climbed * 0.13)).translated(-_station.position)


func _find() -> void:
	var eye := _station.view.global_transform
	var query := PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * 1.6, 1 | Interactable.LAYER)
	query.collide_with_areas = true
	query.exclude = [_station.get_rid(), _pushers[0].get_rid(), _pushers[1].get_rid()]
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	if found != _found:
		_found = found if found != null and found.enabled else null
		_tell()


func _tell() -> void:
	var words := "[W] [S]  Climb      [A] [D]  Roll      [Esc]  Step off"
	if _found != null:
		words = "[E]  %s      " % _found.prompt + words
	_station.say_hint(words)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn_head(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"interact") and _found != null and _station.is_held():
		_use(_found)


## A station needs the player to itself, so step off for it and back on after.
func _use(thing: Interactable) -> void:
	var by := _station.player
	var place := thing as ActivityStation
	if place == null and thing.has_meta(&"opens"):
		place = thing.get_meta(&"opens") as ActivityStation
	if place == null:
		thing.use(by)
		return
	var height := _climbed
	_station.leave()
	thing.use(by)
	if by.station == null:
		return
	by.station.finished.connect(func() -> void:
		await get_tree().process_frame
		if is_inside_tree() and by.station == null:
			_climbed = height
			_station.use(by), CONNECT_ONE_SHOT)
