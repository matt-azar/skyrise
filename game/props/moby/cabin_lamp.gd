class_name MobyCabinLamp
extends Prop
## “The heavy pewter lamp suspended in chains” over the captain's table. It keeps
## swinging with a sea that isn't there. The origin is on the ground below it.

const HANGS := 2.5
const PEWTER := "#85878a r0.42 m0.8"
const REACH := 13.0

static var _pushed := 0.0 # Extra swing, from a hand.

var _arm: Node3D
var _light: OmniLight3D


## How far the lamp leans now, about -0.1 to 0.1. The chart below it reads this.
static func lean(_from: Node) -> float:
	var time := Engine.get_physics_frames() / 60.0
	return (0.055 + _pushed) * sin(time * 1.55) * (0.75 + 0.25 * sin(time * 0.21))


func _ready() -> void:
	_arm = pivot(Vector3(0, HANGS, 0))
	part(HotelParts.shared("moby_cabin_lamp", _build), Vector3.ZERO, _arm)
	for side: float in [-1.0, 1.0]:
		MobyCabinKit.flame(self, Vector3(side * 0.112, -0.535, 0), 1.0, _arm)
	_light = lamp(Vector3(0, -0.45, 0), Color("ffb870"), 1.25, 6.5, _arm)
	handle("Push the lamp", Vector3(0.34, 0.3, 0.34), Vector3(0, -0.6, 0), func(_player: Player) -> void:
		_pushed = minf(_pushed + 0.09, 0.2)
		sound("moby_cabin_cot", Vector3(0, HANGS, 0), -12.0, 1.7)
		Captions.say(self, "It was swinging already."), _arm)


static func _build() -> Array:
	var parts: Array = [
		HotelParts.lathe([Vector2(0.0, -0.72), Vector2(0.016, -0.715), Vector2(0.02, -0.7), Vector2(0.01, -0.69), Vector2(0.05, -0.68), Vector2(0.092, -0.65), Vector2(0.105, -0.61), Vector2(0.095, -0.575), Vector2(0.06, -0.56), Vector2(0.03, -0.55), Vector2(0.026, -0.52), Vector2(0.034, -0.51), Vector2(0.0, -0.5)], 0, 0, 0, PEWTER),
		HotelParts.lathe([Vector2(0.004, -0.5), Vector2(0.006, -0.42), Vector2(0.014, -0.41), Vector2(0.004, -0.4), Vector2(0.004, -0.36), Vector2(0, -0.36)], 0, 0, 0, PEWTER),
		# A smoke bell, blackened inside.
		HotelParts.lathe([Vector2(0.15, -0.31), Vector2(0.152, -0.3), Vector2(0.1, -0.262), Vector2(0.02, -0.24), Vector2(0, -0.24)], 0, 0, 0, PEWTER),
		HotelParts.lathe([Vector2(0.0, -0.245), Vector2(0.09, -0.272), Vector2(0.146, -0.31)], 0, 0, 0, "#120f0d r0.95"),
		HotelParts.cylinder(0.07, 0.03, 0, -0.01, 0, "#26282a r0.6 m0.6"),
	]
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.tube([Vector3(side * 0.09, -0.6, 0), Vector3(side * 0.118, -0.59, 0), Vector3(side * 0.114, -0.545, 0)], 0.007, PEWTER))
	for k: int in 3: # Chains, link by link, from the bell to the beam and down to the font
		var way := Vector3(sin(TAU * k / 3.0 + 0.5), 0, cos(TAU * k / 3.0 + 0.5))
		var foot := way * 0.1 + Vector3(0, -0.6, 0)
		var head := way * 0.02 + Vector3(0, -0.005, 0)
		var links := 17
		for i: int in links:
			var middle := foot.lerp(head, (i + 0.5) / links)
			var link := HotelParts.box(0.012 if i % 2 == 0 else 0.003, 0.041, 0.003 if i % 2 == 0 else 0.012, middle.x, middle.y - 0.02, middle.z, "#3a3c3e r0.5 m0.7")
			parts.append(link)
	return parts


func _physics_process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > REACH * REACH:
		return
	_pushed = move_toward(_pushed, 0.0, delta * 0.012)
	var time := Engine.get_physics_frames() / 60.0
	_arm.rotation = Vector3(0.02 * sin(time * 1.22 + 0.7), 0, lean(self))
	_light.light_energy = 1.25 + 0.05 * sin(time * 9.0) * sin(time * 5.3)
