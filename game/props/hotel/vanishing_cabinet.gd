class_name HotelVanishingCabinet
extends HotelStory
## Lomax's cabinet. Put something in, shut the doors, open them. Whatever it
## takes comes out of the hat. People may step in too, and come out of the
## cabinet, which is the disappointing part.

const WIDE := 0.92
const TALL := 1.86
const FRONT := 0.4

var is_open := false

var _leaves: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _put: Interactable
var _station: PropStation
var _item: Node3D
var _held: Held
var _dark: MeshInstance3D
var _busy := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := pivot(Vector3(side * WIDE / 2.0, 0.14, FRONT))
		var middle := Vector3(-side * WIDE / 4.0, TALL / 2.0, 0)
		rounded(Vector3(WIDE / 2.0 - 0.004, TALL, 0.03), 0.006, middle, "#1c3a4a r0.4", leaf)
		for band: float in [0.03, TALL - 0.03]:
			box(Vector3(WIDE / 2.0 - 0.02, 0.02, 0.034), Vector3(middle.x, band, 0), "hotel_gold", leaf)
		# Half a sunburst and a star on each leaf.
		for ray: int in 5:
			var way := Vector3(side * sin(0.2 + ray * 0.32), cos(0.2 + ray * 0.32), 0)
			var bar := box(Vector3(0.012, 0.34, 0.006), Vector3(-side * (WIDE / 2.0 - 0.02), 1.02, 0.017) + way * 0.27, "hotel_gold", leaf)
			bar.rotation.z = -side * (0.2 + ray * 0.32)
		cylinder(0.05, 0.012, Vector3(-side * WIDE / 4.0, 0.5, 0.012), "hotel_gold", leaf).rotation.x = PI / 2.0
		rounded(Vector3(0.018, 0.16, 0.03), 0.006, Vector3(-side * (WIDE / 2.0 - 0.04), 0.86, 0.03), "hotel_brass", leaf)
		_handles.append(handle("", Vector3(WIDE / 2.0, TALL, 0.06), middle, func(_by: Player) -> void: _swing(not is_open), leaf))
		_leaves.append(leaf)
	_put = handle("Step inside", Vector3(WIDE - 0.16, 1.5, 0.1), Vector3(0, 0.95, 0.12), _use_inside)
	_station = PropStation.new()
	_station.name = "Inside"
	_station.view = Marker3D.new()
	_station.add_child(_station.view)
	_station.view.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.66, -0.12))
	_station.collision_layer = 0
	add_child(_station)
	_item = pivot(Vector3(0, 0.15, 0.02))
	begin_story()
	_swing(false, true)


func _process(_delta: float) -> void:
	var carried := Hands.carried(self)
	_put.prompt = "Put %s inside" % carried.title.to_lower() if carried != null else "Step inside"


func _swing(now: bool, instant := false) -> void:
	is_open = now
	set_process(now and inside)
	for handle_: Interactable in _handles:
		handle_.prompt = "Close the cabinet" if now else "Open the cabinet"
	_put.enabled = now and _held == null
	_put.collision_layer = Interactable.LAYER if _put.enabled else 0
	if not now and _held != null and not instant:
		_vanish()
	for i: int in 2:
		var turn := deg_to_rad(112.0) * (-1.0 if i == 0 else 1.0) if now else 0.0
		if instant:
			_leaves[i].rotation.y = turn
		else:
			create_tween().tween_property(_leaves[i], "rotation:y", turn, 0.6).set_trans(Tween.TRANS_SINE)
	if not instant:
		sound("door_open" if now else "door_close", Vector3(0, 1, FRONT), -10.0, 0.9)


func _left() -> void:
	set_process(false)


func _entered(_visit: bool) -> void:
	set_process(is_open)


func _use_inside(by: Player) -> void:
	if Hands.of(by).item != null:
		_held = Hands.of(by).give()
		_item.add_child(_held)
		_held.transform = Transform3D.IDENTITY
		_put.enabled = false
		_put.collision_layer = 0
		sound("click", _item.position, -12.0, 0.7)
		Captions.say(self, "Now close the doors.")
	else:
		_step_in(by)


func _vanish() -> void:
	var gone := _held
	_held = null
	await pause(0.7)
	if not is_instance_valid(gone):
		return
	_item.remove_child(gone)
	sound("hotel_flourish", Vector3(0, 1, 0), -12.0, 0.8)
	var hat := get_tree().get_first_node_in_group(HotelMagicHat.GROUP) as HotelMagicHat
	if hat != null:
		hat.inside_it.append(gone)
	else:
		Hands.of(player()).take(gone)


## Doors shut, a moment in the dark, and a small audience somewhere.
func _step_in(by: Player) -> void:
	if _busy:
		return
	_busy = true
	_station.use(by)
	await pause(0.6)
	_swing(false)
	await pause(2.0)
	sound("hotel_flourish", Vector3(0, 1.2, 0), -14.0, 0.6)
	await pause(1.6)
	sound("hotel_applause", Vector3(0, 1.0, 3.0), -12.0)
	await pause(1.8)
	_swing(true)
	await pause(0.8)
	if _station.in_use():
		_station.leave()
	Captions.say(self, "You are still here. They liked it anyway." if tally("trips") == 1 else "Still here.")
	_busy = false
