extends Prop
## The board behind the desk: a hook for every room. Three keys are in.

const ROOMS: Array[String] = ["101", "103", "201", "202", "203", "204", "205", "206"]
const IN: Array[String] = ["101", "201", "202"]

var _hooks: Dictionary[String, Interactable] = {}
var _keys: Dictionary[String, Node3D] = {}
var _out: Dictionary[String, WeakRef] = {}


static func make(room: String) -> Held:
	var key := Held.new(StringName("reststop_key:" + room), "Key to room " + room, Vector3(0.05, 0.02, 0.15))
	Blocks.add_mesh(key, "Fob", Shapes.prism(PackedVector2Array([Vector2(0, -0.045), Vector2(0.024, 0), Vector2(0, 0.045), Vector2(-0.024, 0)]), 0.006, Blocks.material("#12807e r0.25")), Vector3(0, 0.01, 0.03)).rotation.x = -PI / 2.0
	var number := Label3D.new()
	number.text = room
	number.font = Lettering.font("round")
	number.font_size = 64
	number.pixel_size = 0.018 / 64.0
	number.outline_size = 0
	number.position = Vector3(0, 0.0135, 0.03)
	number.rotation.x = -PI / 2.0
	key.add_child(number)
	Blocks.add_mesh(key, "Shaft", Blocks.box_mesh(Vector3(0.006, 0.003, 0.04), "#c8b070 r0.3 m1"), Vector3(0, 0.01, -0.045))
	Blocks.add_mesh(key, "Bit", Blocks.box_mesh(Vector3(0.012, 0.003, 0.012), "#c8b070 r0.3 m1"), Vector3(0.006, 0.01, -0.06))
	key.pose = Transform3D(Basis.from_euler(Vector3(1.2, 0.25, 0.1)), Vector3(0.17, -0.17, -0.42))
	return key


func _ready() -> void:
	for i: int in ROOMS.size():
		var room := ROOMS[i]
		var at := Vector3((i % 4 - 1.5) * 0.15, 0.2 - (i / 4) * 0.24, 0.02)
		words(room, 0.024, at + Vector3(0, 0.055, 0.002), Color(0.75, 0.8, 0.78), "sign")
		cylinder(0.004, 0.03, at + Vector3(0, 0.03, 0.012), "chrome").rotation.x = PI / 2.0
		_hooks[room] = handle("", Vector3(0.13, 0.19, 0.06), at + Vector3(0, 0, 0.02), _use.bind(room))
		if room in IN:
			_hang(room)
		_describe(room)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(_look_after)
	add_child(clock)


func has_key(room: String) -> bool:
	return _keys.has(room)


func _use(player: Player, room: String) -> void:
	if _keys.has(room):
		_keys[room].queue_free()
		_keys.erase(room)
		var key := make(room)
		_out[room] = weakref(key)
		sound("reststop_key", _hooks[room].position, -8.0)
		Hands.of(player).take(key)
	elif Hands.has(self, "reststop_key:" + room):
		Hands.of(player).discard()
		sound("reststop_key", _hooks[room].position, -10.0, 0.9)
		_hang(room)
	else:
		Captions.say(self, "The key to %s is not here." % room)
	_describe(room)


func _hang(room: String) -> void:
	var key := make(room)
	key.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), _hooks[room].position + Vector3(0, -0.03, -0.01))
	key.rotation.z = 0.06 * sin(float(room.to_int()))
	add_child(key)
	_keys[room] = key


## A key left on another floor is back on its hook.
func _look_after() -> void:
	for room: String in _out.keys():
		if _out[room].get_ref() == null and not _keys.has(room):
			_out.erase(room)
			_hang(room)
	for room: String in ROOMS:
		_describe(room)


func _describe(room: String) -> void:
	_hooks[room].prompt = "Take the key to " + room if _keys.has(room) else ("Hang up the key" if Hands.has(self, "reststop_key:" + room) else "Hook " + room)
