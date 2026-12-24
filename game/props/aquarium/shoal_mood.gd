class_name ShoalMood
extends RefCounted
## What all the animals of one tank know: how dark it is, what scared them, who
## hunts and who is looking in. Worked out once a frame.

const NEAR := 1.9 ## How close to the glass someone has to stand, in meters.
const PATIENCE := 4.0 ## And for how many seconds.
const SCARE_SECONDS := 2.2

class Scare:
	var at: Vector3
	var left := SCARE_SECONDS


## 0 while awake, 1 while they rest.
var rest := 0.0
var scares: Array[Scare] = []
## Big ones that small ones keep away from, by kind. Each shoal fills in its own.
var hunts: Dictionary[String, PackedVector3Array] = {}
var hunters := PackedVector3Array()
## Where the player's eyes are, in the tank's space.
var eye := Vector3.INF
## The nearest water to them.
var face := Vector3.INF
## How long they have stood still.
var still := 0.0
## How many animals are looking back.
var watchers := 0

var _tank: Tank
var _frame := -1


static func of(tank: Tank) -> ShoalMood:
	if not tank.has_meta(&"shoal_mood"):
		var made := ShoalMood.new()
		made._tank = tank
		made.rest = made._rest_wanted()
		tank.startled.connect(made._on_startled)
		tank.set_meta(&"shoal_mood", made)
	return tank.get_meta(&"shoal_mood")


func tick(delta: float) -> void:
	var frame := Engine.get_process_frames()
	if frame == _frame:
		return
	_frame = frame
	rest = move_toward(rest, _rest_wanted(), delta / 5.0)
	for scare: Scare in scares:
		scare.left -= delta
	if not scares.is_empty() and scares[0].left <= 0.0:
		scares.remove_at(0)
	# Food comes to rest on the rocks, where they can reach it.
	var bed := ShoalBed.of(_tank)
	for morsel: Morsel in _tank.morsels:
		morsel.at.y = maxf(morsel.at.y, bed.top(morsel.at.x, morsel.at.z) + 0.04)
	hunters = PackedVector3Array()
	for kind: String in hunts:
		hunters.append_array(hunts[kind])
	var camera := _tank.get_viewport().get_camera_3d()
	if camera == null:
		return
	var now := _tank.to_local(camera.global_position)
	var moved := now.distance_to(eye) / maxf(delta, 0.001) > 0.12
	eye = now
	face = _tank.keep_in(eye, 0.2)
	var looking := (-camera.global_basis.z).dot((face - eye).normalized()) > 0.35 and face.distance_to(eye) < NEAR
	still = still + delta if looking and not moved else maxf(still - delta * 4.0, 0.0) if looking else 0.0
	still = minf(still, 30.0)


## How many should be looking back now.
func watchers_wanted() -> int:
	return 0 if still < PATIENCE else 1 if still < PATIENCE * 3.0 else 2


func _rest_wanted() -> float:
	match _tank.lights:
		&"moon", &"off":
			return 1.0
		&"dusk":
			return 0.35
	return 0.0


func _on_startled(at: Vector3) -> void:
	var scare := Scare.new()
	scare.at = at
	scares.append(scare)
