class_name MuseumLadder
extends Prop
## A library ladder on a rail. From the top it rides along the high shelves.

## How far it can go either way from the prop's origin.
@export var reach := 4.0
## Where it waits at first.
@export var start := 0.0
## Along the shelf: [x, title, words].
@export var things: Array = []

const HEIGHT := 2.42
const SPEED := 1.1

var place := 0.0

var _ladder: Node3D
var _body: AnimatableBody3D
var _station: PropStation
var _rolling: AudioStreamPlayer3D
var _wanted := 0.0


func _ready() -> void:
	remember()
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	add_child(_body)
	Blocks.add_shape(_body, "Solid", Vector3(0.46, HEIGHT, 0.16), Vector3(0, HEIGHT / 2.0, 0.14))
	_ladder = _body
	place = start
	_body.position.x = place
	var batch := MuseumStores.Batch.new()
	var lean := Vector3(0, HEIGHT, -0.32)
	for side: float in [-0.21, 0.21]:
		batch.add(Shapes.tube(PackedVector3Array([Vector3(side, 0.05, 0.34), Vector3(side, 0.05, 0.34) + lean]), 0.022, null, 8), Transform3D.IDENTITY, "museum_walnut")
		batch.add(Shapes.sphere(Vector3(0.03, 0.09, 0.09), null, 12), Transform3D(Basis.IDENTITY, Vector3(side, 0.045, 0.34)), "museum_brass")
		batch.add(Shapes.tube(PackedVector3Array([Vector3(side, HEIGHT + 0.03, 0.02), Vector3(side, HEIGHT + 0.09, 0.0), Vector3(side, HEIGHT + 0.03, -0.03)]), 0.01, null, 6), Transform3D.IDENTITY, "museum_brass")
	for i: int in 7:
		var part_way := (i + 1) / 8.0
		batch.box(Vector3(0.42, 0.025, 0.09), Vector3(0, 0.05, 0.34) + lean * part_way, "museum_walnut")
	batch.done(_ladder)
	_station = PropStation.new()
	_station.name = "Station"
	_station.prompt = "Climb the ladder"
	_station.hint = "[A] [D]  Ride along     [E]  Look at a label"
	_station.position = Vector3(0, 1.2, 0.26)
	_ladder.add_child(_station)
	Blocks.add_shape(_station, "Shape", Vector3(0.5, 2.2, 0.34), Vector3.ZERO)
	_station.view = Marker3D.new()
	_station.view.position = Vector3(0, 1.62, 0.5)
	_station.view.rotation_degrees.x = -8.0
	_station.add_child(_station.view)
	_station.pressed.connect(_on_pressed)
	_rolling = loop("loop_museum_off_shelves", Vector3(0, HEIGHT, 0), -14.0)
	_rolling.pitch_scale = 1.5


func capture() -> float:
	return place


func restore(state: Variant) -> void:
	place = clampf(float(state), -reach, reach)
	_ladder.position.x = place


func _physics_process(delta: float) -> void:
	if _station.in_use():
		_wanted = lerpf(_wanted, _station.stick().x * SPEED, 1.0 - exp(-5.0 * delta))
	elif _wanted != 0.0:
		_wanted = move_toward(_wanted, 0.0, delta * 3.0)
	else:
		return
	var next := clampf(place + _wanted * delta, -reach, reach)
	var speed := absf(next - place) / delta
	place = next
	_ladder.position.x = place
	if speed > 0.08 and not _rolling.playing:
		_rolling.play()
	elif speed < 0.04 and _rolling.playing:
		_rolling.stop()


## What is in front of someone on the ladder, or an empty list.
func nearest() -> Array:
	var best: Array = []
	for thing: Array in things:
		var away := absf(float(thing[0]) - place)
		if away < 0.75 and (best.is_empty() or away < absf(float(best[0]) - place)):
			best = thing
	return best


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") and _station._armed:
		var thing := nearest()
		Captions.say(self, "%s: %s" % [thing[1], thing[2]] if not thing.is_empty() else "Dust, and the underside of the ceiling.")
