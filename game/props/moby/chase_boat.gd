class_name MobyChaseBoat
extends Prop
## The south whaleboat amidships, from which the player lowers for the white whale.
##
## The player's body stays on deck, as at the pier's rides. The boat goes down on her
## falls into mist, and behind it the building is put away and a MobyChaseWorld made
## far below it. Whatever ends the chase, `_come_back` puts everything as it was.
## The prop's origin is on the deck beside her, facing out over the bulwark.

signal went_out
signal came_back

const BOAT := Vector3(0, 0.62, 1.03) ## Where she hangs, by her waterline.
const SEA := -1.2
const LOWERS := 4.4 # Seconds from the davits to the water
const CLEARS := 2.6
const DEPTH := -400.0 # Where the open sea is, in the building's space
const DAYS: Array[String] = ["", "first", "second", "third"]
const PUT_AWAY: Array[NodePath] = [^"City", ^"Floors", ^"Elevator", ^"Skylight"]

enum { ABOARD, LOWERING, AWAY }

var seat: PierSeat
## Null unless the player is out on the open sea.
var hunt: MobyChaseHunt
var world: MobyChaseWorld

var _state := ABOARD
var _since := 0.0
var _boat: Node3D
var _falls: Array[MeshInstance3D] = []
var _view_home: Node3D
var _mist: CanvasLayer
var _white: ColorRect
var _was_shown: Dictionary[NodePath, bool] = {}
var _was_sky: Environment
var _was_culling := false
var _was_ambience := Node.PROCESS_MODE_INHERIT
var _held := false
var _leaving := false


func _ready() -> void:
	process_priority = -2 # Before the seat, which is before the player's camera.
	_view_home = pivot(BOAT)
	_view_home.rotation.y = -PI / 2.0 # Her bow is to the east.
	seat = PierSeat.add(self, "Lower for the white whale", "", Vector3(2.3, 1.9, 0.55), Vector3(0, 0.95, -0.13), _view_home, MobyChaseRig.STERN_EYE, 180.0)
	seat.name = "Station"
	seat.began.connect(_lower)
	seat.finished.connect(_come_back)
	seat.pressed.connect(_on_pressed)
	set_process(false)


## The day the slate says to lower for, 1 to 3.
static func next_day(from: Node) -> int:
	var ship := Pequod.of(from)
	return clampi(int(ship.memory.get("chase_next", 1)), 1, 3) if ship != null else 1


static func is_done(from: Node, day: int) -> bool:
	var ship := Pequod.of(from)
	return ship != null and float(day) in (ship.memory.get("chase_done", []) as Array).map(func(d: Variant) -> float: return float(d))


## Goes straight to a moment of a day, with the boat already on the open sea. The
## station must be in use. Pictures and tests call it, and it needs no dev mode.
## `still` stops the clock there. The beat "lowering" is the way down.
func jump(day: int, beat: StringName, after := 0.0, still := false) -> bool:
	set_process(not still)
	if beat == &"lowering":
		_since = after
		_process(0.0)
		return _state == LOWERING
	if _state == LOWERING:
		_put_out(day)
	if hunt == null:
		return false
	_white.color.a = 0.0
	_since = CLEARS
	return hunt.jump(day, beat, after)


func _exit_tree() -> void:
	_come_back()


# Going down

func _lower() -> void:
	_state = LOWERING
	_since = 0.0
	_held = false
	_leaving = false
	set_process(true)
	for path: String in ["whale.glb", "boat.glb", "sea.webp", "spray.webp", "grain.webp"]:
		ResourceLoader.load_threaded_request(MobyChaseWorld.MODELS + path)
	_boat = MobyShipBoat.make()
	_boat.position = BOAT
	_boat.rotation.y = -PI / 2.0
	add_child(_boat)
	Blocks.light_from_probes(_boat)
	for x: float in [-2.45, 2.45]:
		_falls.append(cylinder(0.022, 1.0, Vector3(x, 0, BOAT.z), "#8f7a55 r0.95"))
	_mist = CanvasLayer.new()
	_mist.layer = 0
	_white = ColorRect.new()
	_white.color = Color(0.80, 0.84, 0.86, 0.0)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.add_child(_white)
	add_child(_mist)
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"lowered")
	sound("moby_chase_falls", BOAT)
	seat.say_hint("The %s day.   Esc: back aboard, at any time." % DAYS[next_day(self)])


func _process(delta: float) -> void:
	_since += delta
	match _state:
		LOWERING:
			var down := smoothstep(0.7, LOWERS, _since)
			var y := lerpf(BOAT.y, SEA, down)
			var sway := 0.02 * sin(_since * 2.1)
			_boat.position = Vector3(BOAT.x, y, BOAT.z)
			_boat.rotation = Vector3(0.018 * sin(_since * 3.3) * (1.0 - down), -PI / 2.0, sway)
			_view_home.transform = _boat.transform
			for rope: MeshInstance3D in _falls:
				var low := y + 0.45
				var high := BOAT.y + 0.72
				rope.position.y = (low + high) / 2.0
				rope.scale.y = high - low
			_white.color.a = smoothstep(LOWERS - 2.4, LOWERS - 0.1, _since)
			if _since >= LOWERS:
				_put_out(next_day(self))
		AWAY:
			_white.color.a = 1.0 - smoothstep(0.2, CLEARS, _since)
			hunt.gaze = seat.view.global_basis
			hunt.tiller = seat.stick().x
			var down := Input.is_action_pressed(&"fire") or Input.is_action_pressed(&"interact")
			_held = _held and down
			if not hunt.pilot:
				hunt.held = _held
			hunt.tick(delta)
			if _leaving:
				seat.leave()


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo() or not (event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")):
		return
	if _state == AWAY:
		_held = true
		hunt.pull()


# The open sea

func _put_out(day: int) -> void:
	_state = AWAY
	_since = 0.0
	world = MobyChaseWorld.new()
	hunt = MobyChaseHunt.new(world)
	world.add_child(hunt)
	var home := _game()
	home.add_child(world)
	world.global_position = Vector3(0, DEPTH, 0)
	hunt.hinted.connect(seat.say_hint)
	hunt.day_done.connect(_on_day_done)
	hunt.over.connect(func() -> void: _leaving = true)
	for path: NodePath in PUT_AWAY:
		var node := home.get_node_or_null(path) as Node3D
		if node != null:
			_was_shown[path] = node.visible
			node.visible = false
	var sky := home.get_node_or_null(^"Sky") as WorldEnvironment
	if sky != null:
		_was_sky = sky.environment
		sky.environment = world.environment
	_was_culling = get_viewport().use_occlusion_culling
	get_viewport().use_occlusion_culling = false
	var ambience := home.get_node_or_null(^"Ambience")
	if ambience != null:
		_was_ambience = ambience.process_mode
		ambience.process_mode = Node.PROCESS_MODE_DISABLED # The vents and the city fall silent.
	Sounds.set_echo(0.1, 0.0)
	_boat.visible = false
	seat.view.reparent(hunt.mount, false)
	seat.view.transform = Transform3D.IDENTITY
	hunt.start(day)
	went_out.emit()


func _on_day_done(day: int) -> void:
	var ship := Pequod.of(self)
	if ship == null:
		return
	if not is_done(self, day):
		(ship.memory.get_or_add("chase_done", []) as Array).append(day)
	ship.memory["chase_next"] = day % 3 + 1
	ship.tell(&"chase_day", {"day": day})
	Pequod.enter(self, "chase")


## Puts the building back, whatever happened.
func _come_back() -> void:
	if _state == ABOARD:
		return
	var was_away := _state == AWAY
	_state = ABOARD
	set_process(false)
	if was_away:
		var home := world.get_parent()
		for path: NodePath in _was_shown:
			(home.get_node(path) as Node3D).visible = _was_shown[path]
		_was_shown.clear()
		var sky := home.get_node_or_null(^"Sky") as WorldEnvironment
		if sky != null:
			sky.environment = _was_sky
		if is_inside_tree():
			get_viewport().use_occlusion_culling = _was_culling
		var ambience := home.get_node_or_null(^"Ambience") as Ambience
		if ambience != null:
			ambience.process_mode = _was_ambience
			ambience.room = {"unknown": true} # So its next look sets the echo again.
		seat.view.reparent(_view_home, false)
		world.queue_free()
		world = null
		hunt = null
	_view_home.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), BOAT)
	seat.view.transform = Transform3D(Basis.IDENTITY, MobyChaseRig.STERN_EYE)
	_boat.queue_free()
	_mist.queue_free()
	for rope: MeshInstance3D in _falls:
		rope.queue_free()
	_falls.clear()
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if is_instance_valid(Captions._shown) and Captions._shown.is_inside_tree(): # Not made anew while the game closes
		Captions.hush(self)
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"returned")
	came_back.emit()


## The node that holds the sky, the city and the floors.
func _game() -> Node:
	var player := seat.player
	return player.get_parent()
