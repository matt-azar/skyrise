extends Prop
## Step on, and turn the wheel to weigh yourself on another world.

## Name, gravity there compared with here.
const WORLDS: Array[Array] = [
	["Earth", 1.0], ["the Moon", 0.166], ["Mars", 0.379], ["Venus", 0.905], ["Jupiter", 2.53],
	["Ceres", 0.029], ["Neptune", 1.14], ["the Sun", 27.9],
]
const WEIGHT := 160.0 # Pounds, on Earth.
const FULL := 450.0 # The dial's last mark.

var world := 0

var _needle: Node3D
var _name: Label3D
var _reading: Label3D
var _shown := 0.0
var _speed := 0.0
var _on := false
var _area: Area3D
var _wheel: Node3D


func _ready() -> void:
	remember()
	var face := pivot(Vector3(0, 1.62, 0.02))
	var dial := cylinder(0.3, 0.02, Vector3.ZERO, "#efe6cf r0.5", face)
	dial.rotation.x = PI / 2.0
	lathe([Vector2(0.295, 0), Vector2(0.335, 0), Vector2(0.33, 0.035), Vector2(0.3, 0.035)], Vector3(0, 0, -0.01), "museum_brass", face).rotation.x = PI / 2.0
	for i: int in 46:
		var angle := _angle(i * 10.0)
		var long := 0.04 if i % 5 == 0 else 0.018
		var mark := box(Vector3(0.004, long, 0.002), Vector3(sin(angle), cos(angle), 0) * (0.275 - long / 2.0) + Vector3(0, 0, 0.011), "#2a2018", face)
		mark.rotation.z = -angle
		if i % 5 == 0:
			words(str(i * 10), 0.036, Vector3(sin(angle), cos(angle), 0) * 0.205 + Vector3(0, 0, 0.012), Color("2a2018"), "serif_bold", face)
	_name = words("", 0.034, Vector3(0, -0.085, 0.012), Color("7a2a22"), "serif_bold", face)
	_reading = words("", 0.042, Vector3(0, -0.14, 0.012), Color("2a2018"), "typed", face)
	_needle = pivot(Vector3(0, 0, 0.02), face)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.009, -0.05), Vector2(0.009, -0.05), Vector2(0.002, 0.25), Vector2(-0.002, 0.25)]), 0.003, Blocks.material("#7a1c18 r0.4")), Vector3.ZERO, _needle)
	cylinder(0.016, 0.01, Vector3.ZERO, "museum_brass", _needle).rotation.x = PI / 2.0
	_wheel = pivot(Vector3(0, 1.13, 0.14))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.055
	rim.outer_radius = 0.075
	rim.material = Blocks.material("museum_brass")
	part(rim, Vector3.ZERO, _wheel).rotation.x = PI / 2.0
	for i: int in 3:
		box(Vector3(0.012, 0.12, 0.012), Vector3.ZERO, "museum_brass", _wheel).rotation.z = i * PI / 3.0
	handle("Choose another world", Vector3(0.24, 0.24, 0.12), Vector3(0, 1.13, 0.16), func(_player: Player) -> void: choose(world + 1))
	lamp(Vector3(0, 2.15, 0.6), Color("ffe8c8"), 0.8, 1.7)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 0xffffffff
	add_child(_area)
	Blocks.add_shape(_area, "Shape", Vector3(0.62, 0.6, 0.6), Vector3(0, 0.5, 0.52))
	_area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			step_on(true))
	_area.body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			step_on(false))
	choose(0, true)


func step_on(here: bool) -> void:
	_on = here
	sound("museum_scale", Vector3(0, 0.1, 0.5), -10.0)
	set_process(true)


func choose(new_world: int, quiet := false) -> void:
	world = posmod(new_world, WORLDS.size())
	var place := String(WORLDS[world][0])
	_name.text = place.trim_prefix("the ").to_upper()
	if not quiet:
		sound("museum_ratchet", Vector3(0, 1.13, 0.1), -8.0)
		create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU / 8.0, 0.2)
		if _on:
			var pounds := WEIGHT * float(WORLDS[world][1])
			Captions.say(self, "On %s you weigh %d pounds.%s" % [place, roundi(pounds), " That is past the end of the dial." if pounds > FULL else ""])
	set_process(true)


## Settles like a real spring scale, then rests.
func _process(delta: float) -> void:
	var goal := minf(WEIGHT * float(WORLDS[world][1]), FULL + 12.0) if _on else 0.0
	_speed += ((goal - _shown) * 60.0 - _speed * 5.0) * minf(delta, 0.03)
	_shown += _speed * minf(delta, 0.03)
	_needle.rotation.z = -_angle(clampf(_shown, -6.0, FULL + 14.0))
	_reading.text = "%d lb" % maxi(roundi(_shown), 0) if goal < FULL else "+ + +"
	if absf(goal - _shown) < 0.3 and absf(_speed) < 0.5:
		_shown = goal
		_speed = 0.0
		set_process(false)


func reading() -> float:
	return _shown


func capture() -> Dictionary:
	return {"world": world}


func restore(state: Dictionary) -> void:
	choose(int(state.get("world", 0)), true)


static func _angle(pounds: float) -> float:
	return deg_to_rad(-150.0 + 300.0 * pounds / FULL)
